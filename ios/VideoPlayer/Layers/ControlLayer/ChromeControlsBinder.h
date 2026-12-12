//
//  ChromeControlsBinder.h
//  Player
//
//  Binds and synchronizes navigation/chrome AOT controls (dynamic video title,
//  back button, captions button, and settings button).
//

#import <Foundation/Foundation.h>
#import "../../Controls/NativeLayoutResult.h"
#import "ControlLayerState.h"

NS_ASSUME_NONNULL_BEGIN

@interface ChromeControlsBinder : NSObject

- (void)syncTitleWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout;
- (void)syncCustomIconsWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout;
- (void)syncVisibilityWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout;

@end

NS_ASSUME_NONNULL_END
