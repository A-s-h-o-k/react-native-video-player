//
//  TimelineBinder.h
//  Player
//
//  Binds and synchronizes timeline scrubbers, time labels, buffer bars,
//  theme tokens, slider thumb images, and fullscreen toggle buttons.
//

#import <Foundation/Foundation.h>
#import "../../Common/Menu/MenuOverlayView.h"
#import "../../Controls/NativeLayoutResult.h"
#import "ControlLayerState.h"

NS_ASSUME_NONNULL_BEGIN

@interface TimelineBinder : NSObject

- (void)syncThemeTokensWithState:(ControlLayerState *)state
                          layout:(nullable NativeLayoutResult *)layout
                    settingsMenu:(nullable MenuOverlayView *)settingsMenu;

- (void)syncSliderThumbWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout;
- (void)syncFullscreenControlsWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout;
- (void)syncVisibilityWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout;

- (void)updateTime:(double)currentTime
          duration:(double)duration
             state:(ControlLayerState *)state
            layout:(nullable NativeLayoutResult *)layout;

- (void)updateBufferPercentage:(double)percentage
                         state:(ControlLayerState *)state
                        layout:(nullable NativeLayoutResult *)layout;

@end

NS_ASSUME_NONNULL_END
