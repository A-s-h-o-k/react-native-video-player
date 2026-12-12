//
//  SettingsMenuCoordinator.h
//  Player
//
//  Constructs playback speed and video aspect ratio menus for MenuOverlayView.
//

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "../../Common/Menu/MenuOverlayView.h"
#import "ControlLayerState.h"

NS_ASSUME_NONNULL_BEGIN

@interface SettingsMenuCoordinator : NSObject

- (void)presentSettingsMenuInView:(UIView *)hostView
                     settingsMenu:(MenuOverlayView *)settingsMenu
                            state:(ControlLayerState *)state
              onPlaybackRateChange:(void (^ _Nullable)(float rate))onPlaybackRateChange
                onResizeModeChange:(void (^ _Nullable)(NSString *mode))onResizeModeChange;

@end

NS_ASSUME_NONNULL_END
