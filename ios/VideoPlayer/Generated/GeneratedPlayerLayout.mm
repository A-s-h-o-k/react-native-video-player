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
#import "../Controls/NativeTextLabel.h"

@implementation GeneratedPlayerLayout

+ (BOOL)hasCustomLayoutOverride {
    return NO;
}

+ (NativeLayoutResult *)buildLayout {
    return [self buildCustomLayout];
}

+ (NativeLayoutResult *)buildDefaultLayout {
    [self applyDefaultThemeTokens];

    NSMutableDictionary<NSString *, UIView *> *controlsById = [NSMutableDictionary dictionary];
    NSMutableArray<NativeButton *> *buttons = [NSMutableArray array];
    NSMutableArray<NativeScrubber *> *scrubbers = [NSMutableArray array];
    NSMutableArray<NativeTimeLabel *> *timeLabels = [NSMutableArray array];
    NSMutableArray<NativeTextLabel *> *textLabels = [NSMutableArray array];

    NativeColumn *node_1_root_column = [[NativeColumn alloc] initWithSpacing:8];
    [node_1_root_column setPaddingInsets:UIEdgeInsetsMake(8, 16, 8, 16)];
    controlsById[@"root_column"] = node_1_root_column;
    NativeRow *node_2_top_bar = [[NativeRow alloc] initWithSpacing:12];
    node_2_top_bar.alignment = UIStackViewAlignmentCenter;
    controlsById[@"top_bar"] = node_2_top_bar;
    [node_1_root_column addArrangedSubview:node_2_top_bar];
    NativeButton *node_3_btn_back = [[NativeButton alloc] initWithSize:NativeButtonSizeSmall style:NativeButtonStyleTranslucentCircle];
    node_3_btn_back.controlIdentifier = @"btn_back";
    node_3_btn_back.actionIdentifier = @"player:back";
    [node_3_btn_back setIconSource:@"chevron.backward" fallbackSystemIcon:@"chevron.backward" pointSize:16.0 weight:UIImageSymbolWeightSemibold];
    [node_3_btn_back configureAccessibilityWithLabel:@"Back" hint:@"Navigates back or exits fullscreen"];
    controlsById[@"btn_back"] = node_3_btn_back;
    [buttons addObject:node_3_btn_back];
    [node_2_top_bar addArrangedSubview:node_3_btn_back];
    NativeTextLabel *node_4_video_title = [[NativeTextLabel alloc] init];
    node_4_video_title.isDynamicTitle = YES;
    node_4_video_title.fontSize = 15.0;
    node_4_video_title.maxLines = 1;
    controlsById[@"video_title"] = node_4_video_title;
    [textLabels addObject:node_4_video_title];
    [node_2_top_bar addArrangedSubview:node_4_video_title];
    NativeButton *node_5_btn_captions = [[NativeButton alloc] initWithSize:NativeButtonSizeSmall style:NativeButtonStyleTranslucentCircle];
    node_5_btn_captions.controlIdentifier = @"btn_captions";
    node_5_btn_captions.actionIdentifier = @"player:captions";
    [node_5_btn_captions setIconSource:@"captions.bubble" fallbackSystemIcon:@"captions.bubble" pointSize:16.0 weight:UIImageSymbolWeightSemibold];
    [node_5_btn_captions configureAccessibilityWithLabel:@"Audio and subtitles" hint:@"Selects audio tracks and subtitles"];
    controlsById[@"btn_captions"] = node_5_btn_captions;
    [buttons addObject:node_5_btn_captions];
    [node_2_top_bar addArrangedSubview:node_5_btn_captions];
    NativeButton *node_6_btn_settings = [[NativeButton alloc] initWithSize:NativeButtonSizeSmall style:NativeButtonStyleTranslucentCircle];
    node_6_btn_settings.controlIdentifier = @"btn_settings";
    node_6_btn_settings.actionIdentifier = @"player:settings";
    [node_6_btn_settings setIconSource:@"gearshape" fallbackSystemIcon:@"gearshape" pointSize:16.0 weight:UIImageSymbolWeightSemibold];
    [node_6_btn_settings configureAccessibilityWithLabel:@"Settings" hint:@"Adjusts playback speed and video quality"];
    controlsById[@"btn_settings"] = node_6_btn_settings;
    [buttons addObject:node_6_btn_settings];
    [node_2_top_bar addArrangedSubview:node_6_btn_settings];
    NativeSpacer *node_7_center_spacer_top = [[NativeSpacer alloc] init];
    controlsById[@"center_spacer_top"] = node_7_center_spacer_top;
    [node_1_root_column addArrangedSubview:node_7_center_spacer_top];
    NativeCenterCluster *node_8_center_controls = [[NativeCenterCluster alloc] initWithSpacing:32];
    controlsById[@"center_controls"] = node_8_center_controls;
    [node_1_root_column addArrangedSubview:node_8_center_controls];
    NativeButton *node_9_btn_rewind = [[NativeButton alloc] initWithSize:NativeButtonSizeMedium style:NativeButtonStyleTranslucentCircle];
    node_9_btn_rewind.controlIdentifier = @"btn_rewind";
    node_9_btn_rewind.actionIdentifier = @"player:rewind15";
    [node_9_btn_rewind setIconSource:@"gobackward.15" fallbackSystemIcon:@"gobackward.15" pointSize:22.0 weight:UIImageSymbolWeightSemibold];
    [node_9_btn_rewind configureAccessibilityWithLabel:@"Rewind 15 seconds" hint:@"Seeks backward"];
    controlsById[@"btn_rewind"] = node_9_btn_rewind;
    [buttons addObject:node_9_btn_rewind];
    [node_8_center_controls addArrangedSubview:node_9_btn_rewind];
    NativeButton *node_10_btn_play_pause = [[NativeButton alloc] initWithSize:NativeButtonSizeLarge style:NativeButtonStyleTranslucentCircle];
    node_10_btn_play_pause.controlIdentifier = @"btn_play_pause";
    node_10_btn_play_pause.actionIdentifier = @"player:togglePlay";
    [node_10_btn_play_pause setIconSource:@"play.fill" fallbackSystemIcon:@"play.fill" pointSize:32.0 weight:UIImageSymbolWeightBold];
    [node_10_btn_play_pause configureAccessibilityWithLabel:@"Play" hint:@"Starts video playback"];
    controlsById[@"btn_play_pause"] = node_10_btn_play_pause;
    [buttons addObject:node_10_btn_play_pause];
    [node_8_center_controls addArrangedSubview:node_10_btn_play_pause];
    NativeButton *node_11_btn_forward = [[NativeButton alloc] initWithSize:NativeButtonSizeMedium style:NativeButtonStyleTranslucentCircle];
    node_11_btn_forward.controlIdentifier = @"btn_forward";
    node_11_btn_forward.actionIdentifier = @"player:forward15";
    [node_11_btn_forward setIconSource:@"goforward.15" fallbackSystemIcon:@"goforward.15" pointSize:22.0 weight:UIImageSymbolWeightSemibold];
    [node_11_btn_forward configureAccessibilityWithLabel:@"Fast forward 15 seconds" hint:@"Seeks forward"];
    controlsById[@"btn_forward"] = node_11_btn_forward;
    [buttons addObject:node_11_btn_forward];
    [node_8_center_controls addArrangedSubview:node_11_btn_forward];
    NativeSpacer *node_12_center_spacer_bottom = [[NativeSpacer alloc] init];
    controlsById[@"center_spacer_bottom"] = node_12_center_spacer_bottom;
    [node_1_root_column addArrangedSubview:node_12_center_spacer_bottom];
    NativeRow *node_13_bottom_bar = [[NativeRow alloc] initWithSpacing:12];
    node_13_bottom_bar.alignment = UIStackViewAlignmentCenter;
    controlsById[@"bottom_bar"] = node_13_bottom_bar;
    [node_1_root_column addArrangedSubview:node_13_bottom_bar];
    NativeTimeLabel *node_14_label_current_time = [[NativeTimeLabel alloc] initWithMode:NativeTimeLabelModeElapsed];
    node_14_label_current_time.tapToToggle = YES;
    controlsById[@"label_current_time"] = node_14_label_current_time;
    [timeLabels addObject:node_14_label_current_time];
    [node_13_bottom_bar addArrangedSubview:node_14_label_current_time];
    NativeScrubber *node_15_timeline_scrubber = [[NativeScrubber alloc] init];
    controlsById[@"timeline_scrubber"] = node_15_timeline_scrubber;
    [scrubbers addObject:node_15_timeline_scrubber];
    [node_13_bottom_bar addArrangedSubview:node_15_timeline_scrubber];
    NativeTimeLabel *node_16_label_duration = [[NativeTimeLabel alloc] initWithMode:NativeTimeLabelModeDuration];
    node_16_label_duration.tapToToggle = NO;
    controlsById[@"label_duration"] = node_16_label_duration;
    [timeLabels addObject:node_16_label_duration];
    [node_13_bottom_bar addArrangedSubview:node_16_label_duration];
    NativeButton *node_17_btn_fullscreen = [[NativeButton alloc] initWithSize:NativeButtonSizeSmall style:NativeButtonStyleTranslucentCircle];
    node_17_btn_fullscreen.controlIdentifier = @"btn_fullscreen";
    node_17_btn_fullscreen.actionIdentifier = @"player:fullscreen";
    [node_17_btn_fullscreen setIconSource:@"arrow.up.left.and.arrow.down.right" fallbackSystemIcon:@"arrow.up.left.and.arrow.down.right" pointSize:16.0 weight:UIImageSymbolWeightSemibold];
    [node_17_btn_fullscreen configureAccessibilityWithLabel:@"Fullscreen" hint:@"Toggles fullscreen display"];
    controlsById[@"btn_fullscreen"] = node_17_btn_fullscreen;
    [buttons addObject:node_17_btn_fullscreen];
    [node_13_bottom_bar addArrangedSubview:node_17_btn_fullscreen];

    return [[NativeLayoutResult alloc] initWithRootView:node_1_root_column
                                           controlsById:controlsById
                                                buttons:buttons
                                              scrubbers:scrubbers
                                             timeLabels:timeLabels
                                             textLabels:textLabels];
}

+ (NativeLayoutResult *)buildCustomLayout {
    [self applyCustomThemeTokens];

    NSMutableDictionary<NSString *, UIView *> *controlsById = [NSMutableDictionary dictionary];
    NSMutableArray<NativeButton *> *buttons = [NSMutableArray array];
    NSMutableArray<NativeScrubber *> *scrubbers = [NSMutableArray array];
    NSMutableArray<NativeTimeLabel *> *timeLabels = [NSMutableArray array];
    NSMutableArray<NativeTextLabel *> *textLabels = [NSMutableArray array];

    NativeColumn *node_1_root_column = [[NativeColumn alloc] initWithSpacing:8];
    [node_1_root_column setPaddingInsets:UIEdgeInsetsMake(8, 16, 8, 16)];
    controlsById[@"root_column"] = node_1_root_column;
    NativeRow *node_2_top_bar = [[NativeRow alloc] initWithSpacing:12];
    node_2_top_bar.alignment = UIStackViewAlignmentCenter;
    controlsById[@"top_bar"] = node_2_top_bar;
    [node_1_root_column addArrangedSubview:node_2_top_bar];
    NativeButton *node_3_btn_back = [[NativeButton alloc] initWithSize:NativeButtonSizeSmall style:NativeButtonStyleTranslucentCircle];
    node_3_btn_back.controlIdentifier = @"btn_back";
    node_3_btn_back.actionIdentifier = @"player:back";
    [node_3_btn_back setIconSource:@"chevron.backward" fallbackSystemIcon:@"chevron.backward" pointSize:16.0 weight:UIImageSymbolWeightSemibold];
    [node_3_btn_back configureAccessibilityWithLabel:@"Back" hint:@"Navigates back or exits fullscreen"];
    controlsById[@"btn_back"] = node_3_btn_back;
    [buttons addObject:node_3_btn_back];
    [node_2_top_bar addArrangedSubview:node_3_btn_back];
    NativeTextLabel *node_4_video_title = [[NativeTextLabel alloc] init];
    node_4_video_title.isDynamicTitle = YES;
    node_4_video_title.fontSize = 15.0;
    node_4_video_title.maxLines = 1;
    controlsById[@"video_title"] = node_4_video_title;
    [textLabels addObject:node_4_video_title];
    [node_2_top_bar addArrangedSubview:node_4_video_title];
    NativeButton *node_5_btn_captions = [[NativeButton alloc] initWithSize:NativeButtonSizeSmall style:NativeButtonStyleTranslucentCircle];
    node_5_btn_captions.controlIdentifier = @"btn_captions";
    node_5_btn_captions.actionIdentifier = @"player:captions";
    [node_5_btn_captions setIconSource:@"captions.bubble" fallbackSystemIcon:@"captions.bubble" pointSize:16.0 weight:UIImageSymbolWeightSemibold];
    [node_5_btn_captions configureAccessibilityWithLabel:@"Audio and subtitles" hint:@"Selects audio tracks and subtitles"];
    controlsById[@"btn_captions"] = node_5_btn_captions;
    [buttons addObject:node_5_btn_captions];
    [node_2_top_bar addArrangedSubview:node_5_btn_captions];
    NativeButton *node_6_btn_settings = [[NativeButton alloc] initWithSize:NativeButtonSizeSmall style:NativeButtonStyleTranslucentCircle];
    node_6_btn_settings.controlIdentifier = @"btn_settings";
    node_6_btn_settings.actionIdentifier = @"player:settings";
    [node_6_btn_settings setIconSource:@"gearshape" fallbackSystemIcon:@"gearshape" pointSize:16.0 weight:UIImageSymbolWeightSemibold];
    [node_6_btn_settings configureAccessibilityWithLabel:@"Settings" hint:@"Adjusts playback speed and video quality"];
    controlsById[@"btn_settings"] = node_6_btn_settings;
    [buttons addObject:node_6_btn_settings];
    [node_2_top_bar addArrangedSubview:node_6_btn_settings];
    NativeSpacer *node_7_center_spacer_top = [[NativeSpacer alloc] init];
    controlsById[@"center_spacer_top"] = node_7_center_spacer_top;
    [node_1_root_column addArrangedSubview:node_7_center_spacer_top];
    NativeCenterCluster *node_8_center_controls = [[NativeCenterCluster alloc] initWithSpacing:32];
    controlsById[@"center_controls"] = node_8_center_controls;
    [node_1_root_column addArrangedSubview:node_8_center_controls];
    NativeButton *node_9_btn_rewind = [[NativeButton alloc] initWithSize:NativeButtonSizeMedium style:NativeButtonStyleTranslucentCircle];
    node_9_btn_rewind.controlIdentifier = @"btn_rewind";
    node_9_btn_rewind.actionIdentifier = @"player:rewind15";
    [node_9_btn_rewind setIconSource:@"gobackward.15" fallbackSystemIcon:@"gobackward.15" pointSize:22.0 weight:UIImageSymbolWeightSemibold];
    [node_9_btn_rewind configureAccessibilityWithLabel:@"Rewind 15 seconds" hint:@"Seeks backward"];
    controlsById[@"btn_rewind"] = node_9_btn_rewind;
    [buttons addObject:node_9_btn_rewind];
    [node_8_center_controls addArrangedSubview:node_9_btn_rewind];
    NativeButton *node_10_btn_play_pause = [[NativeButton alloc] initWithSize:NativeButtonSizeLarge style:NativeButtonStyleTranslucentCircle];
    node_10_btn_play_pause.controlIdentifier = @"btn_play_pause";
    node_10_btn_play_pause.actionIdentifier = @"player:togglePlay";
    [node_10_btn_play_pause setIconSource:@"play.fill" fallbackSystemIcon:@"play.fill" pointSize:32.0 weight:UIImageSymbolWeightBold];
    [node_10_btn_play_pause configureAccessibilityWithLabel:@"Play" hint:@"Starts video playback"];
    controlsById[@"btn_play_pause"] = node_10_btn_play_pause;
    [buttons addObject:node_10_btn_play_pause];
    [node_8_center_controls addArrangedSubview:node_10_btn_play_pause];
    NativeButton *node_11_btn_forward = [[NativeButton alloc] initWithSize:NativeButtonSizeMedium style:NativeButtonStyleTranslucentCircle];
    node_11_btn_forward.controlIdentifier = @"btn_forward";
    node_11_btn_forward.actionIdentifier = @"player:forward15";
    [node_11_btn_forward setIconSource:@"goforward.15" fallbackSystemIcon:@"goforward.15" pointSize:22.0 weight:UIImageSymbolWeightSemibold];
    [node_11_btn_forward configureAccessibilityWithLabel:@"Fast forward 15 seconds" hint:@"Seeks forward"];
    controlsById[@"btn_forward"] = node_11_btn_forward;
    [buttons addObject:node_11_btn_forward];
    [node_8_center_controls addArrangedSubview:node_11_btn_forward];
    NativeSpacer *node_12_center_spacer_bottom = [[NativeSpacer alloc] init];
    controlsById[@"center_spacer_bottom"] = node_12_center_spacer_bottom;
    [node_1_root_column addArrangedSubview:node_12_center_spacer_bottom];
    NativeRow *node_13_bottom_bar = [[NativeRow alloc] initWithSpacing:12];
    node_13_bottom_bar.alignment = UIStackViewAlignmentCenter;
    controlsById[@"bottom_bar"] = node_13_bottom_bar;
    [node_1_root_column addArrangedSubview:node_13_bottom_bar];
    NativeTimeLabel *node_14_label_current_time = [[NativeTimeLabel alloc] initWithMode:NativeTimeLabelModeElapsed];
    node_14_label_current_time.tapToToggle = YES;
    controlsById[@"label_current_time"] = node_14_label_current_time;
    [timeLabels addObject:node_14_label_current_time];
    [node_13_bottom_bar addArrangedSubview:node_14_label_current_time];
    NativeScrubber *node_15_timeline_scrubber = [[NativeScrubber alloc] init];
    controlsById[@"timeline_scrubber"] = node_15_timeline_scrubber;
    [scrubbers addObject:node_15_timeline_scrubber];
    [node_13_bottom_bar addArrangedSubview:node_15_timeline_scrubber];
    NativeTimeLabel *node_16_label_duration = [[NativeTimeLabel alloc] initWithMode:NativeTimeLabelModeDuration];
    node_16_label_duration.tapToToggle = NO;
    controlsById[@"label_duration"] = node_16_label_duration;
    [timeLabels addObject:node_16_label_duration];
    [node_13_bottom_bar addArrangedSubview:node_16_label_duration];
    NativeButton *node_17_btn_fullscreen = [[NativeButton alloc] initWithSize:NativeButtonSizeSmall style:NativeButtonStyleTranslucentCircle];
    node_17_btn_fullscreen.controlIdentifier = @"btn_fullscreen";
    node_17_btn_fullscreen.actionIdentifier = @"player:fullscreen";
    [node_17_btn_fullscreen setIconSource:@"arrow.up.left.and.arrow.down.right" fallbackSystemIcon:@"arrow.up.left.and.arrow.down.right" pointSize:16.0 weight:UIImageSymbolWeightSemibold];
    [node_17_btn_fullscreen configureAccessibilityWithLabel:@"Fullscreen" hint:@"Toggles fullscreen display"];
    controlsById[@"btn_fullscreen"] = node_17_btn_fullscreen;
    [buttons addObject:node_17_btn_fullscreen];
    [node_13_bottom_bar addArrangedSubview:node_17_btn_fullscreen];

    return [[NativeLayoutResult alloc] initWithRootView:node_1_root_column
                                           controlsById:controlsById
                                                buttons:buttons
                                              scrubbers:scrubbers
                                             timeLabels:timeLabels
                                             textLabels:textLabels];
}

+ (void)applyDefaultThemeTokens {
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

+ (void)applyCustomThemeTokens {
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
