//
//  SettingsMenuCoordinator.mm
//  Player
//

#import "SettingsMenuCoordinator.h"
#import <math.h>

static NSString *FormatPlaybackSpeed(float rate) {
  if (fabsf(rate * 10.0f - roundf(rate * 10.0f)) < 0.01f) {
    return [NSString stringWithFormat:@"%.1fx", rate];
  }
  return [NSString stringWithFormat:@"%.2fx", rate];
}

@implementation SettingsMenuCoordinator

- (void)presentSettingsMenuInView:(UIView *)hostView
                     settingsMenu:(MenuOverlayView *)settingsMenu
                            state:(ControlLayerState *)state
              onPlaybackRateChange:(void (^ _Nullable)(float rate))onPlaybackRateChange
                onResizeModeChange:(void (^ _Nullable)(NSString *mode))onResizeModeChange {
  __weak ControlLayerState *weakState = state;

  NSArray<NSNumber *> *speeds = @[@0.5, @0.75, @1.0, @1.25, @1.5, @2.0];
  NSMutableArray<MenuItem *> *speedItems = [NSMutableArray array];
  for (NSNumber *num in speeds) {
    float s = num.floatValue;
    NSString *itemTitle = (fabsf(s - 1.0f) < 0.01f) ? @"1.0x (Normal)" : FormatPlaybackSpeed(s);
    BOOL isSel = (fabs(state.currentPlaybackRate - s) < 0.01f);
    MenuItem *item = [[MenuItem alloc] initWithId:[NSString stringWithFormat:@"speed_%.2f", s]
                                            title:itemTitle
                                         subtitle:nil
                                         iconName:nil
                                       isSelected:isSel
                                         subItems:nil
                                         onSelect:^(__unused MenuItem *selectedItem) {
      ControlLayerState *strongState = weakState;
      if (strongState) {
        strongState.currentPlaybackRate = s;
      }
      if (onPlaybackRateChange) {
        onPlaybackRateChange(s);
      }
    }];
    [speedItems addObject:item];
  }

  NSArray<NSDictionary *> *aspectOptions = @[
    @{ @"id": @"contain", @"title": @"Fit to Screen (Letterbox)" },
    @{ @"id": @"cover", @"title": @"Zoom / Fill (Crop)" },
    @{ @"id": @"stretch", @"title": @"Stretch to Fill" }
  ];
  NSMutableArray<MenuItem *> *videoItems = [NSMutableArray array];
  for (NSDictionary *opt in aspectOptions) {
    NSString *mode = opt[@"id"];
    NSString *itemTitle = opt[@"title"];
    BOOL isSel = [state.currentResizeMode isEqualToString:mode];
    MenuItem *item = [[MenuItem alloc] initWithId:mode
                                            title:itemTitle
                                         subtitle:nil
                                         iconName:nil
                                       isSelected:isSel
                                         subItems:nil
                                         onSelect:^(__unused MenuItem *selectedItem) {
      ControlLayerState *strongState = weakState;
      if (strongState) {
        strongState.currentResizeMode = mode;
      }
      if (onResizeModeChange) {
        onResizeModeChange(mode);
      }
    }];
    [videoItems addObject:item];
  }

  NSString *speedSubtitle = (fabsf(state.currentPlaybackRate - 1.0f) < 0.01f)
    ? @"Normal"
    : FormatPlaybackSpeed(state.currentPlaybackRate);
  NSString *videoSubtitle = @"Fit";
  if ([state.currentResizeMode isEqualToString:@"cover"]) {
    videoSubtitle = @"Fill";
  } else if ([state.currentResizeMode isEqualToString:@"stretch"]) {
    videoSubtitle = @"Stretch";
  }

  MenuItem *speedRoot = [[MenuItem alloc] initWithId:@"playback_speed"
                                               title:@"Playback Speed"
                                            subtitle:speedSubtitle
                                            iconName:@"speedometer"
                                          isSelected:NO
                                            subItems:speedItems
                                            onSelect:nil];

  MenuItem *videoRoot = [[MenuItem alloc] initWithId:@"video_options"
                                               title:@"Video Options"
                                            subtitle:videoSubtitle
                                            iconName:@"aspectratio"
                                          isSelected:NO
                                            subItems:videoItems
                                            onSelect:nil];

  [settingsMenu showInView:hostView withItems:@[ speedRoot, videoRoot ] title:@"Settings"];
}

@end
