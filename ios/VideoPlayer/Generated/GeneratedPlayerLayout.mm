//
//  GeneratedPlayerLayout.mm
//  Player
//
//  AUTO-GENERATED AT BUILD TIME BY scripts/build-layout.js
//  DO NOT EDIT DIRECTLY.
//

#import "GeneratedPlayerLayout.h"
#import "../Base/NativeThemeSystem.h"
#import "../Controls/NativeContainers.h"
#import "../Controls/NativeButton.h"
#import "../Controls/NativeScrubber.h"
#import "../Controls/NativeTimeLabel.h"

@implementation GeneratedPlayerLayout

+ (NativeLayoutResult *)buildLayout {
    [self applyThemeTokens];

    NSMutableDictionary<NSString *, UIView *> *controlsById = [NSMutableDictionary dictionary];
    NSMutableArray<NativeButton *> *buttons = [NSMutableArray array];
    NSMutableArray<NativeScrubber *> *scrubbers = [NSMutableArray array];
    NSMutableArray<NativeTimeLabel *> *timeLabels = [NSMutableArray array];

    NativeColumn *root_column = [[NativeColumn alloc] initWithSpacing:8];
    [root_column setPaddingInsets:UIEdgeInsetsMake(16, 16, 16, 16)];
    controlsById[@"root_column"] = root_column;
    NativeRow *top_bar = [[NativeRow alloc] initWithSpacing:12];
    controlsById[@"top_bar"] = top_bar;
    [root_column addArrangedSubview:top_bar];
    NativeSpacer *top_spacer = [[NativeSpacer alloc] init];
    controlsById[@"top_spacer"] = top_spacer;
    [top_bar addArrangedSubview:top_spacer];
    NativeButton *btn_captions = [[NativeButton alloc] initWithSize:NativeButtonSizeSmall style:NativeButtonStyleTranslucentCircle];
    btn_captions.actionIdentifier = @"player:captions";
    [btn_captions setIconSource:@"captions.bubble" fallbackSystemIcon:@"captions.bubble" pointSize:18.0 weight:UIImageSymbolWeightRegular];
    [btn_captions configureAccessibilityWithLabel:@"Subtitles and audio" hint:nil];
    controlsById[@"btn_captions"] = btn_captions;
    [buttons addObject:btn_captions];
    [top_bar addArrangedSubview:btn_captions];
    NativeButton *btn_settings = [[NativeButton alloc] initWithSize:NativeButtonSizeSmall style:NativeButtonStyleTranslucentCircle];
    btn_settings.actionIdentifier = @"player:settings";
    [btn_settings setIconSource:@"gearshape" fallbackSystemIcon:@"gearshape" pointSize:18.0 weight:UIImageSymbolWeightRegular];
    [btn_settings configureAccessibilityWithLabel:@"Playback settings" hint:nil];
    controlsById[@"btn_settings"] = btn_settings;
    [buttons addObject:btn_settings];
    [top_bar addArrangedSubview:btn_settings];
    NativeSpacer *center_spacer_top = [[NativeSpacer alloc] init];
    controlsById[@"center_spacer_top"] = center_spacer_top;
    [root_column addArrangedSubview:center_spacer_top];
    NativeCenterCluster *center_controls = [[NativeCenterCluster alloc] initWithSpacing:32];
    controlsById[@"center_controls"] = center_controls;
    [root_column addArrangedSubview:center_controls];
    NativeButton *btn_rewind = [[NativeButton alloc] initWithSize:NativeButtonSizeMedium style:NativeButtonStyleTranslucentCircle];
    btn_rewind.actionIdentifier = @"player:rewind15";
    [btn_rewind setIconSource:@"gobackward.15" fallbackSystemIcon:@"gobackward.15" pointSize:24.0 weight:UIImageSymbolWeightRegular];
    [btn_rewind configureAccessibilityWithLabel:@"Rewind 15 seconds" hint:nil];
    controlsById[@"btn_rewind"] = btn_rewind;
    [buttons addObject:btn_rewind];
    [center_controls addArrangedSubview:btn_rewind];
    NativeButton *btn_play_pause = [[NativeButton alloc] initWithSize:NativeButtonSizeLarge style:NativeButtonStyleTranslucentCircle];
    btn_play_pause.actionIdentifier = @"player:togglePlay";
    [btn_play_pause setIconSource:@"play.fill" fallbackSystemIcon:@"play.fill" pointSize:36.0 weight:UIImageSymbolWeightRegular];
    [btn_play_pause configureAccessibilityWithLabel:@"Play or pause video" hint:nil];
    controlsById[@"btn_play_pause"] = btn_play_pause;
    [buttons addObject:btn_play_pause];
    [center_controls addArrangedSubview:btn_play_pause];
    NativeButton *btn_forward = [[NativeButton alloc] initWithSize:NativeButtonSizeMedium style:NativeButtonStyleTranslucentCircle];
    btn_forward.actionIdentifier = @"player:forward15";
    [btn_forward setIconSource:@"goforward.15" fallbackSystemIcon:@"goforward.15" pointSize:24.0 weight:UIImageSymbolWeightRegular];
    [btn_forward configureAccessibilityWithLabel:@"Forward 15 seconds" hint:nil];
    controlsById[@"btn_forward"] = btn_forward;
    [buttons addObject:btn_forward];
    [center_controls addArrangedSubview:btn_forward];
    NativeSpacer *center_spacer_bottom = [[NativeSpacer alloc] init];
    controlsById[@"center_spacer_bottom"] = center_spacer_bottom;
    [root_column addArrangedSubview:center_spacer_bottom];
    NativeRow *bottom_bar = [[NativeRow alloc] initWithSpacing:12];
    controlsById[@"bottom_bar"] = bottom_bar;
    [root_column addArrangedSubview:bottom_bar];
    NativeTimeLabel *label_current_time = [[NativeTimeLabel alloc] initWithMode:NativeTimeLabelModeElapsed];
    label_current_time.tapToToggle = YES;
    controlsById[@"label_current_time"] = label_current_time;
    [timeLabels addObject:label_current_time];
    [bottom_bar addArrangedSubview:label_current_time];
    NativeScrubber *timeline_scrubber = [[NativeScrubber alloc] init];
    controlsById[@"timeline_scrubber"] = timeline_scrubber;
    [scrubbers addObject:timeline_scrubber];
    [bottom_bar addArrangedSubview:timeline_scrubber];
    NativeTimeLabel *label_duration = [[NativeTimeLabel alloc] initWithMode:NativeTimeLabelModeDuration];
    label_duration.tapToToggle = NO;
    controlsById[@"label_duration"] = label_duration;
    [timeLabels addObject:label_duration];
    [bottom_bar addArrangedSubview:label_duration];
    NativeButton *btn_fullscreen = [[NativeButton alloc] initWithSize:NativeButtonSizeSmall style:NativeButtonStyleClear];
    btn_fullscreen.actionIdentifier = @"player:fullscreen";
    [btn_fullscreen setIconSource:@"arrow.up.left.and.arrow.down.right" fallbackSystemIcon:@"arrow.up.left.and.arrow.down.right" pointSize:18.0 weight:UIImageSymbolWeightRegular];
    [btn_fullscreen configureAccessibilityWithLabel:@"Toggle fullscreen" hint:nil];
    controlsById[@"btn_fullscreen"] = btn_fullscreen;
    [buttons addObject:btn_fullscreen];
    [bottom_bar addArrangedSubview:btn_fullscreen];

    return [[NativeLayoutResult alloc] initWithRootView:root_column
                                           controlsById:controlsById
                                                buttons:buttons
                                              scrubbers:scrubbers
                                             timeLabels:timeLabels];
}

+ (void)applyThemeTokens {
    NativeThemeSystem *theme = [NativeThemeSystem sharedTheme];
    theme.accentColor = [UIColor colorWithRed:0.898 green:0.035 blue:0.078 alpha:1.000];
    theme.trackColor = [UIColor colorWithRed:1.000 green:1.000 blue:1.000 alpha:0.250];
    theme.bufferColor = [UIColor colorWithRed:1.000 green:1.000 blue:1.000 alpha:0.450];
    theme.controlBackgroundColor = [UIColor colorWithRed:0.000 green:0.000 blue:0.000 alpha:0.550];
    theme.textColor = [UIColor colorWithRed:1.000 green:1.000 blue:1.000 alpha:1.000];
    theme.cornerRadius = 8.0;
    theme.pressScale = 0.92;
    theme.focusScale = 1.15;
}

@end
