#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

// Keep the returned object alive for as long as the display should exist.
@protocol VirtualDisplay <NSObject>
@property (nonatomic, readonly) CGDirectDisplayID displayID;
@end

id<VirtualDisplay> _Nullable MakeVirtualDisplay(CGDirectDisplayID target);

NS_ASSUME_NONNULL_END
