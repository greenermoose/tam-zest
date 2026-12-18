#import <Foundation/Foundation.h>
#import <Virtualization/Virtualization.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>
#include "ansi.h"

static NSURL *file(NSURL *directory, NSString *name) {
    return [directory URLByAppendingPathComponent:name];
}

static BOOL disk_file(NSURL *url, off_t size) {
    int fd = open(url.fileSystemRepresentation, O_WRONLY | O_CREAT | O_EXCL, 0600);
    if (fd < 0) {
        perror("Create private virtual disk");
        return NO;
    }
    BOOL success = ftruncate(fd, size) == 0;
    if (!success) {
        perror("Size private virtual disk");
    }
    close(fd);
    return success;
}

static VZVirtioBlockDeviceConfiguration *disk(NSURL *url, BOOL readOnly,
                                                NSError **error) {
    VZDiskImageStorageDeviceAttachment *attachment =
        [[VZDiskImageStorageDeviceAttachment alloc] initWithURL:url
            readOnly:readOnly error:error];
    if (!attachment) {
        return nil;
    }
    return [[VZVirtioBlockDeviceConfiguration alloc] initWithAttachment:attachment];
}

@interface GuestBuilder : NSObject <VZVirtualMachineDelegate>
@property(nonatomic, strong) VZVirtualMachine *vm;
@property(nonatomic, strong) NSFileHandle *logReader;
@property(nonatomic, strong) NSTimer *timer;
@property(nonatomic, copy) NSString *marker;
@property(nonatomic, strong) NSMutableData *log;
@property(nonatomic) BOOL done;
@property(nonatomic) BOOL timedOut;
@property(nonatomic) int result;
@property(nonatomic) ansi_strip_state ansiState;
@end

@implementation GuestBuilder
- (void)readLog {
    NSData *data = [self.logReader availableData];
    if (data.length) {
        [self.log appendData:data];
        NSMutableData *clean = [NSMutableData dataWithLength:data.length];
        ansi_strip_state state = self.ansiState;
        size_t len = ansi_strip_bytes(&state, data.bytes, data.length, clean.mutableBytes);
        self.ansiState = state;
        if (len) {
            clean.length = len;
            [[NSFileHandle fileHandleWithStandardOutput] writeData:clean];
        }
    }
}

- (void)finish:(NSError *)error {
    [self.timer invalidate];
    [self readLog];
    if (error) {
        fprintf(stderr, "%s\n", error.localizedDescription.UTF8String);
    }
    NSData *marker = [self.marker dataUsingEncoding:NSUTF8StringEncoding];
    self.result = !error && !self.timedOut && [self.log rangeOfData:marker options:0
        range:NSMakeRange(0, self.log.length)].location != NSNotFound ? 0 : 1;
    if (self.result) {
        fprintf(stderr, "Guest did not report completion. See the serial log; retry make.\n");
    }
    self.done = YES;
}

- (void)guestDidStopVirtualMachine:(VZVirtualMachine *)vm {
    (void)vm;
    [self finish:nil];
}

- (void)virtualMachine:(VZVirtualMachine *)vm didStopWithError:(NSError *)error {
    (void)vm;
    [self finish:error];
}
@end

int main(int argc, const char **argv) {
    @autoreleasepool {
        if (argc != 3) {
            fprintf(stderr, "Usage: guest-builder bootstrap|provision|test DIRECTORY\n");
            return 2;
        }
        NSString *mode = @(argv[1]);
        NSURL *dir = [NSURL fileURLWithPath:@(argv[2]) isDirectory:YES];
        BOOL bootstrap = [mode isEqualToString:@"bootstrap"];
        BOOL provision = [mode isEqualToString:@"provision"];
        BOOL test = [mode isEqualToString:@"test"];
        if (!bootstrap && !provision && !test) {
            return 2;
        }
        NSURL *root = file(dir, @"root.ext4");
        NSURL *output = file(dir, @"output.tar");
        if (bootstrap && !disk_file(root, 10LL * 1024 * 1024 * 1024)) {
            return 1;
        }
        if (provision && !disk_file(output, 256LL * 1024 * 1024)) {
            return 1;
        }
        NSError *error = nil;
        VZVirtioBlockDeviceConfiguration *rootDisk = disk(root, NO, &error);
        if (!rootDisk) {
            fprintf(stderr, "%s\n", error.localizedDescription.UTF8String);
            return 1;
        }
        NSMutableArray *disks = [NSMutableArray arrayWithObject:rootDisk];
        if (bootstrap) {
            VZVirtioBlockDeviceConfiguration *base = disk(file(dir, @"base.raw"), YES, &error);
            VZVirtioBlockDeviceConfiguration *source = disk(file(dir, @"source.tar"), YES, &error);
            if (!base || !source) {
                fprintf(stderr, "%s\n", error.localizedDescription.UTF8String);
                return 1;
            }
            [disks addObjectsFromArray:@[base, source]];
        } else if (provision) {
            VZVirtioBlockDeviceConfiguration *result = disk(output, NO, &error);
            if (!result) {
                fprintf(stderr, "%s\n", error.localizedDescription.UTF8String);
                return 1;
            }
            [disks addObject:result];
        }

        VZLinuxBootLoader *boot = [[VZLinuxBootLoader alloc]
            initWithKernelURL:file(dir, @"Image")];
        boot.initialRamdiskURL = file(dir, bootstrap ? @"bootstrap.img" : @"initramfs-linux.img");
        NSString *command = @"root=/dev/vda rw rootwait console=tty0 console=hvc0 systemd.mask=sshd.service systemd.mask=sshd.socket systemd.mask=serial-getty@hvc0.service";
        if (bootstrap) {
            command = [command stringByAppendingString:@" rdinit=/zest-init"];
        } else if (provision) {
            command = [command stringByAppendingString:@" zest.provision=1"];
        } else {
            command = [command stringByAppendingString:@" zest.test=1 systemd.journald.forward_to_console=1"];
        }
        boot.commandLine = command;
        VZVirtualMachineConfiguration *config = [[VZVirtualMachineConfiguration alloc] init];
        config.platform = [[VZGenericPlatformConfiguration alloc] init];
        config.bootLoader = boot;
        config.CPUCount = 4;
        config.memorySize = 4ULL * 1024 * 1024 * 1024;
        config.storageDevices = disks;
        VZVirtioGraphicsDeviceConfiguration *graphics = [[VZVirtioGraphicsDeviceConfiguration alloc] init];
        graphics.scanouts = @[[[VZVirtioGraphicsScanoutConfiguration alloc]
            initWithWidthInPixels:1000 heightInPixels:625]];
        config.graphicsDevices = @[graphics];
        config.keyboards = @[[[VZUSBKeyboardConfiguration alloc] init]];
        config.pointingDevices = @[[[VZUSBScreenCoordinatePointingDeviceConfiguration alloc] init]];
        if (!bootstrap) {
            VZVirtioNetworkDeviceConfiguration *network = [[VZVirtioNetworkDeviceConfiguration alloc] init];
            network.attachment = [[VZNATNetworkDeviceAttachment alloc] init];
            config.networkDevices = @[network];
        }
        NSURL *log = file(dir, [mode stringByAppendingString:@".log"]);
        int fd = open(log.fileSystemRepresentation, O_WRONLY | O_CREAT | O_TRUNC, 0600);
        if (fd < 0) {
            perror("Guest serial log");
            return 1;
        }
        VZVirtioConsoleDeviceSerialPortConfiguration *serial = [[VZVirtioConsoleDeviceSerialPortConfiguration alloc] init];
        serial.attachment = [[VZFileHandleSerialPortAttachment alloc]
            initWithFileHandleForReading:nil
            fileHandleForWriting:[[NSFileHandle alloc] initWithFileDescriptor:fd closeOnDealloc:YES]];
        config.serialPorts = @[serial];
        if (![config validateWithError:&error]) {
            fprintf(stderr, "%s\n", error.localizedDescription.UTF8String);
            return 1;
        }
        GuestBuilder *builder = [[GuestBuilder alloc] init];
        builder.marker = bootstrap ? @"ZEST: bootstrap complete" : provision ?
            @"ZEST: provisioning complete" : @"ZEST: desktop test complete";
        builder.logReader = [NSFileHandle fileHandleForReadingFromURL:log error:&error];
        if (!builder.logReader) {
            return 1;
        }
        builder.log = [NSMutableData data];
        builder.vm = [[VZVirtualMachine alloc] initWithConfiguration:config];
        builder.vm.delegate = builder;
        builder.timer = [NSTimer scheduledTimerWithTimeInterval:0.5 repeats:YES block:^(NSTimer *timer) {
            (void)timer;
            [builder readLog];
        }];
        [builder.vm startWithCompletionHandler:^(NSError *startError) {
            if (startError) {
                [builder finish:startError];
            }
        }];
        NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:provision ? 2700 : 300];
        while (!builder.done) {
            [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.5]];
            if (!builder.done && !builder.timedOut && [deadline timeIntervalSinceNow] < 0) {
                builder.timedOut = YES;
                fprintf(stderr, "Guest timed out; see the serial log and retry make.\n");
                if (builder.vm.canStop) {
                    [builder.vm stopWithCompletionHandler:^(NSError *stopError) {
                        [builder finish:stopError];
                    }];
                } else {
                    [builder finish:nil];
                }
            }
        }
        return builder.result;
    }
}
