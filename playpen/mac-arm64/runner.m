// Manual ARM64 trial. Keep the stock ISO app available for regression tests.
#define main stock_iso_main
#include "../../src/mac/main.m"
#undef main

#include <errno.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>

@interface ARMTrial : Zest
@end

@implementation ARMTrial
- (VZVirtualMachineConfiguration *)configuration:(NSError **)error {
    NSURL *dir = [[[NSBundle mainBundle] bundleURL] URLByDeletingLastPathComponent];
    NSURL *disk = [dir URLByAppendingPathComponent:@"root.ext4"];
    VZDiskImageStorageDeviceAttachment *attachment =
        [[VZDiskImageStorageDeviceAttachment alloc] initWithURL:disk
            readOnly:NO error:error];
    if (attachment == nil) {
        return nil;
    }

    VZLinuxBootLoader *boot = [[VZLinuxBootLoader alloc]
        initWithKernelURL:[dir URLByAppendingPathComponent:@"Image"]];
    boot.initialRamdiskURL = [dir URLByAppendingPathComponent:@"initramfs-linux.img"];
    boot.commandLine = @"root=/dev/vda rw rootwait console=tty0 console=hvc0 systemd.mask=sshd.service";

    VZVirtualMachineConfiguration *config = [[VZVirtualMachineConfiguration alloc] init];
    config.platform = [[VZGenericPlatformConfiguration alloc] init];
    config.bootLoader = boot;
    config.CPUCount = 4;
    config.memorySize = 4ULL * 1024 * 1024 * 1024;
    config.storageDevices = @[[[VZVirtioBlockDeviceConfiguration alloc]
        initWithAttachment:attachment]];

    VZVirtioGraphicsDeviceConfiguration *graphics =
        [[VZVirtioGraphicsDeviceConfiguration alloc] init];
    graphics.scanouts = @[[[VZVirtioGraphicsScanoutConfiguration alloc]
        initWithWidthInPixels:1600 heightInPixels:1000]];
    config.graphicsDevices = @[graphics];
    config.keyboards = @[[[VZUSBKeyboardConfiguration alloc] init]];
    config.pointingDevices = @[[[VZUSBScreenCoordinatePointingDeviceConfiguration alloc] init]];

    VZVirtioNetworkDeviceConfiguration *network = [[VZVirtioNetworkDeviceConfiguration alloc] init];
    network.attachment = [[VZNATNetworkDeviceAttachment alloc] init];
    config.networkDevices = @[network];

    // The private FIFO provides serial input without enabling a guest SSH server.
    const char *inputPath = [dir URLByAppendingPathComponent:@"console.in"].fileSystemRepresentation;
    int input = open(inputPath, O_RDWR | O_NOFOLLOW);
    if (input < 0) {
        *error = [NSError errorWithDomain:NSPOSIXErrorDomain code:errno userInfo:nil];
        return nil;
    }
    struct stat inputStat;
    if (fstat(input, &inputStat) != 0 || !S_ISFIFO(inputStat.st_mode)) {
        close(input);
        *error = [NSError errorWithDomain:NSPOSIXErrorDomain code:EINVAL userInfo:nil];
        return nil;
    }
    const char *outputPath = [dir URLByAppendingPathComponent:@"console.log"].fileSystemRepresentation;
    int output = open(outputPath, O_WRONLY | O_CREAT | O_TRUNC | O_NOFOLLOW, 0600);
    if (output < 0) {
        close(input);
        *error = [NSError errorWithDomain:NSPOSIXErrorDomain code:errno userInfo:nil];
        return nil;
    }
    VZVirtioConsoleDeviceSerialPortConfiguration *serial =
        [[VZVirtioConsoleDeviceSerialPortConfiguration alloc] init];
    serial.attachment = [[VZFileHandleSerialPortAttachment alloc]
        initWithFileHandleForReading:[[NSFileHandle alloc] initWithFileDescriptor:input closeOnDealloc:YES]
        fileHandleForWriting:[[NSFileHandle alloc] initWithFileDescriptor:output closeOnDealloc:YES]];
    config.serialPorts = @[serial];
    return [config validateWithError:error] ? config : nil;
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    [super applicationDidFinishLaunching:notification];
    self.window.title = @"Tam Zest — ARM64 development trial";
}
@end

int main(void) {
    @autoreleasepool {
        NSApplication *app = [NSApplication sharedApplication];
        [app setActivationPolicy:NSApplicationActivationPolicyRegular];
        __attribute__((objc_precise_lifetime)) ARMTrial *delegate = [[ARMTrial alloc] init];
        app.delegate = delegate;
        [app run];
    }
    return 0;
}
