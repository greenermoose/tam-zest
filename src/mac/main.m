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
@property(nonatomic, strong) NSView *loadingOverlay;
@property(nonatomic, strong) NSProgressIndicator *spinner;
@property(nonatomic, strong) VZVirtualMachine *vm;
@property(nonatomic, strong) NSURL *sessionDirectory;
@property(nonatomic) BOOL preparing;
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

- (NSURL *)guestDirectory {
    NSURL *appURL = [NSBundle mainBundle].bundleURL;
    NSURL *sibling = [[appURL URLByDeletingLastPathComponent]
        URLByAppendingPathComponent:@".tam-zest-guest" isDirectory:YES];
    if ([[NSFileManager defaultManager] fileExistsAtPath:sibling.path]) {
        return sibling;
    }
    return [NSBundle mainBundle].resourceURL;
}

- (VZVirtualMachineConfiguration *)configurationWithSessionDirectory:(NSURL **)sessionOut
                                                               error:(NSError **)error {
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
    NSURL *sessionDir = [NSURL fileURLWithFileSystemRepresentation:path
        isDirectory:YES relativeToURL:nil];
    free(path);
    *sessionOut = sessionDir;

    VZVirtualMachineConfiguration *config = [[VZVirtualMachineConfiguration alloc] init];
    config.platform = [[VZGenericPlatformConfiguration alloc] init];
    config.CPUCount = 4;
    config.memorySize = 4ULL * 1024 * 1024 * 1024;
    NSURL *resources = [self guestDirectory];
    NSURL *root = [resources URLByAppendingPathComponent:@"root.ext4"];
    if ([[NSFileManager defaultManager] fileExistsAtPath:root.path]) {
        NSURL *session = [sessionDir URLByAppendingPathComponent:@"root.ext4"];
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
            NSURL *log = [sessionDir URLByAppendingPathComponent:@"test.log"];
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
        NSURL *iso = [resources URLByAppendingPathComponent:@"guest.iso"];
        if (![[NSFileManager defaultManager] fileExistsAtPath:iso.path]) {
            iso = [[NSBundle mainBundle] URLForResource:@"guest" withExtension:@"iso"];
        }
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
            initCreatingVariableStoreAtURL:[sessionDir URLByAppendingPathComponent:@"NVRAM"]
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

- (void)showStartupWindow {
    NSRect frame = NSMakeRect(0, 0, 1000, 625);
    self.window = [[NSWindow alloc] initWithContentRect:frame
        styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
            NSWindowStyleMaskResizable | NSWindowStyleMaskMiniaturizable
        backing:NSBackingStoreBuffered defer:NO];
    self.window.title = @"Tam Zest";
    self.window.delegate = self;

    NSView *container = [[NSView alloc] initWithFrame:frame];
    container.wantsLayer = YES;
    container.layer.backgroundColor = [NSColor colorWithRed:0.10 green:0.11 blue:0.12 alpha:1.0].CGColor;
    self.window.contentView = container;

    NSView *overlay = [[NSView alloc] initWithFrame:frame];
    overlay.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    overlay.wantsLayer = YES;
    overlay.layer.backgroundColor = [NSColor colorWithRed:0.10 green:0.11 blue:0.12 alpha:1.0].CGColor;

    NSProgressIndicator *spinner = [[NSProgressIndicator alloc] init];
    spinner.style = NSProgressIndicatorStyleSpinning;
    spinner.controlSize = NSControlSizeRegular;
    spinner.translatesAutoresizingMaskIntoConstraints = NO;
    [spinner startAnimation:nil];

    NSTextField *title = [NSTextField labelWithString:@"Starting Tamlinux…"];
    title.font = [NSFont systemFontOfSize:18 weight:NSFontWeightMedium];
    title.textColor = [NSColor colorWithWhite:0.92 alpha:1.0];
    title.translatesAutoresizingMaskIntoConstraints = NO;

    NSTextField *subtitle = [NSTextField labelWithString:@"Preparing the desktop virtual machine."];
    subtitle.font = [NSFont systemFontOfSize:13 weight:NSFontWeightRegular];
    subtitle.textColor = [NSColor colorWithWhite:0.65 alpha:1.0];
    subtitle.translatesAutoresizingMaskIntoConstraints = NO;

    [overlay addSubview:spinner];
    [overlay addSubview:title];
    [overlay addSubview:subtitle];
    [NSLayoutConstraint activateConstraints:@[
        [spinner.centerXAnchor constraintEqualToAnchor:overlay.centerXAnchor],
        [spinner.bottomAnchor constraintEqualToAnchor:title.topAnchor constant:-14],
        [title.centerXAnchor constraintEqualToAnchor:overlay.centerXAnchor],
        [title.centerYAnchor constraintEqualToAnchor:overlay.centerYAnchor],
        [subtitle.centerXAnchor constraintEqualToAnchor:overlay.centerXAnchor],
        [subtitle.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:8],
    ]];
    [container addSubview:overlay];
    self.loadingOverlay = overlay;
    self.spinner = spinner;

    [self.window center];
    [self.window makeKeyAndOrderFront:nil];
    if (@available(macOS 14.0, *)) {
        [NSApp activate];
    } else {
        [NSApp activateIgnoringOtherApps:YES];
    }
}

- (void)startWithConfiguration:(VZVirtualMachineConfiguration *)config {
    self.vm = [[VZVirtualMachine alloc] initWithConfiguration:config];
    self.vm.delegate = self;
    VZVirtualMachineView *vmView = nil;
    if (!self.testing) {
        NSView *container = self.window.contentView;
        vmView = [[VZVirtualMachineView alloc] initWithFrame:container.bounds];
        vmView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        vmView.virtualMachine = self.vm;
        if (@available(macOS 14.0, *)) {
            vmView.automaticallyReconfiguresDisplay = YES;
        }
        [container addSubview:vmView positioned:NSWindowBelow relativeTo:self.loadingOverlay];
    }

    self.starting = YES;
    [self.vm startWithCompletionHandler:^(NSError *startError) {
        self.starting = NO;
        if (startError != nil) {
            [self showError:startError.localizedDescription];
            [self finishStop];
        } else if (self.quitting) {
            [self stopGuest];
        } else if (!self.testing) {
            [self.spinner stopAnimation:nil];
            [self.loadingOverlay removeFromSuperview];
            self.loadingOverlay = nil;
            self.spinner = nil;
            if (vmView != nil) {
                [self.window makeFirstResponder:vmView];
            }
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

    if (!self.testing) {
        [self showStartupWindow];
    }

    self.preparing = YES;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSURL *sessionDir = nil;
        NSError *error = nil;
        VZVirtualMachineConfiguration *config =
            [self configurationWithSessionDirectory:&sessionDir error:&error];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.preparing = NO;
            self.sessionDirectory = sessionDir;
            if (self.quitting) {
                [self finishStop];
                return;
            }
            if (config == nil) {
                NSString *message = error.localizedDescription;
                if (message == nil) {
                    message = @"Check the guest image and temporary directory, then rebuild.";
                }
                [self showError:message];
                [self finishStop];
                return;
            }
            [self startWithConfiguration:config];
        });
    });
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
    if (!self.preparing && !self.starting && !self.vm.canStop && !self.vm.canRequestStop) {
        return NSTerminateNow;
    }
    if (!self.quitting) {
        self.quitting = YES;
        if (!self.preparing && !self.starting) {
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
