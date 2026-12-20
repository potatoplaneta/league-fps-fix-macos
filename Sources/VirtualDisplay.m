#import "VirtualDisplay.h"

#import <AppKit/AppKit.h>

// These CoreGraphics classes are outside the public SDK. Resolve them at
// runtime so that an incompatible OS can still launch the menu bar app.
@protocol DisplayFactory <NSObject>
- (instancetype)initWithDescriptor:(id)descriptor;
- (instancetype)initWithWidth:(NSUInteger)width height:(NSUInteger)height refreshRate:(double)rate;
- (BOOL)applySettings:(id)settings;
@end

static const double VirtualRefreshRate = 300.0;

static id<VirtualDisplay> CreateDisplay(CGDirectDisplayID target) {
    Class descriptorClass = NSClassFromString(@"CGVirtualDisplayDescriptor");
    Class displayClass = NSClassFromString(@"CGVirtualDisplay");
    Class settingsClass = NSClassFromString(@"CGVirtualDisplaySettings");
    Class modeClass = NSClassFromString(@"CGVirtualDisplayMode");
    if (!descriptorClass || !displayClass || !settingsClass || !modeClass) return nil;

    CGDisplayModeRef mode = CGDisplayCopyDisplayMode(target);
    if (!mode) return nil;
    BOOL retina = CGDisplayModeGetPixelWidth(mode) == 2 * CGDisplayModeGetWidth(mode) &&
                  CGDisplayModeGetPixelHeight(mode) == 2 * CGDisplayModeGetHeight(mode);
    CGDisplayModeRelease(mode);

    // Desktop bounds already account for rotation. Match the backing pixels
    // separately so scaled HiDPI screens keep their logical desktop size.
    CGSize size = CGDisplayBounds(target).size;
    if (size.width <= 0 || size.height <= 0) return nil;
    NSUInteger scale = retina ? 2 : 1;
    CGSize millimeters = CGDisplayScreenSize(target);
    if (millimeters.width <= 0 || millimeters.height <= 0) {
        millimeters = CGSizeMake(size.width * 25.4 / 96, size.height * 25.4 / 96);
    }
    if ((millimeters.width > millimeters.height) != (size.width > size.height)) {
        millimeters = CGSizeMake(millimeters.height, millimeters.width);
    }

    id descriptor = [descriptorClass new];
    [descriptor setValue:@"League FPS Fix" forKey:@"name"];
    [descriptor setValue:@((NSUInteger)size.width * scale) forKey:@"maxPixelsWide"];
    [descriptor setValue:@((NSUInteger)size.height * scale) forKey:@"maxPixelsHigh"];
    // Synthetic identity for this virtual device, distinct for each target.
    [descriptor setValue:@(0x4C44) forKey:@"vendorID"];
    [descriptor setValue:@1 forKey:@"productID"];
    [descriptor setValue:@(target) forKey:@"serialNum"];
    [descriptor setValue:[NSValue valueWithSize:millimeters] forKey:@"sizeInMillimeters"];
    [descriptor setValue:[NSValue valueWithPoint:NSMakePoint(.3127, .3290)] forKey:@"whitePoint"];
    [descriptor setValue:[NSValue valueWithPoint:NSMakePoint(.64, .33)] forKey:@"redPrimary"];
    [descriptor setValue:[NSValue valueWithPoint:NSMakePoint(.30, .60)] forKey:@"greenPrimary"];
    [descriptor setValue:[NSValue valueWithPoint:NSMakePoint(.15, .06)] forKey:@"bluePrimary"];
    [descriptor setValue:dispatch_get_main_queue() forKey:@"queue"];

    id<DisplayFactory> display = [(id<DisplayFactory>)[displayClass alloc] initWithDescriptor:descriptor];
    if (!display) return nil;
    id virtualMode = [(id<DisplayFactory>)[modeClass alloc] initWithWidth:(NSUInteger)size.width
                                                                 height:(NSUInteger)size.height
                                                            refreshRate:VirtualRefreshRate];
    if (!virtualMode) return nil;
    id settings = [settingsClass new];
    [settings setValue:@(retina) forKey:@"hiDPI"];
    [settings setValue:@[virtualMode] forKey:@"modes"];
    if (![display applySettings:settings] || ![display respondsToSelector:@selector(displayID)]) return nil;
    return (id<VirtualDisplay>)display;
}

id<VirtualDisplay> MakeVirtualDisplay(CGDirectDisplayID target) {
    @try {
        return CreateDisplay(target);
    } @catch (NSException *exception) {
        NSLog(@"Virtual display API unavailable: %@", exception.name);
        return nil;
    }
}
