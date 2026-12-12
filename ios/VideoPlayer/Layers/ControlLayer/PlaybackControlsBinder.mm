//
//  PlaybackControlsBinder.mm
//  Player
//

#import "PlaybackControlsBinder.h"
#import <CoreMedia/CoreMedia.h>

@implementation PlaybackControlsBinder

- (void)syncPlayStateWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout {
  if (!layout) return;
  for (NativeButton *btn in [layout buttonsForAction:@"player:togglePlay"]) {
    if (state.isEnded) {
      [btn setIconSource:state.customIcons[@"replay"]
      fallbackSystemIcon:@"arrow.counterclockwise"
               pointSize:btn.preferredIconPointSize
                  weight:btn.preferredIconWeight];
      [btn configureAccessibilityWithLabel:@"Replay" hint:@"Replays video from the beginning"];
    } else if (state.playing) {
      [btn setIconSource:state.customIcons[@"pause"]
      fallbackSystemIcon:@"pause.fill"
               pointSize:btn.preferredIconPointSize
                  weight:btn.preferredIconWeight];
      [btn configureAccessibilityWithLabel:@"Pause" hint:@"Pauses video playback"];
    } else {
      [btn setIconSource:state.customIcons[@"play"]
      fallbackSystemIcon:@"play.fill"
               pointSize:btn.preferredIconPointSize
                  weight:btn.preferredIconWeight];
      [btn configureAccessibilityWithLabel:@"Play" hint:@"Starts video playback"];
    }
  }
}

- (void)syncSkipControlsWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout {
  if (!layout) return;
  NSInteger sec = state.skipIntervalSeconds > 0 ? state.skipIntervalSeconds : 15;
  NSString *rewFallback = @"gobackward.15";
  NSString *fwdFallback = @"goforward.15";
  if (sec == 10) {
    rewFallback = @"gobackward.10";
    fwdFallback = @"goforward.10";
  } else if (sec == 30) {
    rewFallback = @"gobackward.30";
    fwdFallback = @"goforward.30";
  } else if (sec == 5) {
    rewFallback = @"gobackward.5";
    fwdFallback = @"goforward.5";
  } else if (sec != 15) {
    rewFallback = @"gobackward";
    fwdFallback = @"goforward";
  }

  for (NativeButton *btn in [layout buttonsForAction:@"player:rewind15"]) {
    [btn setIconSource:state.customIcons[@"rewind"]
    fallbackSystemIcon:rewFallback
             pointSize:btn.preferredIconPointSize
                weight:btn.preferredIconWeight];
    [btn configureAccessibilityWithLabel:[NSString stringWithFormat:@"Rewind %ld seconds", (long)sec]
                                    hint:@"Seeks backward"];
  }
  for (NativeButton *btn in [layout buttonsForAction:@"player:forward15"]) {
    [btn setIconSource:state.customIcons[@"forward"]
    fallbackSystemIcon:fwdFallback
             pointSize:btn.preferredIconPointSize
                weight:btn.preferredIconWeight];
    [btn configureAccessibilityWithLabel:[NSString stringWithFormat:@"Fast forward %ld seconds", (long)sec]
                                    hint:@"Seeks forward"];
  }
}

- (void)syncMuteControlsWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout {
  if (!layout) return;
  for (NativeButton *btn in [layout buttonsForAction:@"player:toggleMute"]) {
    if (state.isMuted) {
      [btn setIconSource:state.customIcons[@"mute"]
      fallbackSystemIcon:@"speaker.slash.fill"
               pointSize:btn.preferredIconPointSize
                  weight:btn.preferredIconWeight];
      [btn configureAccessibilityWithLabel:@"Unmute" hint:@"Restores audio playback"];
    } else {
      [btn setIconSource:state.customIcons[@"unmute"]
      fallbackSystemIcon:@"speaker.wave.2.fill"
               pointSize:btn.preferredIconPointSize
                  weight:btn.preferredIconWeight];
      [btn configureAccessibilityWithLabel:@"Mute" hint:@"Mutes audio playback"];
    }
  }
}

- (void)syncVisibilityWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout {
  if (!layout) return;
  for (NativeButton *btn in [layout buttonsForAction:@"player:rewind15"]) {
    btn.hidden = !state.showRewindButton;
  }
  for (NativeButton *btn in [layout buttonsForAction:@"player:forward15"]) {
    btn.hidden = !state.showForwardButton;
  }
  for (NativeButton *btn in [layout buttonsForAction:@"player:togglePlay"]) {
    btn.hidden = !state.showPlayPauseButton;
  }
}

- (BOOL)handleAction:(NSString *)action
           withState:(ControlLayerState *)state
              layout:(nullable NativeLayoutResult *)layout
         coordinator:(nullable PlayerCore::PlayerStateCoordinator *)coordinator
      fallbackPlayer:(nullable AVPlayer *)fallbackPlayer {
  if ([action isEqualToString:@"player:togglePlay"]) {
    if (coordinator) {
      coordinator->requestTogglePlayPause();
    } else {
      [self togglePlayPauseFallback:fallbackPlayer state:state layout:layout];
    }
    return YES;
  }

  if ([action isEqualToString:@"player:rewind15"]) {
    NSTimeInterval delta = -((NSTimeInterval)(state.skipIntervalSeconds > 0 ? state.skipIntervalSeconds : 15));
    if (coordinator) {
      coordinator->requestStepSeek(delta);
    } else {
      [self seekFallback:fallbackPlayer byDelta:delta];
    }
    return YES;
  }

  if ([action isEqualToString:@"player:forward15"]) {
    NSTimeInterval delta = (NSTimeInterval)(state.skipIntervalSeconds > 0 ? state.skipIntervalSeconds : 15);
    if (coordinator) {
      coordinator->requestStepSeek(delta);
    } else {
      [self seekFallback:fallbackPlayer byDelta:delta];
    }
    return YES;
  }

  if ([action isEqualToString:@"player:toggleMute"]) {
    BOOL targetMuted = !state.isMuted;
    state.isMuted = targetMuted;
    if (coordinator) {
      coordinator->requestMute(targetMuted);
    } else if (fallbackPlayer) {
      fallbackPlayer.muted = targetMuted;
    }
    return YES;
  }

  return NO;
}

- (void)togglePlayPauseFallback:(nullable AVPlayer *)player
                          state:(ControlLayerState *)state
                         layout:(nullable NativeLayoutResult *)layout {
  if (!player) return;
  if (state.playing) {
    [player pause];
    state.playing = NO;
    state.isEnded = NO;
  } else {
    if (player.currentItem && CMTIME_COMPARE_INLINE(player.currentTime, >=, player.currentItem.duration)) {
      [player seekToTime:kCMTimeZero toleranceBefore:kCMTimeZero toleranceAfter:kCMTimeZero];
    }
    [player play];
    state.playing = YES;
    state.isEnded = NO;
  }
  [self syncPlayStateWithState:state layout:layout];
}

- (void)seekFallback:(nullable AVPlayer *)player byDelta:(NSTimeInterval)deltaSeconds {
  if (!player) return;
  NSTimeInterval current = CMTimeGetSeconds(player.currentTime);
  NSTimeInterval target = MAX(current + deltaSeconds, 0.0);
  [player seekToTime:CMTimeMakeWithSeconds(target, NSEC_PER_SEC)
     toleranceBefore:kCMTimeZero
      toleranceAfter:kCMTimeZero];
}

@end
