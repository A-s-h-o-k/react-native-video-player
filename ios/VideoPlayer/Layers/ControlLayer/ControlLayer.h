//
//  ControlLayer.h
//  Player
//
//  Created by Ashok Ammineni on 25/12/25.
//

#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import <CoreMedia/CoreMedia.h>
#import "../../Common/Menu/MenuOverlayView.h"
#import "../../Controls/NativeLayoutResult.h"

#ifdef __cplusplus
#import "../../../../cpp/PlayerStateCoordinator.hpp"
#import "../../../../cpp/IPlayerStateObserver.hpp"
#endif

NS_ASSUME_NONNULL_BEGIN

@interface ControlLayer : UIView <MenuOverlayViewDelegate, UIGestureRecognizerDelegate>

@property (nonatomic, assign) BOOL playing;
@property (nonatomic, assign) BOOL isEnded;
@property (nonatomic, assign) BOOL isMuted;
@property (nonatomic, strong, nullable) AVPlayer *player;

@property (nonatomic, strong) UIView *controlsContainerView;
@property (nonatomic, strong) UIView *stackView;
@property (nonatomic, strong) CAGradientLayer *topGradientLayer;
@property (nonatomic, strong) CAGradientLayer *bottomGradientLayer;
@property (nonatomic, strong) UIActivityIndicatorView *bufferingSpinner;
@property (nonatomic, strong) UIView *unsupportedVideoCard;

@property (nonatomic, strong, nullable, readonly) NativeLayoutResult *defaultLayoutResult;
@property (nonatomic, strong, nullable, readonly) NativeLayoutResult *customLayoutResult;
@property (nonatomic, strong, nullable, readonly) NativeLayoutResult *activeLayoutResult;

@property (nonatomic, assign, readonly) BOOL isFullscreen;
@property (nonatomic, assign, readonly, getter=isControlsVisible) BOOL controlsVisible;
@property (nonatomic, assign) BOOL autoAdjustSafeArea;
@property (nonatomic, assign) BOOL enableCustomLayout;
@property (nonatomic, copy, nullable) void (^onFullscreenToggleRequested)(BOOL isFullscreen);
@property (nonatomic, copy, nullable) void (^onCaptionsToggleRequested)(void);
@property (nonatomic, copy, nullable) void (^onPlaybackRateSelected)(float rate);
@property (nonatomic, copy, nullable) void (^onResizeModeSelected)(NSString *mode);
@property (nonatomic, copy, nullable) void (^onCustomActionRequested)(NSString *action, NSString *controlId);

@property (nonatomic, strong) MenuOverlayView *settingsMenu;
@property (nonatomic, assign) float currentPlaybackRate;
@property (nonatomic, copy) NSString *currentResizeMode;

#ifdef __cplusplus
- (void)setCoordinator:(nullable PlayerCore::PlayerStateCoordinator *)coordinator;
#endif

- (void)setVideoPlayer:(AVPlayer *)player;
@property (nonatomic, copy, nullable) NSString *title;
- (void)setCaptionsVisible:(BOOL)visible;
- (void)setCaptionsActive:(BOOL)active;
- (void)setMuted:(BOOL)muted;
- (void)setFullscreen:(BOOL)isFullscreen;
- (void)setShowFullscreenButton:(BOOL)show;
- (void)setAutoAdjustSafeArea:(BOOL)autoAdjust;
- (void)setIconsJSON:(nullable NSString *)iconsJSON;
- (void)setAccentColorHex:(nullable NSString *)colorHex;
- (void)setTrackColorHex:(nullable NSString *)colorHex;
- (void)setBufferColorHex:(nullable NSString *)colorHex;
- (void)setSkipIntervalSeconds:(NSInteger)seconds;
- (void)setShowRewindButton:(BOOL)show;
- (void)setShowForwardButton:(BOOL)show;
- (void)setShowPlayPauseButton:(BOOL)show;
- (void)setShowSettingsButton:(BOOL)show;
- (void)setAutoHideTimeoutMs:(NSInteger)timeoutMs;
- (void)setEnableCustomLayout:(BOOL)enabled;
- (void)setControlsAllowed:(BOOL)allowed;
- (void)setControlsVisible:(BOOL)visible;
- (void)showControlsAnimated:(BOOL)animated;
- (void)hideControlsAnimated:(BOOL)animated;
- (void)resetAutoHideTimer;
- (void)setVideoTrackSupported:(BOOL)supported;

@end

NS_ASSUME_NONNULL_END
