//
//  RCTVideoPlayer.mm
//  Player
//
//  Created by Ashok Ammineni on 16/12/25.
//

#import "RCTVideoPlayer.h"
#import <Foundation/Foundation.h>
#import <AVFoundation/AVFoundation.h>
#import <AVKit/AVKit.h>
#import <React/RCTLog.h>

#import <react/renderer/components/AppSpec/ComponentDescriptors.h>
#import <react/renderer/components/AppSpec/EventEmitters.h>
#import <react/renderer/components/AppSpec/Props.h>
#import <react/renderer/components/AppSpec/RCTComponentViewHelpers.h>

#import <React/RCTFabricComponentsPlugins.h>

#import "ControlLayer.h"
#import "Core/AVPlayerAdapter.h"
#import "../../cpp/PlayerStateCoordinator.hpp"
#import "OrientationManager.h"
#import "Metadata/MediaMetadataResolver.h"
#import "Subtitles/SubtitleManager.h"
#import "Thumbnail/ThumbnailProvider.h"
#import "MediaSession/MediaSessionManager.h"

using namespace facebook::react;

#pragma mark - Orientation Manager Implementation

static UIInterfaceOrientationMask sSupportedOrientationMask = UIInterfaceOrientationMaskPortrait;

@implementation OrientationManager

+ (UIInterfaceOrientationMask)supportedInterfaceOrientations {
  return sSupportedOrientationMask;
}

+ (void)setSupportedInterfaceOrientations:(UIInterfaceOrientationMask)mask {
  sSupportedOrientationMask = mask;
}

@end

#pragma mark - Fullscreen Container View

@interface FullscreenPlayerContainerView : UIView
@property (nonatomic, weak) AVPlayerLayer *playerLayer;
@property (nonatomic, assign) BOOL autoAdjustSafeArea;
@end

@implementation FullscreenPlayerContainerView

- (void)layoutSubviews {
  [super layoutSubviews];
  if (self.playerLayer) {
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    UIEdgeInsets insets = self.autoAdjustSafeArea ? self.safeAreaInsets : UIEdgeInsetsZero;
    self.playerLayer.frame = UIEdgeInsetsInsetRect(self.bounds, insets);
    [CATransaction commit];
  }
}

@end

#pragma mark - RCTVideoPlayer

class RCTVideoPlayerObserverImpl;

#if !TARGET_OS_TV
@interface RCTVideoPlayer () <RCTVideoPlayerViewProtocol, SubtitleManagerDelegate, MediaSessionManagerDelegate, AVPictureInPictureControllerDelegate> {
    std::unique_ptr<PlayerCore::PlayerStateCoordinator> _coordinator;
    std::shared_ptr<RCTVideoPlayerObserverImpl> _coordinatorObserver;
    AVPictureInPictureController *_pipController;
}
#else
@interface RCTVideoPlayer () <RCTVideoPlayerViewProtocol, SubtitleManagerDelegate, MediaSessionManagerDelegate> {
    std::unique_ptr<PlayerCore::PlayerStateCoordinator> _coordinator;
    std::shared_ptr<RCTVideoPlayerObserverImpl> _coordinatorObserver;
}
#endif

@property (nonatomic, strong, nullable) AVPlayer *player;
@property (nonatomic, strong, nullable) AVPlayerLayer *playerLayer;
@property (nonatomic, strong, nullable) ControlLayer *controlsLayer;
@property (nonatomic, strong, nullable) AVPlayerAdapter *adapter;
@property (nonatomic, copy, nullable) NSString *currentVideoUrl;
@property (nonatomic, copy, nullable) NSString *currentPosterUrl;
@property (nonatomic, copy, nullable) NSDictionary<NSString *, NSString *> *headers;
@property (nonatomic, copy, nullable) NSDictionary<NSString *, id> *drmConfig;
@property (nonatomic, strong, nullable) FullscreenPlayerContainerView *fullscreenContainerView;
@property (nonatomic, assign) BOOL isFullscreenActive;
@property (nonatomic, assign) BOOL isFullscreenTransitioning;
@property (nonatomic, assign) BOOL pendingInitialFullscreen;
@property (nonatomic, assign) BOOL autoAdjustSafeArea;
@property (nonatomic, assign) BOOL isPiPActiveOrStarting;
@property (nonatomic, strong, nullable) NSNumber *pendingSeekTo;
@property (nonatomic, strong, nullable) NSArray<NSLayoutConstraint *> *controlsConstraints;
@property (nonatomic, strong) MediaMetadataResolver *metadataResolver;
@property (nonatomic, strong) SubtitleManager *subtitleManager;
@property (nonatomic, strong) ThumbnailProvider *thumbnailProvider;
@property (nonatomic, strong, nullable) MediaSessionManager *mediaSessionManager;
@property (nonatomic, strong, nullable) id timeObserverToken;
@property (nonatomic, strong, nullable) UIImageView *posterView;
@property (nonatomic, assign) BOOL hasExplicitPoster;
@property (nonatomic, assign) BOOL hasStartedPlayback;
@property (nonatomic, assign) BOOL hasEmittedLoad;
@property (nonatomic, assign) BOOL hasEmittedEnd;
@property (nonatomic, assign) BOOL lastEmittedBuffering;

- (void)handleCoordinatorStateChanged:(PlayerCore::PlaybackState)newState oldState:(PlayerCore::PlaybackState)oldState;
- (void)handleCoordinatorTimeUpdated:(double)currentTime duration:(double)duration;
- (void)emitVideoError:(int)code message:(NSString *)message;

@end

class RCTVideoPlayerObserverImpl : public PlayerCore::IPlayerStateObserver {
public:
  explicit RCTVideoPlayerObserverImpl(__weak RCTVideoPlayer *playerView)
      : playerView_(playerView) {}
  virtual ~RCTVideoPlayerObserverImpl() = default;

  void onStateChanged(PlayerCore::PlaybackState newState,
                      PlayerCore::PlaybackState oldState) override {
    dispatch_async(dispatch_get_main_queue(), ^{
      RCTVideoPlayer *strongSelf = playerView_;
      if (strongSelf) {
        [strongSelf handleCoordinatorStateChanged:newState oldState:oldState];
      }
    });
  }

  void onTimeUpdated(double currentTime, double duration) override {
    dispatch_async(dispatch_get_main_queue(), ^{
      RCTVideoPlayer *strongSelf = playerView_;
      if (strongSelf) {
        [strongSelf handleCoordinatorTimeUpdated:currentTime duration:duration];
      }
    });
  }

  void onBufferUpdated(double /*bufferedTime*/, double /*percentage*/) override {}
  void onMuteChanged(bool /*isMuted*/, float /*volume*/) override {}
  void onPlaybackRateChanged(float /*rate*/) override {}
  void onError(int errorCode, const std::string &message) override {
    std::string msgCopy = message;
    dispatch_async(dispatch_get_main_queue(), ^{
      RCTVideoPlayer *strongSelf = playerView_;
      if (strongSelf) {
        NSString *nsMsg = [NSString stringWithUTF8String:msgCopy.c_str()] ?: @"Playback error";
        [strongSelf emitVideoError:errorCode message:nsMsg];
      }
    });
  }

private:
  __weak RCTVideoPlayer *playerView_;
};

@implementation RCTVideoPlayer

+ (void)load {
  [super load];
}

+ (ComponentDescriptorProvider)componentDescriptorProvider {
  return concreteComponentDescriptorProvider<VideoPlayerComponentDescriptor>();
}

- (instancetype)initWithFrame:(CGRect)frame {
  if (self = [super initWithFrame:frame]) {
    static const auto defaultProps = std::make_shared<const VideoPlayerProps>();
    _props = defaultProps;

    self.backgroundColor = UIColor.blackColor;
    _autoAdjustSafeArea = YES;
    _coordinator = std::make_unique<PlayerCore::PlayerStateCoordinator>();
    _metadataResolver = [[MediaMetadataResolver alloc] init];
    _subtitleManager = [[SubtitleManager alloc] init];
    _subtitleManager.delegate = self;
    _thumbnailProvider = [[ThumbnailProvider alloc] init];
    _posterView = [[UIImageView alloc] initWithFrame:self.bounds];
    _posterView.contentMode = UIViewContentModeScaleAspectFit;
    _posterView.clipsToBounds = YES;
    _posterView.layer.zPosition = 0.5;
    _posterView.hidden = YES;
    [self addSubview:_posterView];
  }
  return self;
}

- (void)didMoveToWindow {
  [super didMoveToWindow];
  if (self.window && self.pendingInitialFullscreen && !self.isFullscreenActive) {
    self.pendingInitialFullscreen = NO;
    [self setFullscreenMode:YES notifyJS:NO];
  }
}

- (void)loadPosterWithURLString:(nullable NSString *)posterStr {
  self.currentPosterUrl = [posterStr copy];
  if (!posterStr || posterStr.length == 0) {
    self.hasExplicitPoster = NO;
    self.posterView.image = nil;
    self.posterView.hidden = YES;
    return;
  }
  self.hasExplicitPoster = YES;
  NSString *requestedPoster = [posterStr copy];
  __weak RCTVideoPlayer *weakSelf = self;
  [self.thumbnailProvider loadImageForURL:requestedPoster
                                  headers:self.headers
                               completion:^(UIImage * _Nullable image) {
    RCTVideoPlayer *strongSelf = weakSelf;
    if (!strongSelf || ![strongSelf.currentPosterUrl isEqualToString:requestedPoster]) {
      return;
    }
    if (image) {
      strongSelf.posterView.image = image;
      strongSelf.posterView.hidden = strongSelf.hasStartedPlayback || (strongSelf.player.timeControlStatus == AVPlayerTimeControlStatusPlaying);
    }
  }];
}

- (void)updateProps:(Props::Shared const &)props oldProps:(Props::Shared const &)oldProps {
  const auto newPropsShared = std::static_pointer_cast<VideoPlayerProps const>(props);
  const auto oldPropsShared = oldProps ? std::static_pointer_cast<VideoPlayerProps const>(oldProps) : nullptr;
  const auto &newViewProps = *newPropsShared;
  const auto *oldViewPropsPtr = oldPropsShared ? oldPropsShared.get() : nullptr;

  // Update _props first so helper methods (e.g. loadVideoURLString:) always see current prop values
  [super updateProps:props oldProps:oldProps];

  // 1. Headers Update
  if (!oldViewPropsPtr || oldViewPropsPtr->headers != newViewProps.headers || !self.headers) {
    if (!newViewProps.headers.empty()) {
      NSData *data = [NSData dataWithBytes:newViewProps.headers.data() length:newViewProps.headers.size()];
      id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
      if ([json isKindOfClass:[NSDictionary class]]) {
        self.headers = (NSDictionary<NSString *, NSString *> *)json;
      }
    } else {
      self.headers = nil;
    }
  }

  // 2. DRM Config Update
  if (!oldViewPropsPtr || oldViewPropsPtr->drm != newViewProps.drm || !self.drmConfig) {
    if (!newViewProps.drm.empty()) {
      NSData *data = [NSData dataWithBytes:newViewProps.drm.data() length:newViewProps.drm.size()];
      id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
      if ([json isKindOfClass:[NSDictionary class]]) {
        self.drmConfig = (NSDictionary<NSString *, id> *)json;
      }
    } else {
      self.drmConfig = nil;
    }
  }

  // 3. Video URL Update - ONLY load video if URL actually changed or player is uninitialized
  NSString *newUrlStr = [NSString stringWithUTF8String:newViewProps.videoUrl.c_str()];
  BOOL urlChanged = ![_currentVideoUrl isEqualToString:newUrlStr];
  BOOL needsLoadVideo = (!self.player || urlChanged) && !newViewProps.videoUrl.empty();
  if (needsLoadVideo) {
    [self loadVideoURLString:newUrlStr];
  } else if (self.adapter) {
    [self.adapter configureHeaders:self.headers drmConfig:self.drmConfig];
  }

  // 4. Play / Pause prop
  if (_coordinator) {
    if (!oldViewPropsPtr || oldViewPropsPtr->play != newViewProps.play || needsLoadVideo) {
      if (newViewProps.play) {
        _coordinator->requestPlay();
      } else {
        _coordinator->requestPause();
      }
    }
  }

  // 5. Direct SeekTo prop (handles initial seekTo on Ready + subsequent seek updates)
  if ((!oldViewPropsPtr || oldViewPropsPtr->seekTo != newViewProps.seekTo) && newViewProps.seekTo >= 0) {
    self.pendingSeekTo = @(newViewProps.seekTo);
    if (_coordinator) {
      PlayerCore::PlaybackState st = _coordinator->getSnapshot().state;
      if (st != PlayerCore::PlaybackState::Idle && st != PlayerCore::PlaybackState::Loading) {
        self.pendingSeekTo = nil;
        _coordinator->requestSeek((double)newViewProps.seekTo);
      }
    }
  }

  // 6. Video Title Update (runs through MediaMetadataResolver on change or clear)
  if (self.controlsLayer && (!oldViewPropsPtr || oldViewPropsPtr->title != newViewProps.title || needsLoadVideo)) {
    NSString *explicitTitle = !newViewProps.title.empty() ? [NSString stringWithUTF8String:newViewProps.title.c_str()] : nil;
    NSURL *currentUrl = self.currentVideoUrl ? [NSURL URLWithString:self.currentVideoUrl] : nil;
    MediaMetadataInfo *info = [self.metadataResolver resolveWithExplicitTitle:explicitTitle
                                                                   playerItem:self.player.currentItem
                                                                          url:currentUrl];
    [self.controlsLayer setTitle:info.title];
  }

  // 7. Video Gravity / ResizeMode Update (syncs both AVPlayerLayer and Settings Menu selection)
  if (!oldViewPropsPtr || oldViewPropsPtr->resizeMode != newViewProps.resizeMode || needsLoadVideo) {
    NSString *modeStr = !newViewProps.resizeMode.empty()
      ? [NSString stringWithUTF8String:newViewProps.resizeMode.c_str()]
      : @"contain";
    if ([modeStr isEqualToString:@"cover"]) {
      self.playerLayer.videoGravity = AVLayerVideoGravityResizeAspectFill;
    } else if ([modeStr isEqualToString:@"stretch"]) {
      self.playerLayer.videoGravity = AVLayerVideoGravityResize;
    } else {
      modeStr = @"contain";
      self.playerLayer.videoGravity = AVLayerVideoGravityResizeAspect;
    }
    if (self.controlsLayer) {
      [self.controlsLayer setCurrentResizeMode:modeStr];
    }
  }

  // 8. Fullscreen button display prop
  if (!oldViewPropsPtr || oldViewPropsPtr->showFullscreenButton != newViewProps.showFullscreenButton || needsLoadVideo) {
    [self.controlsLayer setShowFullscreenButton:newViewProps.showFullscreenButton];
  }

  // 9. Fullscreen prop update (handles initial fullscreen={true} once window attaches + runtime toggles)
  if (!oldViewPropsPtr) {
    if (newViewProps.fullscreen) {
      if (self.window) {
        [self setFullscreenMode:YES notifyJS:NO];
      } else {
        self.pendingInitialFullscreen = YES;
      }
    }
  } else if (oldViewPropsPtr->fullscreen != newViewProps.fullscreen) {
    self.pendingInitialFullscreen = NO;
    [self setFullscreenMode:newViewProps.fullscreen notifyJS:NO];
  }

  // 10. Auto adjust safe area prop update
  if (!oldViewPropsPtr || oldViewPropsPtr->autoAdjustSafeArea != newViewProps.autoAdjustSafeArea || needsLoadVideo) {
    [self setAutoAdjustSafeAreaMode:newViewProps.autoAdjustSafeArea];
  }

  // 10b. Custom layout prop update
  if (self.controlsLayer && (!oldViewPropsPtr || oldViewPropsPtr->enableCustomLayout != newViewProps.enableCustomLayout || needsLoadVideo)) {
    [self.controlsLayer setEnableCustomLayout:newViewProps.enableCustomLayout];
  }

  // 11. Custom Icons JSON (empty clears back to AOT defaults)
  if (self.controlsLayer && (!oldViewPropsPtr || oldViewPropsPtr->icons != newViewProps.icons || needsLoadVideo)) {
    NSString *iconsStr = !newViewProps.icons.empty() ? [NSString stringWithUTF8String:newViewProps.icons.c_str()] : nil;
    [self.controlsLayer setIconsJSON:iconsStr];
  }

  // 12. Colors (accent, track, buffer — empty resets back to AOT/base theme)
  if (self.controlsLayer && (!oldViewPropsPtr || oldViewPropsPtr->accentColor != newViewProps.accentColor || needsLoadVideo)) {
    NSString *colorStr = !newViewProps.accentColor.empty() ? [NSString stringWithUTF8String:newViewProps.accentColor.c_str()] : nil;
    [self.controlsLayer setAccentColorHex:colorStr];
  }
  if (self.controlsLayer && (!oldViewPropsPtr || oldViewPropsPtr->trackColor != newViewProps.trackColor || needsLoadVideo)) {
    NSString *colorStr = !newViewProps.trackColor.empty() ? [NSString stringWithUTF8String:newViewProps.trackColor.c_str()] : nil;
    [self.controlsLayer setTrackColorHex:colorStr];
  }
  if (self.controlsLayer && (!oldViewPropsPtr || oldViewPropsPtr->bufferColor != newViewProps.bufferColor || needsLoadVideo)) {
    NSString *colorStr = !newViewProps.bufferColor.empty() ? [NSString stringWithUTF8String:newViewProps.bufferColor.c_str()] : nil;
    [self.controlsLayer setBufferColorHex:colorStr];
  }

  // 13. Skip interval & Button visibility
  if (!oldViewPropsPtr || oldViewPropsPtr->skipInterval != newViewProps.skipInterval || needsLoadVideo) {
    NSInteger skipSec = newViewProps.skipInterval > 0 ? newViewProps.skipInterval : 15;
    if (self.controlsLayer) {
      [self.controlsLayer setSkipIntervalSeconds:skipSec];
    }
    if (self.mediaSessionManager) {
      [self.mediaSessionManager updateSkipInterval:(NSTimeInterval)skipSec];
    }
  }
  if (self.controlsLayer && (!oldViewPropsPtr || oldViewPropsPtr->showRewindButton != newViewProps.showRewindButton || needsLoadVideo)) {
    [self.controlsLayer setShowRewindButton:newViewProps.showRewindButton];
  }
  if (self.controlsLayer && (!oldViewPropsPtr || oldViewPropsPtr->showForwardButton != newViewProps.showForwardButton || needsLoadVideo)) {
    [self.controlsLayer setShowForwardButton:newViewProps.showForwardButton];
  }
  if (self.controlsLayer && (!oldViewPropsPtr || oldViewPropsPtr->showPlayPauseButton != newViewProps.showPlayPauseButton || needsLoadVideo)) {
    [self.controlsLayer setShowPlayPauseButton:newViewProps.showPlayPauseButton];
  }
  if (self.controlsLayer && (!oldViewPropsPtr || oldViewPropsPtr->showSettingsButton != newViewProps.showSettingsButton || needsLoadVideo)) {
    [self.controlsLayer setShowSettingsButton:newViewProps.showSettingsButton];
  }

  // 14. Auto-hide timeout & Controls visibility
  if (self.controlsLayer && (!oldViewPropsPtr || oldViewPropsPtr->autoHideTimeout != newViewProps.autoHideTimeout || needsLoadVideo)) {
    [self.controlsLayer setAutoHideTimeoutMs:newViewProps.autoHideTimeout];
  }
  if (self.controlsLayer && (!oldViewPropsPtr || oldViewPropsPtr->controls != newViewProps.controls || needsLoadVideo)) {
    [self.controlsLayer setControlsAllowed:newViewProps.controls];
  }

  // 15. Muted & Volume (clamped 0.0..1.0 and routed via Coordinator)
  if (!oldViewPropsPtr || oldViewPropsPtr->muted != newViewProps.muted) {
    if (self.player) {
      self.player.muted = newViewProps.muted;
    }
    if (_coordinator) {
      _coordinator->requestMute(newViewProps.muted);
    }
    if (self.controlsLayer) {
      [self.controlsLayer setMuted:newViewProps.muted];
    }
  }
  if (!oldViewPropsPtr || oldViewPropsPtr->volume != newViewProps.volume) {
    float vol = MAX(0.0f, MIN(1.0f, (float)newViewProps.volume));
    if (self.player) {
      self.player.volume = vol;
    }
    if (_coordinator) {
      _coordinator->requestVolume(vol);
    }
  }

  // 16. Loop (synced to both AVPlayerAdapter and Coordinator)
  if (!oldViewPropsPtr || oldViewPropsPtr->loop != newViewProps.loop) {
    if (self.adapter) {
      self.adapter.loop = newViewProps.loop;
    }
    if (_coordinator) {
      _coordinator->requestLoop(newViewProps.loop);
    }
  }

  // 17. Poster (reloads on poster change or headers change)
  if (!oldViewPropsPtr || oldViewPropsPtr->poster != newViewProps.poster || oldViewPropsPtr->headers != newViewProps.headers) {
    NSString *posterStr = !newViewProps.poster.empty() ? [NSString stringWithUTF8String:newViewProps.poster.c_str()] : nil;
    [self loadPosterWithURLString:posterStr];
  }
}

- (void)setAutoAdjustSafeAreaMode:(BOOL)autoAdjust {
  _autoAdjustSafeArea = autoAdjust;
  [self.controlsLayer setAutoAdjustSafeArea:autoAdjust];
  if (self.fullscreenContainerView) {
    self.fullscreenContainerView.autoAdjustSafeArea = autoAdjust;
    [self.fullscreenContainerView setNeedsLayout];
  }
  [self updateControlsConstraints];
  [self setNeedsLayout];
}

- (void)updateControlsConstraints {
  if (self.controlsConstraints.count > 0) {
    [NSLayoutConstraint deactivateConstraints:self.controlsConstraints];
  }
  if (!self.controlsLayer || self.controlsLayer.superview != self) {
    return;
  }
  self.controlsLayer.translatesAutoresizingMaskIntoConstraints = NO;
  if (self.autoAdjustSafeArea) {
    self.controlsConstraints = @[
      [self.controlsLayer.leadingAnchor constraintEqualToAnchor:self.safeAreaLayoutGuide.leadingAnchor],
      [self.controlsLayer.trailingAnchor constraintEqualToAnchor:self.safeAreaLayoutGuide.trailingAnchor],
      [self.controlsLayer.topAnchor constraintEqualToAnchor:self.safeAreaLayoutGuide.topAnchor],
      [self.controlsLayer.bottomAnchor constraintEqualToAnchor:self.safeAreaLayoutGuide.bottomAnchor]
    ];
  } else {
    self.controlsConstraints = @[
      [self.controlsLayer.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
      [self.controlsLayer.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
      [self.controlsLayer.topAnchor constraintEqualToAnchor:self.topAnchor],
      [self.controlsLayer.bottomAnchor constraintEqualToAnchor:self.bottomAnchor]
    ];
  }
  [NSLayoutConstraint activateConstraints:self.controlsConstraints];
}

- (void)loadVideoURLString:(NSString *)urlString {
  if ([_currentVideoUrl isEqualToString:urlString] && self.player != nil) {
    return;
  }
  _currentVideoUrl = [urlString copy];

  if (self.lastEmittedBuffering) {
    self.lastEmittedBuffering = NO;
    [self emitBuffer:NO];
  }
  self.hasEmittedLoad = NO;
  self.hasEmittedEnd = NO;
  self.hasStartedPlayback = NO;

  [self cleanup];
  [self emitScriptLoading:@"success"];

  NSURL *url = [NSURL URLWithString:urlString];
  if (!url) {
    RCTLogError(@"[VideoPlayer] Invalid URL: %@", urlString);
    [self emitScriptError:@"error"];
    [self emitResult:@"error"];
    [self emitError:@"error"];
    [self emitVideoError:1002 message:@"Invalid video URL"];
    return;
  }

  // Configure audio session for background playback and movie mode
  NSError *audioError = nil;
  AVAudioSession *session = [AVAudioSession sharedInstance];
  [session setCategory:AVAudioSessionCategoryPlayback
                  mode:AVAudioSessionModeMoviePlayback
               options:0
                 error:&audioError];
  if (audioError) {
    NSLog(@"[RCTVideoPlayer] Audio session category error: %@", audioError);
  }
  audioError = nil;
  [session setActive:YES error:&audioError];
  if (audioError) {
    NSLog(@"[RCTVideoPlayer] Audio session activation error: %@", audioError);
  }

  [[NSNotificationCenter defaultCenter] removeObserver:self
                                                  name:AVAudioSessionInterruptionNotification
                                                object:nil];
  [[NSNotificationCenter defaultCenter] removeObserver:self
                                                  name:AVAudioSessionRouteChangeNotification
                                                object:nil];

  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(handleAudioInterruption:)
                                               name:AVAudioSessionInterruptionNotification
                                             object:nil];

  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(handleAudioRouteChange:)
                                               name:AVAudioSessionRouteChangeNotification
                                             object:nil];

#if !TARGET_OS_TV
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(handleAppDidEnterBackground:)
                                               name:UIApplicationDidEnterBackgroundNotification
                                             object:nil];
#endif

  // 1. Recreate Coordinator & Engine Adapter
  _coordinator = std::make_unique<PlayerCore::PlayerStateCoordinator>();
  _coordinatorObserver = std::make_shared<RCTVideoPlayerObserverImpl>(self);
  _coordinator->addObserver(_coordinatorObserver);
  self.adapter = [[AVPlayerAdapter alloc] initWithCoordinator:_coordinator.get()];
  [self.adapter configureHeaders:self.headers drmConfig:self.drmConfig];
  [self.adapter loadURL:url];
  self.player = self.adapter.player;

  // 2. Video Render Surface (AVPlayerLayer)
  self.playerLayer = [AVPlayerLayer playerLayerWithPlayer:self.player];
  const auto &props = *std::static_pointer_cast<VideoPlayerProps const>(_props);
  if (props.resizeMode == "cover") {
    self.playerLayer.videoGravity = AVLayerVideoGravityResizeAspectFill;
  } else if (props.resizeMode == "stretch") {
    self.playerLayer.videoGravity = AVLayerVideoGravityResize;
  } else {
    self.playerLayer.videoGravity = AVLayerVideoGravityResizeAspect;
  }
  self.playerLayer.zPosition = 0;
  UIEdgeInsets insets = self.autoAdjustSafeArea ? self.safeAreaInsets : UIEdgeInsetsZero;
  CGRect safeBounds = UIEdgeInsetsInsetRect(self.bounds, insets);
  self.playerLayer.frame = safeBounds;
  if (self.posterView) {
    self.posterView.frame = safeBounds;
    [self.layer insertSublayer:self.playerLayer below:self.posterView.layer];
  } else {
    [self.layer addSublayer:self.playerLayer];
  }

  // 3. Picture in Picture Controller Setup (iOS only)
#if !TARGET_OS_TV
  if ([AVPictureInPictureController isPictureInPictureSupported]) {
    _pipController = [[AVPictureInPictureController alloc] initWithPlayerLayer:self.playerLayer];
    _pipController.delegate = self;
    if (@available(iOS 14.2, *)) {
      _pipController.canStartPictureInPictureAutomaticallyFromInline = YES;
    }
  }
#endif

  // 4. Control Overlay Layer
  self.controlsLayer = [[ControlLayer alloc] initWithFrame:self.bounds];
  [self.controlsLayer setCoordinator:_coordinator.get()];
  [self.controlsLayer setVideoPlayer:self.player];
  [self.controlsLayer setAutoAdjustSafeArea:self.autoAdjustSafeArea];
  self.controlsLayer.layer.zPosition = 1;
  [self addSubview:self.controlsLayer];

  [self updateControlsConstraints];

  // 5. MediaSession / NowPlaying & Remote Commands Setup
  self.mediaSessionManager = [[MediaSessionManager alloc] init];
  self.mediaSessionManager.delegate = self;
  NSTimeInterval skipInterval = props.skipInterval > 0 ? props.skipInterval : 15.0;
  [self.mediaSessionManager setupRemoteCommandsWithSkipInterval:skipInterval];

  __weak RCTVideoPlayer *weakSelf = self;
  CMTime periodicInterval = CMTimeMake(1, 1);
  self.timeObserverToken = [self.player addPeriodicTimeObserverForInterval:periodicInterval
                                                                     queue:dispatch_get_main_queue()
                                                                usingBlock:^(CMTime time) {
    RCTVideoPlayer *strongSelf = weakSelf;
    if (!strongSelf || !strongSelf.player) return;
    NSTimeInterval currentTime = CMTimeGetSeconds(time);
    NSTimeInterval duration = CMTimeGetSeconds(strongSelf.player.currentItem.duration);
    float rate = strongSelf.player.rate;
    NSString *title = strongSelf.controlsLayer.title ?: @"";
    if (currentTime > 0.1 && strongSelf.posterView && !strongSelf.posterView.hidden) {
      strongSelf.posterView.hidden = YES;
    }
    [strongSelf.mediaSessionManager updateNowPlayingInfoWithTitle:title
                                                     currentTime:currentTime
                                                        duration:isnan(duration) ? 0 : duration
                                                    playbackRate:rate];
  }];

  self.controlsLayer.onFullscreenToggleRequested = ^(BOOL isFullscreen) {
    [weakSelf setFullscreenMode:isFullscreen notifyJS:YES];
  };
  self.controlsLayer.onCaptionsToggleRequested = ^{
    [weakSelf.subtitleManager toggleSubtitles];
  };
  self.controlsLayer.onPlaybackRateSelected = ^(float rate) {
    RCTVideoPlayer *strongSelf = weakSelf;
    if (!strongSelf) return;
    NSTimeInterval duration = strongSelf.player.currentItem ? CMTimeGetSeconds(strongSelf.player.currentItem.duration) : 0;
    [strongSelf.mediaSessionManager updateNowPlayingInfoWithTitle:strongSelf.controlsLayer.title
                                                     currentTime:CMTimeGetSeconds(strongSelf.player.currentTime)
                                                        duration:isnan(duration) ? 0 : duration
                                                    playbackRate:rate];
    [strongSelf emitPlaybackRateChange:rate];
  };
  self.controlsLayer.onResizeModeSelected = ^(NSString *mode) {
    RCTVideoPlayer *strongSelf = weakSelf;
    if (!strongSelf) return;
    if ([mode isEqualToString:@"cover"]) {
      strongSelf.playerLayer.videoGravity = AVLayerVideoGravityResizeAspectFill;
    } else if ([mode isEqualToString:@"stretch"]) {
      strongSelf.playerLayer.videoGravity = AVLayerVideoGravityResize;
    } else {
      strongSelf.playerLayer.videoGravity = AVLayerVideoGravityResizeAspect;
    }
  };
  self.controlsLayer.onCustomActionRequested = ^(NSString *action, NSString *controlId) {
    [weakSelf emitCustomAction:action controlId:controlId];
  };
  [self.subtitleManager attachPlayerItem:self.player.currentItem];

  self.adapter.onItemReadyToPlay = ^(AVPlayerItem *item) {
    RCTVideoPlayer *strongSelf = weakSelf;
    if (!strongSelf) return;
    [strongSelf.subtitleManager attachPlayerItem:item];
    const auto &currentProps = *std::static_pointer_cast<VideoPlayerProps const>(strongSelf->_props);
    NSString *propTitle = !currentProps.title.empty() ? [NSString stringWithUTF8String:currentProps.title.c_str()] : nil;
    MediaMetadataInfo *resolvedInfo = [strongSelf.metadataResolver resolveWithExplicitTitle:propTitle
                                                                                 playerItem:item
                                                                                        url:url];
    dispatch_async(dispatch_get_main_queue(), ^{
      if (!strongSelf.isFullscreenActive && strongSelf.playerLayer) {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        UIEdgeInsets insets = strongSelf.autoAdjustSafeArea ? strongSelf.safeAreaInsets : UIEdgeInsetsZero;
        strongSelf.playerLayer.frame = UIEdgeInsetsInsetRect(strongSelf.bounds, insets);
        [CATransaction commit];
      }
      if (!strongSelf.player) {
        return;
      }
      [strongSelf.controlsLayer setTitle:resolvedInfo.title];
      CMTime itemDuration = item.duration;
      NSTimeInterval rawDuration = CMTimeGetSeconds(itemDuration);
      double safeDuration = (CMTIME_IS_VALID(itemDuration) && !CMTIME_IS_INDEFINITE(itemDuration) && !isnan(rawDuration) && rawDuration > 0.0) ? rawDuration : 0.0;
      if (!strongSelf.hasEmittedLoad) {
        strongSelf.hasEmittedLoad = YES;
        CGSize videoSize = item.presentationSize;
        if (videoSize.width <= 0 || videoSize.height <= 0) {
          NSArray<AVAssetTrack *> *videoTracks = [item.asset tracksWithMediaType:AVMediaTypeVideo];
          AVAssetTrack *firstTrack = videoTracks.firstObject;
          if (firstTrack) {
            CGSize transformed = CGSizeApplyAffineTransform(firstTrack.naturalSize, firstTrack.preferredTransform);
            videoSize = CGSizeMake(fabs(transformed.width), fabs(transformed.height));
          }
        }
        double natWidth = (!isnan(videoSize.width) && videoSize.width > 0.0) ? videoSize.width : 0.0;
        double natHeight = (!isnan(videoSize.height) && videoSize.height > 0.0) ? videoSize.height : 0.0;
        [strongSelf emitLoadWithDuration:safeDuration width:natWidth height:natHeight];
        [strongSelf emitResult:@"success"];
      }
      if (strongSelf.pendingSeekTo != nil && strongSelf->_coordinator) {
        double targetSeek = strongSelf.pendingSeekTo.doubleValue;
        strongSelf.pendingSeekTo = nil;
        if (targetSeek >= 0.0) {
          strongSelf->_coordinator->requestSeek(targetSeek);
        }
      }
      [strongSelf.mediaSessionManager updateNowPlayingInfoWithTitle:resolvedInfo.title
                                                       currentTime:CMTimeGetSeconds(strongSelf.player.currentTime)
                                                          duration:safeDuration
                                                      playbackRate:strongSelf.player.rate];
    });
  };

  self.adapter.onVideoTrackSupportDetermined = ^(BOOL hasVideo, BOOL isVideoSupported) {
    RCTVideoPlayer *strongSelf = weakSelf;
    if (!strongSelf) return;
    dispatch_async(dispatch_get_main_queue(), ^{
      if (hasVideo && !isVideoSupported) {
        [strongSelf.controlsLayer setVideoTrackSupported:NO];
        [strongSelf emitUnsupportedVideo:YES reason:@"Video codec not supported by OS"];
        [strongSelf emitVideoError:1001 message:@"Video format not supported by OS. Playing audio only."];
      } else {
        [strongSelf.controlsLayer setVideoTrackSupported:YES];
      }
    });
  };
  [self.controlsLayer setFullscreen:props.fullscreen];
  [self.controlsLayer setShowFullscreenButton:props.showFullscreenButton];

  if (!props.icons.empty()) {
    [self.controlsLayer setIconsJSON:[NSString stringWithUTF8String:props.icons.c_str()]];
  }
  if (!props.accentColor.empty()) {
    [self.controlsLayer setAccentColorHex:[NSString stringWithUTF8String:props.accentColor.c_str()]];
  }
  if (!props.trackColor.empty()) {
    [self.controlsLayer setTrackColorHex:[NSString stringWithUTF8String:props.trackColor.c_str()]];
  }
  if (!props.bufferColor.empty()) {
    [self.controlsLayer setBufferColorHex:[NSString stringWithUTF8String:props.bufferColor.c_str()]];
  }
  if (props.skipInterval > 0) {
    [self.controlsLayer setSkipIntervalSeconds:props.skipInterval];
  }
  [self.controlsLayer setShowRewindButton:props.showRewindButton];
  [self.controlsLayer setShowForwardButton:props.showForwardButton];
  [self.controlsLayer setShowPlayPauseButton:props.showPlayPauseButton];
  [self.controlsLayer setShowSettingsButton:props.showSettingsButton];
  if (props.autoHideTimeout > 0) {
    [self.controlsLayer setAutoHideTimeoutMs:props.autoHideTimeout];
  }
  [self.controlsLayer setControlsAllowed:props.controls];

  self.player.muted = props.muted;
  if (_coordinator) {
    _coordinator->requestMute(props.muted);
    _coordinator->requestVolume(MAX(0.0f, MIN(1.0f, (float)props.volume)));
    _coordinator->requestLoop(props.loop);
  }
  [self.controlsLayer setMuted:props.muted];
  self.player.volume = MAX(0.0f, MIN(1.0f, (float)props.volume));
  self.adapter.loop = props.loop;
  if (!props.poster.empty()) {
    NSString *posterStr = [NSString stringWithUTF8String:props.poster.c_str()];
    [self loadPosterWithURLString:posterStr];
  } else {
    self.hasExplicitPoster = NO;
  }

  // Auto-resolve title (explicit prop or URL slug fallback)
  NSString *explicitTitle = !props.title.empty() ? [NSString stringWithUTF8String:props.title.c_str()] : nil;
  MediaMetadataInfo *info = [self.metadataResolver resolveWithExplicitTitle:explicitTitle
                                                                 playerItem:self.player.currentItem
                                                                        url:url];
  [self.controlsLayer setTitle:info.title];

  // Asynchronously load fallback thumbnail / embedded artwork when no explicit poster is provided
  [self.thumbnailProvider loadThumbnailForURL:url
                                  artworkData:info.artworkData
                                      headers:self.headers
                                   completion:^(UIImage * _Nullable image) {
    RCTVideoPlayer *strongSelf = weakSelf;
    if (!strongSelf || !image || strongSelf.hasExplicitPoster || strongSelf.hasStartedPlayback) {
      return;
    }
    if ([strongSelf.currentVideoUrl isEqualToString:url.absoluteString] &&
        strongSelf.player.timeControlStatus != AVPlayerTimeControlStatusPlaying) {
      strongSelf.posterView.image = image;
      strongSelf.posterView.hidden = NO;
    }
  }];
  if (props.play) {
    _coordinator->requestPlay();
  }
}

- (UIViewController *)findTopViewController {
  UIWindow *keyWindow = nil;
  for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
    if ([scene isKindOfClass:[UIWindowScene class]] && scene.activationState == UISceneActivationStateForegroundActive) {
      UIWindowScene *windowScene = (UIWindowScene *)scene;
      for (UIWindow *w in windowScene.windows) {
        if (w.isKeyWindow) { keyWindow = w; break; }
      }
      if (keyWindow) break;
    }
  }
  if (!keyWindow) {
    keyWindow = self.window ?: [UIApplication sharedApplication].delegate.window;
  }
  UIViewController *top = keyWindow.rootViewController;
  while (top.presentedViewController) {
    top = top.presentedViewController;
  }
  return top;
}

- (void)setFullscreenMode:(BOOL)isFullscreen notifyJS:(BOOL)notifyJS {
  if (self.isFullscreenActive == isFullscreen || self.isFullscreenTransitioning) {
    return;
  }
  self.isFullscreenTransitioning = YES;
  [self.controlsLayer setFullscreen:isFullscreen];

  if (isFullscreen) {
    UIViewController *topVC = [self findTopViewController];
    if (!topVC) {
      self.isFullscreenTransitioning = NO;
      return;
    }

    self.isFullscreenActive = YES;
#if !TARGET_OS_TV
    [OrientationManager setSupportedInterfaceOrientations:UIInterfaceOrientationMaskLandscape];
    [[UIApplication sharedApplication] setStatusBarHidden:YES withAnimation:UIStatusBarAnimationFade];
#endif

    // 1. Create Fullscreen Container View pinned to topVC.view bounds
    FullscreenPlayerContainerView *container = [[FullscreenPlayerContainerView alloc] initWithFrame:topVC.view.bounds];
    container.backgroundColor = [UIColor blackColor];
    container.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    container.layer.zPosition = 9999;
    container.autoAdjustSafeArea = self.autoAdjustSafeArea;
    self.fullscreenContainerView = container;

    // 2. Reparent playerLayer and controlsLayer into fullscreen container
    [self.playerLayer removeFromSuperlayer];
    UIEdgeInsets fsInsets = self.autoAdjustSafeArea ? container.safeAreaInsets : UIEdgeInsetsZero;
    self.playerLayer.frame = UIEdgeInsetsInsetRect(container.bounds, fsInsets);
    container.playerLayer = self.playerLayer;
    [container.layer addSublayer:self.playerLayer];

    [self.controlsLayer removeFromSuperview];
    self.controlsLayer.frame = container.bounds;
    [container addSubview:self.controlsLayer];

    self.controlsLayer.translatesAutoresizingMaskIntoConstraints = NO;
    if (self.autoAdjustSafeArea) {
      [NSLayoutConstraint activateConstraints:@[
        [self.controlsLayer.leadingAnchor constraintEqualToAnchor:container.safeAreaLayoutGuide.leadingAnchor],
        [self.controlsLayer.trailingAnchor constraintEqualToAnchor:container.safeAreaLayoutGuide.trailingAnchor],
        [self.controlsLayer.topAnchor constraintEqualToAnchor:container.safeAreaLayoutGuide.topAnchor],
        [self.controlsLayer.bottomAnchor constraintEqualToAnchor:container.safeAreaLayoutGuide.bottomAnchor]
      ]];
    } else {
      [NSLayoutConstraint activateConstraints:@[
        [self.controlsLayer.leadingAnchor constraintEqualToAnchor:container.leadingAnchor],
        [self.controlsLayer.trailingAnchor constraintEqualToAnchor:container.trailingAnchor],
        [self.controlsLayer.topAnchor constraintEqualToAnchor:container.topAnchor],
        [self.controlsLayer.bottomAnchor constraintEqualToAnchor:container.bottomAnchor]
      ]];
    }

    [topVC.view addSubview:container];

#if !TARGET_OS_TV
    // 3. Request Landscape Orientation (Single OS window scene rotation)
    if (@available(iOS 16.0, *)) {
      [topVC setNeedsUpdateOfSupportedInterfaceOrientations];
      UIWindowScene *scene = (UIWindowScene *)topVC.view.window.windowScene ?: (UIWindowScene *)self.window.windowScene;
      if (scene) {
        UIWindowSceneGeometryPreferencesIOS *preferences = [[UIWindowSceneGeometryPreferencesIOS alloc] initWithInterfaceOrientations:UIInterfaceOrientationMaskLandscape];
        [scene requestGeometryUpdateWithPreferences:preferences errorHandler:nil];
      }
    } else {
      [[UIDevice currentDevice] setValue:@(UIInterfaceOrientationLandscapeRight) forKey:@"orientation"];
      [UIViewController attemptRotationToDeviceOrientation];
    }
#endif

    __weak RCTVideoPlayer *weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
      RCTVideoPlayer *strongSelf = weakSelf;
      if (strongSelf) {
        strongSelf.isFullscreenTransitioning = NO;
      }
    });
  } else {
    self.isFullscreenActive = NO;
#if !TARGET_OS_TV
    [OrientationManager setSupportedInterfaceOrientations:UIInterfaceOrientationMaskPortrait];
    [[UIApplication sharedApplication] setStatusBarHidden:NO withAnimation:UIStatusBarAnimationFade];

    UIViewController *topVC = [self findTopViewController];
    if (@available(iOS 16.0, *)) {
      if (topVC) {
        [topVC setNeedsUpdateOfSupportedInterfaceOrientations];
      }
      UIWindowScene *scene = (UIWindowScene *)topVC.view.window.windowScene ?: (UIWindowScene *)self.window.windowScene;
      if (scene) {
        UIWindowSceneGeometryPreferencesIOS *preferences = [[UIWindowSceneGeometryPreferencesIOS alloc] initWithInterfaceOrientations:UIInterfaceOrientationMaskPortrait];
        [scene requestGeometryUpdateWithPreferences:preferences errorHandler:nil];
      }
    } else {
      [[UIDevice currentDevice] setValue:@(UIInterfaceOrientationPortrait) forKey:@"orientation"];
      [UIViewController attemptRotationToDeviceOrientation];
    }
#endif

    __weak RCTVideoPlayer *weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
      RCTVideoPlayer *strongSelf = weakSelf;
      if (!strongSelf) return;

      if (strongSelf.fullscreenContainerView) {
        [strongSelf.playerLayer removeFromSuperlayer];
        UIEdgeInsets insets = strongSelf.autoAdjustSafeArea ? strongSelf.safeAreaInsets : UIEdgeInsetsZero;
        strongSelf.playerLayer.frame = UIEdgeInsetsInsetRect(strongSelf.bounds, insets);
        if (strongSelf.posterView) {
          [strongSelf.layer insertSublayer:strongSelf.playerLayer below:strongSelf.posterView.layer];
        } else {
          [strongSelf.layer addSublayer:strongSelf.playerLayer];
        }

        [strongSelf.controlsLayer removeFromSuperview];
        strongSelf.controlsLayer.frame = strongSelf.bounds;
        [strongSelf addSubview:strongSelf.controlsLayer];

        [strongSelf updateControlsConstraints];

        [strongSelf.fullscreenContainerView removeFromSuperview];
        strongSelf.fullscreenContainerView = nil;
      }

      [strongSelf setNeedsLayout];
      [strongSelf layoutIfNeeded];
      strongSelf.isFullscreenTransitioning = NO;
    });
  }

  if (notifyJS && _eventEmitter) {
    auto videoPlayerEventEmitter = std::static_pointer_cast<VideoPlayerEventEmitter const>(_eventEmitter);
    VideoPlayerEventEmitter::OnFullscreenChange event;
    event.isFullscreen = isFullscreen;
    videoPlayerEventEmitter->onFullscreenChange(event);
  }
}

- (void)emitResult:(NSString *)result {
  if (_eventEmitter) {
    auto videoPlayerEventEmitter = std::static_pointer_cast<VideoPlayerEventEmitter const>(_eventEmitter);
    VideoPlayerEventEmitter::OnScriptLoaded event;
    event.result = [result isEqualToString:@"success"] 
      ? VideoPlayerEventEmitter::OnScriptLoadedResult::Success 
      : VideoPlayerEventEmitter::OnScriptLoadedResult::Error;
    videoPlayerEventEmitter->onScriptLoaded(event);
  }
}

- (void)emitScriptLoading:(NSString *)result {
  if (_eventEmitter) {
    auto videoPlayerEventEmitter = std::static_pointer_cast<VideoPlayerEventEmitter const>(_eventEmitter);
    VideoPlayerEventEmitter::OnScriptLoading event;
    event.result = [result isEqualToString:@"success"]
      ? VideoPlayerEventEmitter::OnScriptLoadingResult::Success
      : VideoPlayerEventEmitter::OnScriptLoadingResult::Error;
    videoPlayerEventEmitter->onScriptLoading(event);
  }
}

- (void)emitScriptError:(NSString *)result {
  if (_eventEmitter) {
    auto videoPlayerEventEmitter = std::static_pointer_cast<VideoPlayerEventEmitter const>(_eventEmitter);
    VideoPlayerEventEmitter::OnScriptError event;
    event.result = [result isEqualToString:@"success"]
      ? VideoPlayerEventEmitter::OnScriptErrorResult::Success
      : VideoPlayerEventEmitter::OnScriptErrorResult::Error;
    videoPlayerEventEmitter->onScriptError(event);
  }
}

- (void)emitPlay:(NSString *)result {
  if (_eventEmitter) {
    auto videoPlayerEventEmitter = std::static_pointer_cast<VideoPlayerEventEmitter const>(_eventEmitter);
    VideoPlayerEventEmitter::OnPlay event;
    event.result = [result isEqualToString:@"success"]
      ? VideoPlayerEventEmitter::OnPlayResult::Success
      : VideoPlayerEventEmitter::OnPlayResult::Error;
    videoPlayerEventEmitter->onPlay(event);
  }
}

- (void)emitPause:(NSString *)result {
  if (_eventEmitter) {
    auto videoPlayerEventEmitter = std::static_pointer_cast<VideoPlayerEventEmitter const>(_eventEmitter);
    VideoPlayerEventEmitter::OnPause event;
    event.result = [result isEqualToString:@"success"]
      ? VideoPlayerEventEmitter::OnPauseResult::Success
      : VideoPlayerEventEmitter::OnPauseResult::Error;
    videoPlayerEventEmitter->onPause(event);
  }
}

- (void)emitError:(NSString *)result {
  if (_eventEmitter) {
    auto videoPlayerEventEmitter = std::static_pointer_cast<VideoPlayerEventEmitter const>(_eventEmitter);
    VideoPlayerEventEmitter::OnError event;
    event.result = [result isEqualToString:@"success"]
      ? VideoPlayerEventEmitter::OnErrorResult::Success
      : VideoPlayerEventEmitter::OnErrorResult::Error;
    videoPlayerEventEmitter->onError(event);
  }
}

- (void)emitUnsupportedVideo:(BOOL)unsupported reason:(NSString *)reason {
  if (_eventEmitter) {
    auto videoPlayerEventEmitter = std::static_pointer_cast<VideoPlayerEventEmitter const>(_eventEmitter);
    VideoPlayerEventEmitter::OnUnsupportedVideo event;
    event.hasVideo = true;
    event.isVideoSupported = !unsupported;
    event.reason = reason ? reason.UTF8String : "";
    videoPlayerEventEmitter->onUnsupportedVideo(event);
  }
}

- (void)emitVideoError:(int)code message:(NSString *)message {
  if (_eventEmitter) {
    auto videoPlayerEventEmitter = std::static_pointer_cast<VideoPlayerEventEmitter const>(_eventEmitter);
    VideoPlayerEventEmitter::OnVideoError event;
    event.code = code;
    event.message = message ? message.UTF8String : "";
    videoPlayerEventEmitter->onVideoError(event);
  }
  [self emitError:@"error"];
  if (!self.hasEmittedLoad) {
    [self emitScriptError:@"error"];
    [self emitResult:@"error"];
  }
}

- (void)handleCoordinatorStateChanged:(PlayerCore::PlaybackState)newState oldState:(PlayerCore::PlaybackState)oldState {
  BOOL isNowBuffering = (newState == PlayerCore::PlaybackState::Buffering);
  if (isNowBuffering != self.lastEmittedBuffering) {
    self.lastEmittedBuffering = isNowBuffering;
    [self emitBuffer:isNowBuffering];
  }

  if (newState == PlayerCore::PlaybackState::Playing) {
    self.hasStartedPlayback = YES;
    if (self.posterView && !self.posterView.hidden) {
      self.posterView.hidden = YES;
    }
    if (oldState != PlayerCore::PlaybackState::Playing) {
      [self emitPlay:@"success"];
    }
  } else if (newState == PlayerCore::PlaybackState::Paused &&
             (oldState == PlayerCore::PlaybackState::Playing || oldState == PlayerCore::PlaybackState::Buffering)) {
    [self emitPause:@"success"];
  }

  if (newState == PlayerCore::PlaybackState::Ended) {
    if (!self.adapter.loop && !self.hasEmittedEnd) {
      self.hasEmittedEnd = YES;
      [self emitEnd];
    }
  } else {
    self.hasEmittedEnd = NO;
  }
}

- (void)handleCoordinatorTimeUpdated:(double)currentTime duration:(double)duration {
  double safeCurrent = (!isnan(currentTime) && currentTime >= 0.0) ? currentTime : 0.0;
  double safeDuration = (!isnan(duration) && duration >= 0.0) ? duration : 0.0;
  if (safeCurrent <= 0.0 && safeDuration <= 0.0) {
    return;
  }
  double playable = 0.0;
  if (_coordinator) {
    double buffered = _coordinator->getSnapshot().bufferedTime;
    if (!isnan(buffered) && buffered >= 0.0) {
      playable = buffered;
    }
  }
  [self emitProgressWithCurrentTime:safeCurrent duration:safeDuration playableDuration:playable];
}

- (void)emitProgressWithCurrentTime:(double)currentTime
                           duration:(double)duration
                   playableDuration:(double)playableDuration {
  if (_eventEmitter) {
    auto videoPlayerEventEmitter = std::static_pointer_cast<VideoPlayerEventEmitter const>(_eventEmitter);
    VideoPlayerEventEmitter::OnProgress event;
    event.currentTime = currentTime;
    event.duration = duration;
    event.playableDuration = playableDuration;
    videoPlayerEventEmitter->onProgress(event);
  }
}

- (void)emitLoadWithDuration:(double)duration width:(double)width height:(double)height {
  if (_eventEmitter) {
    auto videoPlayerEventEmitter = std::static_pointer_cast<VideoPlayerEventEmitter const>(_eventEmitter);
    VideoPlayerEventEmitter::OnLoad event;
    event.duration = duration;
    event.naturalSize.width = width;
    event.naturalSize.height = height;
    videoPlayerEventEmitter->onLoad(event);
  }
}

- (void)emitBuffer:(BOOL)isBuffering {
  if (_eventEmitter) {
    auto videoPlayerEventEmitter = std::static_pointer_cast<VideoPlayerEventEmitter const>(_eventEmitter);
    VideoPlayerEventEmitter::OnBuffer event;
    event.isBuffering = (bool)isBuffering;
    videoPlayerEventEmitter->onBuffer(event);
  }
}

- (void)emitEnd {
  if (_eventEmitter) {
    auto videoPlayerEventEmitter = std::static_pointer_cast<VideoPlayerEventEmitter const>(_eventEmitter);
    VideoPlayerEventEmitter::OnEnd event;
    videoPlayerEventEmitter->onEnd(event);
  }
}

- (void)emitPlaybackRateChange:(float)rate {
  if (_eventEmitter) {
    auto videoPlayerEventEmitter = std::static_pointer_cast<VideoPlayerEventEmitter const>(_eventEmitter);
    VideoPlayerEventEmitter::OnPlaybackRateChange event;
    event.rate = (double)rate;
    videoPlayerEventEmitter->onPlaybackRateChange(event);
  }
}

- (void)emitCustomAction:(NSString *)action controlId:(NSString *)controlId {
  if (_eventEmitter) {
    auto videoPlayerEventEmitter = std::static_pointer_cast<VideoPlayerEventEmitter const>(_eventEmitter);
    VideoPlayerEventEmitter::OnCustomAction event;
    event.action = action ? action.UTF8String : "";
    event.controlId = controlId ? controlId.UTF8String : "";
    videoPlayerEventEmitter->onCustomAction(event);
  }
}

- (void)safeAreaInsetsDidChange {
  [super safeAreaInsetsDidChange];
  [self setNeedsLayout];
}

- (void)updateLayoutMetrics:(const facebook::react::LayoutMetrics &)layoutMetrics
           oldLayoutMetrics:(const facebook::react::LayoutMetrics &)oldLayoutMetrics {
  [super updateLayoutMetrics:layoutMetrics oldLayoutMetrics:oldLayoutMetrics];

  if (!self.isFullscreenActive) {
    UIEdgeInsets insets = self.autoAdjustSafeArea ? self.safeAreaInsets : UIEdgeInsetsZero;
    CGRect safeBounds = UIEdgeInsetsInsetRect(self.bounds, insets);
    if (self.posterView) {
      self.posterView.frame = safeBounds;
    }
    if (self.playerLayer) {
      [CATransaction begin];
      [CATransaction setDisableActions:YES];
      self.playerLayer.frame = safeBounds;
      [CATransaction commit];
    }
  }
}

- (void)layoutSubviews {
  [super layoutSubviews];
  if (!self.isFullscreenActive) {
    UIEdgeInsets insets = self.autoAdjustSafeArea ? self.safeAreaInsets : UIEdgeInsetsZero;
    CGRect safeBounds = UIEdgeInsetsInsetRect(self.bounds, insets);
    if (self.posterView) {
      self.posterView.frame = safeBounds;
    }
    if (self.playerLayer) {
      [CATransaction begin];
      [CATransaction setDisableActions:YES];
      self.playerLayer.frame = safeBounds;
      [CATransaction commit];
    }
  }
}

- (void)cleanup {
  if (self.isFullscreenActive) {
#if !TARGET_OS_TV
    [OrientationManager setSupportedInterfaceOrientations:UIInterfaceOrientationMaskPortrait];
    [[UIApplication sharedApplication] setStatusBarHidden:NO withAnimation:UIStatusBarAnimationNone];
    UIViewController *topVC = [self findTopViewController];
    if (@available(iOS 16.0, *)) {
      if (topVC) {
        [topVC setNeedsUpdateOfSupportedInterfaceOrientations];
        UIWindowScene *scene = (UIWindowScene *)topVC.view.window.windowScene ?: (UIWindowScene *)self.window.windowScene;
        if (scene) {
          UIWindowSceneGeometryPreferencesIOS *preferences = [[UIWindowSceneGeometryPreferencesIOS alloc] initWithInterfaceOrientations:UIInterfaceOrientationMaskPortrait];
          [scene requestGeometryUpdateWithPreferences:preferences errorHandler:nil];
        }
      }
    } else {
      [[UIDevice currentDevice] setValue:@(UIInterfaceOrientationPortrait) forKey:@"orientation"];
    }
#endif

    if (self.fullscreenContainerView) {
      [self.playerLayer removeFromSuperlayer];
      [self.controlsLayer removeFromSuperview];
      [self.fullscreenContainerView removeFromSuperview];
      self.fullscreenContainerView = nil;
    }
    self.isFullscreenActive = NO;
    self.isFullscreenTransitioning = NO;
  }

  // Remove audio session and lifecycle observers
  [[NSNotificationCenter defaultCenter] removeObserver:self
                                                  name:AVAudioSessionInterruptionNotification
                                                object:nil];
  [[NSNotificationCenter defaultCenter] removeObserver:self
                                                  name:AVAudioSessionRouteChangeNotification
                                                object:nil];
#if !TARGET_OS_TV
  [[NSNotificationCenter defaultCenter] removeObserver:self
                                                  name:UIApplicationDidEnterBackgroundNotification
                                                object:nil];

  // Clean up PiP controller
  if (_pipController) {
    _pipController.delegate = nil;
    _pipController = nil;
  }
  self.isPiPActiveOrStarting = NO;
#endif

  // Clean up time observer and MediaSession
  if (self.timeObserverToken && self.player) {
    [self.player removeTimeObserver:self.timeObserverToken];
    self.timeObserverToken = nil;
  }

  if (self.mediaSessionManager) {
    [self.mediaSessionManager cleanup];
    self.mediaSessionManager = nil;
  }

  if (self.adapter) {
    [self.adapter cleanup];
    self.adapter = nil;
  }

  if (self.controlsLayer) {
    [self.controlsLayer setCoordinator:nil];
    [self.controlsLayer removeFromSuperview];
    self.controlsLayer = nil;
  }

  if (_coordinator && _coordinatorObserver) {
    _coordinator->removeObserver(_coordinatorObserver);
  }
  _coordinatorObserver = nullptr;

  if (self.playerLayer) {
    self.playerLayer.player = nil;
    [self.playerLayer removeFromSuperlayer];
    self.playerLayer = nil;
  }

  if (self.player) {
    [self.player pause];
    self.player = nil;
  }
  [self.thumbnailProvider clearCache];
  [self.subtitleManager attachPlayerItem:nil];
  _coordinator = nullptr;
}

#pragma mark - Audio Session Notifications

- (void)handleAudioInterruption:(NSNotification *)notification {
  NSDictionary *userInfo = notification.userInfo;
  AVAudioSessionInterruptionType interruptionType = (AVAudioSessionInterruptionType)[userInfo[AVAudioSessionInterruptionTypeKey] unsignedIntegerValue];
  if (interruptionType == AVAudioSessionInterruptionTypeBegan) {
    if (_coordinator) {
      _coordinator->requestPause();
    }
  } else if (interruptionType == AVAudioSessionInterruptionTypeEnded) {
    AVAudioSessionInterruptionOptions options = (AVAudioSessionInterruptionOptions)[userInfo[AVAudioSessionInterruptionOptionKey] unsignedIntegerValue];
    if (options & AVAudioSessionInterruptionOptionShouldResume) {
      if (_coordinator) {
        _coordinator->requestPlay();
      }
    }
  }
}

- (void)handleAudioRouteChange:(NSNotification *)notification {
  NSDictionary *userInfo = notification.userInfo;
  AVAudioSessionRouteChangeReason reason = (AVAudioSessionRouteChangeReason)[userInfo[AVAudioSessionRouteChangeReasonKey] unsignedIntegerValue];
  if (reason == AVAudioSessionRouteChangeReasonOldDeviceUnavailable) {
    if (_coordinator) {
      _coordinator->requestPause();
    }
  }
}

#pragma mark - MediaSessionManagerDelegate

- (void)mediaSessionDidRequestPlay {
  if (_coordinator) {
    _coordinator->requestPlay();
  }
}

- (void)mediaSessionDidRequestPause {
  if (_coordinator) {
    _coordinator->requestPause();
  }
}

- (void)mediaSessionDidRequestTogglePlayPause {
  if (_coordinator) {
    _coordinator->requestTogglePlayPause();
  }
}

- (void)mediaSessionDidRequestSeekTo:(NSTimeInterval)time {
  if (_coordinator) {
    _coordinator->requestSeek(time);
  }
}

- (void)mediaSessionDidRequestSkipForward:(NSTimeInterval)interval {
  if (_coordinator) {
    PlayerCore::PlayerSnapshot snapshot = _coordinator->getSnapshot();
    _coordinator->requestSeek(snapshot.currentTime + interval);
  }
}

- (void)mediaSessionDidRequestSkipBackward:(NSTimeInterval)interval {
  if (_coordinator) {
    PlayerCore::PlayerSnapshot snapshot = _coordinator->getSnapshot();
    _coordinator->requestSeek(std::max(0.0, snapshot.currentTime - interval));
  }
}

#pragma mark - App Lifecycle & AVPictureInPictureControllerDelegate

#if !TARGET_OS_TV
- (void)handleAppDidEnterBackground:(__unused NSNotification *)notification {
  if (self.isPiPActiveOrStarting || (_pipController && _pipController.isPictureInPictureActive)) {
    return;
  }
  if (_coordinator && _coordinator->getSnapshot().state == PlayerCore::PlaybackState::Playing) {
    _coordinator->requestPause();
  }
}

- (void)pictureInPictureControllerWillStartPictureInPicture:(AVPictureInPictureController *)pictureInPictureController {
  self.isPiPActiveOrStarting = YES;
  if (self.controlsLayer) {
    [self.controlsLayer hideControlsAnimated:NO];
    [self.controlsLayer setControlsAllowed:NO];
  }
}

- (void)pictureInPictureControllerDidStopPictureInPicture:(AVPictureInPictureController *)pictureInPictureController {
  self.isPiPActiveOrStarting = NO;
  if (self.controlsLayer) {
    const auto &currentProps = *std::static_pointer_cast<VideoPlayerProps const>(_props);
    [self.controlsLayer setControlsAllowed:currentProps.controls];
    if (currentProps.controls) {
      [self.controlsLayer showControlsAnimated:YES];
    }
  }
}

- (void)pictureInPictureController:(AVPictureInPictureController *)pictureInPictureController
failedToStartPictureInPictureWithError:(__unused NSError *)error {
  self.isPiPActiveOrStarting = NO;
  if (self.controlsLayer) {
    const auto &currentProps = *std::static_pointer_cast<VideoPlayerProps const>(_props);
    [self.controlsLayer setControlsAllowed:currentProps.controls];
  }
}

- (void)pictureInPictureController:(AVPictureInPictureController *)pictureInPictureController
restoreUserInterfaceForPictureInPictureStopWithCompletionHandler:(void (^)(BOOL restored))completionHandler {
  completionHandler(YES);
}
#endif

#pragma mark - SubtitleManagerDelegate

- (void)subtitleManager:(SubtitleManager *)manager
     didUpdateSubtitles:(NSArray<SubtitleTrack *> *)subtitles
         activeSubtitle:(nullable SubtitleTrack *)activeSubtitle {
  dispatch_async(dispatch_get_main_queue(), ^{
    [self.controlsLayer setCaptionsVisible:(subtitles.count > 0)];
    [self.controlsLayer setCaptionsActive:(activeSubtitle != nil)];
  });
}

- (void)prepareForRecycle {
  [super prepareForRecycle];
  [self cleanup];
  _currentVideoUrl = nil;
  _currentPosterUrl = nil;
  self.headers = nil;
  self.drmConfig = nil;
  self.pendingSeekTo = nil;
  self.pendingInitialFullscreen = NO;
  self.hasExplicitPoster = NO;
  self.hasStartedPlayback = NO;
  self.hasEmittedLoad = NO;
  self.hasEmittedEnd = NO;
  self.lastEmittedBuffering = NO;
  self.posterView.image = nil;
  self.posterView.hidden = YES;
  static const auto defaultProps = std::make_shared<const VideoPlayerProps>();
  _props = defaultProps;
}

- (void)dealloc {
  [self cleanup];
}

@end

Class<RCTComponentViewProtocol> VideoPlayerCls(void) {
  return RCTVideoPlayer.class;
}
