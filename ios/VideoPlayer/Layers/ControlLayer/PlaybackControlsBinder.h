//
//  PlaybackControlsBinder.h
//  Player
//
//  Binds and synchronizes playback-related AOT controls (play/pause/replay, rewind,
//  fast-forward, skip intervals, and mute toggle).
//

#import <AVFoundation/AVFoundation.h>
#import <Foundation/Foundation.h>
#import "../../Controls/NativeLayoutResult.h"
#import "ControlLayerState.h"

#ifdef __cplusplus
#import "../../../../cpp/PlayerStateCoordinator.hpp"
#endif

NS_ASSUME_NONNULL_BEGIN

@interface PlaybackControlsBinder : NSObject

- (void)syncPlayStateWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout;
- (void)syncSkipControlsWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout;
- (void)syncMuteControlsWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout;
- (void)syncVisibilityWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout;

#ifdef __cplusplus
/** Handles play/pause, skip step seek, and mute toggle actions. Returns YES if handled. */
- (BOOL)handleAction:(NSString *)action
           withState:(ControlLayerState *)state
              layout:(nullable NativeLayoutResult *)layout
         coordinator:(nullable PlayerCore::PlayerStateCoordinator *)coordinator
      fallbackPlayer:(nullable AVPlayer *)fallbackPlayer;
#endif

@end

NS_ASSUME_NONNULL_END
