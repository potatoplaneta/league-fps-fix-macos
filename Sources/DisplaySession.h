#import <AppKit/AppKit.h>

NS_ASSUME_NONNULL_BEGIN

CGDirectDisplayID DisplayIDForScreen(NSScreen *screen);
NSString * _Nullable DisplayUUIDForScreen(NSScreen *screen);

// A session owns one virtual display. All calls run on the main thread.
@interface DisplaySession : NSObject

@property (nonatomic, readonly, copy) NSString *screenName;
@property (nonatomic, readonly) BOOL isConnected;

- (instancetype)initWithScreen:(NSScreen *)screen;
- (void)startWithCompletion:(void (^)(NSString * _Nullable error))completion;
- (void)stop;

@end

NS_ASSUME_NONNULL_END
