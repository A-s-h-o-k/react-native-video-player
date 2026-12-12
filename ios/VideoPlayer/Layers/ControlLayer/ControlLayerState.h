//
//  ControlLayerState.h
//  Player
//
//  Immutable-friendly state container holding overlay configuration, playback flags,
//  custom icons, explicit theme overrides, and last-synced media timings.
//

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "../../Base/NativeThemeSystem.h"

NS_ASSUME_NONNULL_BEGIN

@interface ControlLayerState : NSObject

@property (nonatomic, assign) BOOL playing;
@property (nonatomic, assign) BOOL isEnded;
@property (nonatomic, assign) BOOL isMuted;
@property (nonatomic, assign) BOOL isFullscreen;
@property (nonatomic, assign) BOOL autoAdjustSafeArea;
@property (nonatomic, assign) BOOL controlsVisible;
@property (nonatomic, assign) BOOL controlsAllowed;
@property (nonatomic, assign) BOOL enableCustomLayout;

@property (nonatomic, copy, nullable) NSString *title;
@property (nonatomic, assign) NSInteger skipIntervalSeconds;
@property (nonatomic, assign) NSInteger autoHideTimeoutMs;

@property (nonatomic, assign) BOOL showRewindButton;
@property (nonatomic, assign) BOOL showForwardButton;
@property (nonatomic, assign) BOOL showPlayPauseButton;
@property (nonatomic, assign) BOOL showSettingsButton;
@property (nonatomic, assign) BOOL showFullscreenButton;
@property (nonatomic, assign) BOOL captionsVisible;
@property (nonatomic, assign) BOOL captionsActive;

@property (nonatomic, assign) double lastCurrentTime;
@property (nonatomic, assign) double lastDuration;
@property (nonatomic, assign) double lastBufferPercentage;

@property (nonatomic, assign) float currentPlaybackRate;
@property (nonatomic, copy) NSString *currentResizeMode;

@property (nonatomic, strong) NSMutableDictionary<NSString *, NSString *> *aotIcons;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSString *> *customIcons;
@property (nonatomic, strong, nullable) UIColor *aotAccentColor;
@property (nonatomic, strong, nullable) UIColor *aotTrackColor;
@property (nonatomic, strong, nullable) UIColor *aotBufferColor;
@property (nonatomic, strong, nullable) UIColor *explicitAccentColor;
@property (nonatomic, strong, nullable) UIColor *explicitTrackColor;
@property (nonatomic, strong, nullable) UIColor *explicitBufferColor;
@property (nonatomic, strong) NativeThemeSystem *baseTheme;
@property (nonatomic, strong) NativeThemeSystem *theme;

/** Initializes state with AOT PlayerThemeGenerated defaults */
- (void)applyAotGeneratedThemeDefaults;

@end

NS_ASSUME_NONNULL_END
