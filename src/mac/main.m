#import <AppKit/AppKit.h>
#import <Virtualization/Virtualization.h>
#include <dispatch/dispatch.h>
#include <copyfile.h>
#include <errno.h>
#include <stdlib.h>
#include <string.h>
#include "ansi.h"

@interface Zest : NSObject <NSApplicationDelegate, NSWindowDelegate,
                            VZVirtualMachineDelegate>
@property(nonatomic, strong) NSWindow *window;
@property(nonatomic, strong) VZVirtualMachine *vm;
@property(nonatomic, strong) NSURL *sessionDirectory;
@property(nonatomic) BOOL quitting;
@property(nonatomic) BOOL starting;
@property(nonatomic) BOOL finished;
@property(nonatomic) BOOL testing;
@property(nonatomic) int result;
@end

@implementation Zest

- (void)showError:(NSString *)message {
    if (self.testing) {
        fprintf(stderr, "%s\n", message.UTF8String);
        self.result = 1;
        return;
    }
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = @"Tam Zest could not complete the trial";
    alert.informativeText = message;
    [alert runModal];
}

- (VZVirtualMachineConfiguration *)configuration:(NSError **)error {
    NSString *pattern = [NSTemporaryDirectory()
        stringByAppendingPathComponent:@"tam-zest.XXXXXX"];
    char *path = strdup(pattern.fileSystemRepresentation);
    if (path == NULL) {
        return nil;
    }
    if (mkdtemp(path) == NULL) {
        free(path);
        return nil;
    }
    self.sessionDirectory = [NSURL fileURLWithFileSystemRepresentation:path
        isDirectory:YES relativeToURL:nil];
    free(path);

    VZVirtualMachineConfiguration *config = [[VZVirtualMachineConfiguration alloc] init];
    config.platform = [[VZGenericPlatformConfiguration alloc] init];
    config.CPUCount = 4;
    config.memorySize = 4ULL * 1024 * 1024 * 1024;
    NSURL *resources = [NSBundle mainBundle].resourceURL;
    NSURL *root = [resources URLByAppendingPathComponent:@"root.ext4"];
    if ([[NSFileManager defaultManager] fileExistsAtPath:root.path]) {
        NSURL *session = [self.sessionDirectory URLByAppendingPathComponent:@"root.ext4"];
        if (copyfile(root.fileSystemRepresentation, session.fileSystemRepresentation,
                     NULL, COPYFILE_ALL | COPYFILE_CLONE | COPYFILE_EXCL) != 0) {
            *error = [NSError errorWithDomain:NSPOSIXErrorDomain code:errno userInfo:nil];
            return nil;
        }
        VZDiskImageStorageDeviceAttachment *attachment =
            [[VZDiskImageStorageDeviceAttachment alloc] initWithURL:session readOnly:NO error:error];
        if (!attachment) {
            return nil;
        }
        VZLinuxBootLoader *boot = [[VZLinuxBootLoader alloc]
            initWithKernelURL:[resources URLByAppendingPathComponent:@"Image"]];
        boot.initialRamdiskURL = [resources URLByAppendingPathComponent:@"initramfs-linux.img"];
        boot.commandLine = @"root=/dev/vda rw rootwait console=tty0 console=hvc0 systemd.mask=sshd.service systemd.mask=sshd.socket";
        if (self.testing) {
            boot.commandLine = [boot.commandLine stringByAppendingString:@" zest.test=1"];
            NSURL *log = [self.sessionDirectory URLByAppendingPathComponent:@"test.log"];
            if (![[NSFileManager defaultManager] createFileAtPath:log.path contents:nil attributes:@{NSFilePosixPermissions: @0600}]) {
                return nil;
            }
            NSFileHandle *output = [NSFileHandle fileHandleForWritingToURL:log error:error];
            if (!output) {
                return nil;
            }
            VZVirtioConsoleDeviceSerialPortConfiguration *serial = [[VZVirtioConsoleDeviceSerialPortConfiguration alloc] init];
            serial.attachment = [[VZFileHandleSerialPortAttachment alloc]
                initWithFileHandleForReading:nil fileHandleForWriting:output];
            config.serialPorts = @[serial];
        }
        config.bootLoader = boot;
        config.storageDevices = @[[[VZVirtioBlockDeviceConfiguration alloc] initWithAttachment:attachment]];
        VZVirtioNetworkDeviceConfiguration *network = [[VZVirtioNetworkDeviceConfiguration alloc] init];
        network.attachment = [[VZNATNetworkDeviceAttachment alloc] init];
        config.networkDevices = @[network];
    } else {
        NSURL *iso = [[NSBundle mainBundle] URLForResource:@"guest" withExtension:@"iso"];
        if (!iso) {
            return nil;
        }
        VZDiskImageStorageDeviceAttachment *attachment =
            [[VZDiskImageStorageDeviceAttachment alloc] initWithURL:iso readOnly:YES error:error];
        if (!attachment) {
            return nil;
        }
        VZEFIBootLoader *boot = [[VZEFIBootLoader alloc] init];
        boot.variableStore = [[VZEFIVariableStore alloc]
            initCreatingVariableStoreAtURL:[self.sessionDirectory URLByAppendingPathComponent:@"NVRAM"]
            options:0 error:error];
        if (!boot.variableStore) {
            return nil;
        }
        config.bootLoader = boot;
        config.storageDevices = @[[[VZUSBMassStorageDeviceConfiguration alloc] initWithAttachment:attachment]];
    }
    VZVirtioGraphicsDeviceConfiguration *graphics =
        [[VZVirtioGraphicsDeviceConfiguration alloc] init];
    graphics.scanouts = @[[[VZVirtioGraphicsScanoutConfiguration alloc]
        initWithWidthInPixels:1600 heightInPixels:1000]];
    config.graphicsDevices = @[graphics];
    config.keyboards = @[[[VZUSBKeyboardConfiguration alloc] init]];
    config.pointingDevices = @[[[VZUSBScreenCoordinatePointingDeviceConfiguration alloc] init]];
    return [config validateWithError:error] ? config : nil;
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    (void)notification;
    NSMenu *menu = [[NSMenu alloc] init];
    NSMenuItem *appItem = [[NSMenuItem alloc] init];
    [menu addItem:appItem];
    NSMenu *appMenu = [[NSMenu alloc] init];
    [appMenu addItemWithTitle:@"Quit Tam Zest" action:@selector(terminate:)
        keyEquivalent:@"q"];
    appItem.submenu = appMenu;
    NSApp.mainMenu = menu;

    NSError *error = nil;
    VZVirtualMachineConfiguration *config = [self configuration:&error];
    if (config == nil) {
        NSString *message = error.localizedDescription;
        if (message == nil) {
            message = @"Check the guest image and temporary directory, then rebuild.";
        }
        [self showError:message];
        [NSApp terminate:nil];
        return;
    }

    self.vm = [[VZVirtualMachine alloc] initWithConfiguration:config];
    self.vm.delegate = self;
    if (!self.testing) {
        VZVirtualMachineView *view = [[VZVirtualMachineView alloc] initWithFrame:NSMakeRect(0, 0, 1000, 625)];
        view.virtualMachine = self.vm;
        if (@available(macOS 14.0, *)) {
            view.automaticallyReconfiguresDisplay = YES;
        }
        self.window = [[NSWindow alloc] initWithContentRect:view.frame
            styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
                NSWindowStyleMaskResizable | NSWindowStyleMaskMiniaturizable
            backing:NSBackingStoreBuffered defer:NO];
        self.window.title = @"Tam Zest";
        self.window.delegate = self;
        self.window.contentView = view;
        [self.window center];
        [self.window makeKeyAndOrderFront:nil];
        if (@available(macOS 14.0, *)) {
            [NSApp activate];
        } else {
            [NSApp activateIgnoringOtherApps:YES];
        }
    }

    self.starting = YES;
    [self.vm startWithCompletionHandler:^(NSError *startError) {
        self.starting = NO;
        if (startError != nil) {
            [self showError:startError.localizedDescription];
            [self finishStop];
        } else if (self.quitting) {
            [self stopGuest];
        }
    }];
    if (self.testing) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 300 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            if (!self.finished) {
                [self showError:@"Automatic desktop test timed out."];
                [NSApp terminate:nil];
            }
        });
    }
}

- (void)finishStop {
    if (self.finished) {
        return;
    }
    self.finished = YES;
    if (self.quitting) {
        [NSApp replyToApplicationShouldTerminate:YES];
    } else {
        [NSApp terminate:nil];
    }
}

- (void)stopGuest {
    NSError *error = nil;
    if (self.vm.canRequestStop && [self.vm requestStopWithError:&error]) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 10 * NSEC_PER_SEC),
            dispatch_get_main_queue(), ^{
                if (self.quitting && self.vm.canStop) {
                    [self forceStop];
                }
            });
    } else if (self.vm.canStop) {
        [self forceStop];
    } else {
        [self finishStop];
    }
}

- (void)forceStop {
    // The writable session disk is private and discarded after the VM stops.
    [self.vm stopWithCompletionHandler:^(NSError *error) {
        if (error != nil) {
            self.quitting = NO;
            [self showError:error.localizedDescription];
            [NSApp replyToApplicationShouldTerminate:NO];
        } else {
            [self finishStop];
        }
    }];
}

- (BOOL)windowShouldClose:(NSWindow *)sender {
    (void)sender;
    [NSApp terminate:nil];
    return NO;
}

- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)sender {
    (void)sender;
    if (!self.starting && !self.vm.canStop && !self.vm.canRequestStop) {
        return NSTerminateNow;
    }
    if (!self.quitting) {
        self.quitting = YES;
        if (!self.starting) {
            dispatch_async(dispatch_get_main_queue(), ^{ [self stopGuest]; });
        }
    }
    return NSTerminateLater;
}

- (void)guestDidStopVirtualMachine:(VZVirtualMachine *)virtualMachine {
    (void)virtualMachine;
    if (self.testing) {
        NSURL *logURL = [self.sessionDirectory URLByAppendingPathComponent:@"test.log"];
        NSData *log = [NSData dataWithContentsOfURL:logURL];
        NSData *marker = [@"ZEST: desktop test complete" dataUsingEncoding:NSUTF8StringEncoding];
        if (log.length) {
            NSMutableData *clean = [NSMutableData dataWithLength:log.length];
            ansi_strip_state state = ANSI_TEXT;
            size_t len = ansi_strip_bytes(&state, log.bytes, log.length, clean.mutableBytes);
            if (len) {
                clean.length = len;
                [[NSFileHandle fileHandleWithStandardOutput] writeData:clean];
            }
        }
        if (!log || [log rangeOfData:marker options:0 range:NSMakeRange(0, log.length)].location == NSNotFound) {
            [self showError:@"Automatic desktop test did not report completion."];
        }
    }
    [self finishStop];
}

- (void)virtualMachine:(VZVirtualMachine *)virtualMachine didStopWithError:(NSError *)error {
    (void)virtualMachine;
    [self showError:error.localizedDescription];
    [self finishStop];
}

- (void)applicationWillTerminate:(NSNotification *)notification {
    (void)notification;
    self.window.contentView = nil;
    self.vm = nil;
    if (self.sessionDirectory != nil) {
        [[NSFileManager defaultManager] removeItemAtURL:self.sessionDirectory error:NULL];
    }
    if (self.testing) {
        exit(self.result);
    }
}
@end

int main(int argc, const char **argv) {
    @autoreleasepool {
        BOOL testing = argc == 2 && strcmp(argv[1], "--test") == 0;
        NSApplication *app = [NSApplication sharedApplication];
        [app setActivationPolicy:testing ? NSApplicationActivationPolicyAccessory : NSApplicationActivationPolicyRegular];
        __attribute__((objc_precise_lifetime)) Zest *delegate = [[Zest alloc] init];
        delegate.testing = testing;
        app.delegate = delegate;
        [app run];
        return delegate.result;
    }
}
