//
//  ChromeControlsBinder.mm
//  Player
//

#import "ChromeControlsBinder.h"

@implementation ChromeControlsBinder

- (void)syncTitleWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout {
  if (!layout) return;
  for (NativeTextLabel *textLabel in layout.textLabels) {
    if (textLabel.isDynamicTitle) {
      textLabel.text = state.title ?: @"";
    }
  }
}

- (void)syncCustomIconsWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout {
  if (!layout) return;
  for (NativeButton *btn in [layout buttonsForAction:@"player:back"]) {
    [btn setIconSource:state.customIcons[@"back"]
    fallbackSystemIcon:@"chevron.backward"
             pointSize:btn.preferredIconPointSize
                weight:btn.preferredIconWeight];
  }
  for (NativeButton *btn in [layout buttonsForAction:@"player:captions"]) {
    [btn setIconSource:state.customIcons[@"captions"]
    fallbackSystemIcon:@"captions.bubble"
             pointSize:btn.preferredIconPointSize
                weight:btn.preferredIconWeight];
  }
  for (NativeButton *btn in [layout buttonsForAction:@"player:settings"]) {
    [btn setIconSource:state.customIcons[@"settings"]
    fallbackSystemIcon:@"gearshape"
             pointSize:btn.preferredIconPointSize
                weight:btn.preferredIconWeight];
  }
}

- (void)syncVisibilityWithState:(ControlLayerState *)state layout:(nullable NativeLayoutResult *)layout {
  if (!layout) return;
  for (NativeButton *btn in [layout buttonsForAction:@"player:settings"]) {
    btn.hidden = !state.showSettingsButton;
  }
  for (NativeButton *btn in [layout buttonsForAction:@"player:captions"]) {
    btn.hidden = !state.captionsVisible;
    btn.alpha = state.captionsActive ? 1.0 : 0.5;
  }
}

@end
