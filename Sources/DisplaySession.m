#import "DisplaySession.h"
#import "VirtualDisplay.h"

#import <ColorSync/ColorSync.h>

CGDirectDisplayID DisplayIDForScreen(NSScreen *screen) {
    return [screen.deviceDescription[@"NSScreenNumber"] unsignedIntValue];
}

NSString *DisplayUUIDForScreen(NSScreen *screen) {
    CFUUIDRef uuid = CGDisplayCreateUUIDFromDisplayID(DisplayIDForScreen(screen));
    if (!uuid) return nil;
    NSString *identifier = CFBridgingRelease(CFUUIDCreateString(NULL, uuid));
    CFRelease(uuid);
    return identifier;
}

@implementation DisplaySession {
    CGDirectDisplayID _target;
    id<VirtualDisplay> _source;
    NSDictionary<NSNumber *, NSValue *> *_bounds;
}

- (instancetype)initWithScreen:(NSScreen *)screen {
    self = [super init];
    if (self) {
        _target = DisplayIDForScreen(screen);
        _screenName = [screen.localizedName copy];
    }
    return self;
}

- (BOOL)isConnected {
    return _source && CGDisplayIsOnline(_target) &&
           CGDisplayMirrorsDisplay(_target) == _source.displayID;
}

- (void)stop {
    // Removing the source ends the mirror and lets WindowServer restore
    // the desktop configuration for the original set of displays.
    _source = nil;
    _bounds = nil;
}

- (void)startWithCompletion:(void (^)(NSString *))completion {
    if (!CGDisplayIsActive(_target) || CGDisplayIsInMirrorSet(_target)) {
        completion(@"Choose an active display with mirroring off.");
        return;
    }

    NSMutableDictionary *bounds = [NSMutableDictionary dictionary];
    for (NSScreen *screen in NSScreen.screens) {
        CGDirectDisplayID screenID = DisplayIDForScreen(screen);
        // Setting the origin of a mirror would remove it from its group.
        if (screenID && !CGDisplayIsInMirrorSet(screenID)) {
            bounds[@(screenID)] = [NSValue valueWithRect:CGDisplayBounds(screenID)];
        }
    }
    if (!bounds[@(_target)]) {
        completion(@"Display unavailable. Check your display settings.");
        return;
    }
    _bounds = bounds;
    // Drain temporary references even if setup starts before the first
    // event loop. Releasing _source must disconnect the display promptly.
    @autoreleasepool {
        _source = MakeVirtualDisplay(_target);
    }
    if (!_source || !_source.displayID) {
        [self stop];
        completion(@"macOS couldn’t create a virtual display.");
        return;
    }
    [self waitForDisplayWithRetries:20 completion:completion];
}

- (void)waitForDisplayWithRetries:(NSUInteger)retries completion:(void (^)(NSString *))completion {
    // WindowServer registers the display asynchronously. Let it settle
    // before applying a single, session-only configuration transaction.
    __weak DisplaySession *weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 100 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
        DisplaySession *session = weakSelf;
        if (!session || !session->_source) return;
        CGDisplayModeRef mode = CGDisplayCopyDisplayMode(session->_source.displayID);
        BOOL ready = mode && CGDisplayIsActive(session->_source.displayID);
        if (mode) CGDisplayModeRelease(mode);
        if (!ready && retries > 1) {
            [session waitForDisplayWithRetries:retries - 1 completion:completion];
            return;
        }
        if (ready && [session connect]) {
            completion(nil);
        } else {
            [session stop];
            completion(@"Setup failed. Check Displays and retry in Borderless.");
        }
    });
}

- (BOOL)layoutMatches {
    if (!self.isConnected) return NO;
    for (NSNumber *number in _bounds) {
        CGDirectDisplayID screenID = number.unsignedIntValue;
        if (screenID == _target) screenID = _source.displayID;
        if (!CGRectEqualToRect(CGDisplayBounds(screenID), _bounds[number].rectValue)) return NO;
    }
    return YES;
}

- (BOOL)connect {
    // macOS may restore a previous pairing as the virtual display appears.
    // Reconcile cached positions if the physical layout has since changed.
    if ([self layoutMatches]) return YES;
    CGDirectDisplayID source = _source.displayID;
    if (!self.isConnected && (!CGDisplayIsActive(_target) || CGDisplayIsInMirrorSet(_target) ||
                              CGDisplayIsInMirrorSet(source))) {
        return NO;
    }

    CGDisplayConfigRef config = NULL;
    if (CGBeginDisplayConfiguration(&config) != kCGErrorSuccess) return NO;
    CGError error = kCGErrorSuccess;
    if (!self.isConnected) error = CGConfigureDisplayMirrorOfDisplay(config, _target, source);
    // Substitute the source at the target's position, including on secondary
    // screens with negative coordinates. Keep the existing main screen.
    for (NSNumber *number in _bounds) {
        if (error != kCGErrorSuccess) break;
        CGDirectDisplayID screenID = number.unsignedIntValue;
        if (screenID != _target && (!CGDisplayIsActive(screenID) || CGDisplayIsInMirrorSet(screenID))) {
            continue;
        }
        CGPoint origin = _bounds[number].rectValue.origin;
        CGDirectDisplayID destination = screenID == _target ? source : screenID;
        error = CGConfigureDisplayOrigin(config, destination, (int32_t)origin.x, (int32_t)origin.y);
    }
    if (error != kCGErrorSuccess) {
        CGCancelDisplayConfiguration(config);
        return NO;
    }
    if (CGCompleteDisplayConfiguration(config, kCGConfigureForSession) != kCGErrorSuccess) return NO;
    return [self layoutMatches];
}

@end
