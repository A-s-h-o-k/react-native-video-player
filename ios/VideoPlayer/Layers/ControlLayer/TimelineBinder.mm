//
//  TimelineBinder.mm
//  Player
//

#import "TimelineBinder.h"
#import "../../Base/NativeThemeSystem.h"

@implementation TimelineBinder

- (void)syncThemeTokensWithState:(ControlLayerState *)state
                          layout:(nullable NativeLayoutResult *)layout
                    settingsMenu:(nullable MenuOverlayView *)settingsMenu {
  NativeThemeSystem *sourceTheme = layout.theme ?: state.baseTheme ?: [NativeThemeSystem sharedTheme];
  NativeThemeSystem *theme = [sourceTheme copyTheme];
  if (state.explicitAccentColor) theme.accentColor = state.explicitAccentColor;
  if (state.explicitTrackColor) theme.trackColor = state.explicitTrackColor;
  if (state.explicitBufferColor) theme.bufferColor = state.explicitBufferColor;
  state.theme = theme;

  if (settingsMenu && theme.accentColor) {
    settingsMenu.accentColor = theme.accentColor;
  }

  if (!layout) return;
  for (NativeButton *btn in layout.buttons) {
    [btn applyThemeTokens:theme];
  }
  for (NativeScrubber *scrubber in layout.scrubbers) {
    [scrubber applyThemeTokens:theme];
  }
  for (NativeTimeLabel *tl in layout.timeLabels) {
    [tl applyThemeTokens:theme];
  }
  for (NativeTextLabel *textLabel in layout.textLabels) {
    [textLabel applyThemeTokens:theme];
  }
}

- (void)syncSliderThumbWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout {
  if (!layout) return;
  NSString *thumb = state.customIcons[@"sliderThumb"];
  for (NativeScrubber *scrubber in layout.scrubbers) {
    [scrubber setThumbFromSource:thumb];
  }
}

- (void)syncFullscreenControlsWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout {
  if (!layout) return;
  for (NativeButton *btn in [layout buttonsForAction:@"player:fullscreen"]) {
    if (state.isFullscreen) {
      [btn setIconSource:state.customIcons[@"fullscreenExit"]
      fallbackSystemIcon:@"arrow.down.right.and.arrow.up.left"
               pointSize:btn.preferredIconPointSize
                  weight:btn.preferredIconWeight];
      [btn configureAccessibilityWithLabel:@"Exit fullscreen" hint:@"Exits fullscreen display"];
    } else {
      [btn setIconSource:state.customIcons[@"fullscreenEnter"]
      fallbackSystemIcon:@"arrow.up.left.and.arrow.down.right"
               pointSize:btn.preferredIconPointSize
                  weight:btn.preferredIconWeight];
      [btn configureAccessibilityWithLabel:@"Fullscreen" hint:@"Toggles fullscreen display"];
    }
  }
}

- (void)syncVisibilityWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout {
  if (!layout) return;
  for (NativeButton *btn in [layout buttonsForAction:@"player:fullscreen"]) {
    btn.hidden = !state.showFullscreenButton;
  }
}

- (void)updateTime:(double)currentTime
          duration:(double)duration
             state:(ControlLayerState *)state
            layout:(nullable NativeLayoutResult *)layout {
  state.lastCurrentTime = currentTime;
  state.lastDuration = duration;
  if (!layout) return;
  for (NativeTimeLabel *tl in layout.timeLabels) {
    [tl updateTime:currentTime duration:duration];
  }
  for (NativeScrubber *s in layout.scrubbers) {
    if (!s.isScrubbing) {
      s.duration = duration;
      s.progress = duration > 0.0 ? (currentTime / duration) : 0.0;
    }
  }
}

- (void)updateBufferPercentage:(double)percentage
                         state:(ControlLayerState *)state
                        layout:(nullable NativeLayoutResult *)layout {
  state.lastBufferPercentage = percentage;
  if (!layout) return;
  for (NativeScrubber *s in layout.scrubbers) {
    s.bufferProgress = percentage / 100.0;
  }
}

@end
