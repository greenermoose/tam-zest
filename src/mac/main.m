#import <AppKit/AppKit.h>
#import <Virtualization/Virtualization.h>
#include <dispatch/dispatch.h>
#include <stdlib.h>
#include <string.h>

@interface Zest : NSObject <NSApplicationDelegate, NSWindowDelegate,
                            VZVirtualMachineDelegate>
@property(nonatomic, strong) NSWindow *window;
@property(nonatomic, strong) VZVirtualMachine *vm;
@property(nonatomic, strong) NSURL *sessionDirectory;
@property(nonatomic) BOOL quitting;
@property(nonatomic) BOOL starting;
@property(nonatomic) BOOL finished;
@end

@implementation Zest

- (void)showError:(NSString *)message {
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

    NSURL *iso = [[NSBundle mainBundle] URLForResource:@"guest" withExtension:@"iso"];
    if (iso == nil) {
        return nil;
    }
    VZDiskImageStorageDeviceAttachment *attachment =
        [[VZDiskImageStorageDeviceAttachment alloc] initWithURL:iso
            readOnly:YES error:error];
    if (attachment == nil) {
        return nil;
    }
    VZEFIBootLoader *boot = [[VZEFIBootLoader alloc] init];
    boot.variableStore = [[VZEFIVariableStore alloc]
        initCreatingVariableStoreAtURL:[self.sessionDirectory URLByAppendingPathComponent:@"NVRAM"]
        options:0 error:error];
    if (boot.variableStore == nil) {
        return nil;
    }

    VZVirtualMachineConfiguration *config = [[VZVirtualMachineConfiguration alloc] init];
    config.platform = [[VZGenericPlatformConfiguration alloc] init];
    config.bootLoader = boot;
    config.CPUCount = 4;
    config.memorySize = 4ULL * 1024 * 1024 * 1024;
    config.storageDevices = @[[[VZUSBMassStorageDeviceConfiguration alloc]
        initWithAttachment:attachment]];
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
            message = @"Check the guest ISO and temporary directory, then rebuild.";
        }
        [self showError:message];
        [NSApp terminate:nil];
        return;
    }

    self.vm = [[VZVirtualMachine alloc] initWithConfiguration:config];
    self.vm.delegate = self;
    VZVirtualMachineView *view = [[VZVirtualMachineView alloc] initWithFrame:NSMakeRect(0, 0, 1000, 625)];
    view.virtualMachine = self.vm;
    if (@available(macOS 14.0, *)) {
        view.automaticallyReconfiguresDisplay = YES;
    }
    self.window = [[NSWindow alloc] initWithContentRect:view.frame
        styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
            NSWindowStyleMaskResizable | NSWindowStyleMaskMiniaturizable
        backing:NSBackingStoreBuffered defer:NO];
    self.window.title = @"Tam Zest — Linux trial";
    self.window.delegate = self;
    self.window.contentView = view;
    [self.window center];
    [self.window makeKeyAndOrderFront:nil];
    if (@available(macOS 14.0, *)) {
        [NSApp activate];
    } else {
        [NSApp activateIgnoringOtherApps:YES];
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
    // This trial boots read-only live media; there is no writable guest disk.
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
}
@end

int main(void) {
    @autoreleasepool {
        NSApplication *app = [NSApplication sharedApplication];
        [app setActivationPolicy:NSApplicationActivationPolicyRegular];
        __attribute__((objc_precise_lifetime)) Zest *delegate = [[Zest alloc] init];
        app.delegate = delegate;
        [app run];
    }
    return 0;
}
