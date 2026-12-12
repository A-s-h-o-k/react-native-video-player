//
//  ControlLayer.mm
//  Player
//
//  Created by Ashok Ammineni on 25/12/25.
//

#import "ControlLayer.h"
#import "ControlLayerState.h"
#import "PlaybackControlsBinder.h"
#import "ChromeControlsBinder.h"
#import "TimelineBinder.h"
#import "SettingsMenuCoordinator.h"
#import "../../Base/NativeThemeSystem.h"
#import "../../Generated/GeneratedPlayerLayout.h"
#import <memory>

class ControlLayerObserverImpl;

@interface ControlLayer () {
    PlayerCore::PlayerStateCoordinator *_coordinator;
    std::shared_ptr<ControlLayerObserverImpl> _observer;
}

@property (nonatomic, strong) ControlLayerState *state;
@property (nonatomic, strong) PlaybackControlsBinder *playbackBinder;
@property (nonatomic, strong) ChromeControlsBinder *chromeBinder;
@property (nonatomic, strong) TimelineBinder *timelineBinder;
@property (nonatomic, strong) SettingsMenuCoordinator *menuCoordinator;

@property (nonatomic, strong, nullable) NSTimer *autoHideTimer;
@property (nonatomic, strong, nullable, readwrite) NativeLayoutResult *defaultLayoutResult;
@property (nonatomic, strong, nullable, readwrite) NativeLayoutResult *customLayoutResult;
@property (nonatomic, strong, nullable, readwrite) NativeLayoutResult *activeLayoutResult;
@property (nonatomic, strong, nullable) NSArray<NSLayoutConstraint *> *activeLayoutConstraints;

- (void)applyObserverPlaybackState:(BOOL)isPlaying isEnded:(BOOL)isEnded isBuffering:(BOOL)isBuffering;
- (void)applyObserverTime:(double)currentTime duration:(double)duration;
- (void)applyObserverBuffer:(double)percentage;
- (void)applyObserverMuted:(BOOL)isMuted;
@end

#pragma mark - C++ Observer Implementation

class ControlLayerObserverImpl : public PlayerCore::IPlayerStateObserver {
public:
    explicit ControlLayerObserverImpl(__weak ControlLayer *layer) : layer_(layer) {}
    virtual ~ControlLayerObserverImpl() = default;

    void onStateChanged(PlayerCore::PlaybackState newState, PlayerCore::PlaybackState /*oldState*/) override {
        dispatch_async(dispatch_get_main_queue(), ^{
            ControlLayer *l = layer_;
            if (!l) return;
            [l applyObserverPlaybackState:(newState == PlayerCore::PlaybackState::Playing)
                                  isEnded:(newState == PlayerCore::PlaybackState::Ended)
                              isBuffering:(newState == PlayerCore::PlaybackState::Buffering)];
        });
    }

    void onTimeUpdated(double currentTime, double duration) override {
        dispatch_async(dispatch_get_main_queue(), ^{
            ControlLayer *l = layer_;
            if (l) [l applyObserverTime:currentTime duration:duration];
        });
    }

    void onBufferUpdated(double /*bufferedTime*/, double percentage) override {
        dispatch_async(dispatch_get_main_queue(), ^{
            ControlLayer *l = layer_;
            if (l) [l applyObserverBuffer:percentage];
        });
    }

    void onMuteChanged(bool isMuted, float /*volume*/) override {
        dispatch_async(dispatch_get_main_queue(), ^{
            ControlLayer *l = layer_;
            if (l) [l applyObserverMuted:(BOOL)isMuted];
        });
    }

    void onPlaybackRateChanged(float /*rate*/) override {}
    void onError(int /*errorCode*/, const std::string& /*message*/) override {}

private:
    __weak ControlLayer *layer_;
};

@implementation ControlLayer

- (instancetype)initWithFrame:(CGRect)frame {
  self = [super initWithFrame:frame];
  if (self) {
    _state = [[ControlLayerState alloc] init];
    _playbackBinder = [[PlaybackControlsBinder alloc] init];
    _chromeBinder = [[ChromeControlsBinder alloc] init];
    _timelineBinder = [[TimelineBinder alloc] init];
    _menuCoordinator = [[SettingsMenuCoordinator alloc] init];

    self.backgroundColor = UIColor.clearColor;
    self.translatesAutoresizingMaskIntoConstraints = NO;
    [self setupUI:frame];
    [_state applyAotGeneratedThemeDefaults];
    [self activateTemplateForCustomMode:NO];
  }
  return self;
}

- (void)setupUI:(CGRect)frame {
  (void)frame;

  // 1. Master Controls Container View
  self.controlsContainerView = [[UIView alloc] init];
  self.controlsContainerView.translatesAutoresizingMaskIntoConstraints = NO;
  self.controlsContainerView.backgroundColor = UIColor.clearColor;
  self.controlsContainerView.alpha = 1.0;
  [self addSubview:self.controlsContainerView];
  self.stackView = self.controlsContainerView;

  [NSLayoutConstraint activateConstraints:@[
    [self.controlsContainerView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
    [self.controlsContainerView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
    [self.controlsContainerView.topAnchor constraintEqualToAnchor:self.topAnchor],
    [self.controlsContainerView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor]
  ]];

  self.topGradientLayer = [CAGradientLayer layer];
  self.topGradientLayer.colors = @[
    (id)[UIColor colorWithWhite:0.0 alpha:0.65].CGColor,
    (id)[UIColor clearColor].CGColor
  ];
  [self.controlsContainerView.layer insertSublayer:self.topGradientLayer atIndex:0];

  self.bottomGradientLayer = [CAGradientLayer layer];
  self.bottomGradientLayer.colors = @[
    (id)[UIColor clearColor].CGColor,
    (id)[UIColor colorWithWhite:0.0 alpha:0.75].CGColor
  ];
  [self.controlsContainerView.layer insertSublayer:self.bottomGradientLayer atIndex:1];

  // 2. Background Tap Gesture
  UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleBackgroundTap:)];
  tap.cancelsTouchesInView = NO;
  tap.delegate = self;
  [self addGestureRecognizer:tap];
  self.userInteractionEnabled = YES;

  // 3. Buffering Spinner
  self.bufferingSpinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleLarge];
  self.bufferingSpinner.color = UIColor.whiteColor;
  self.bufferingSpinner.hidesWhenStopped = YES;
  self.bufferingSpinner.translatesAutoresizingMaskIntoConstraints = NO;
  [self addSubview:self.bufferingSpinner];
  [NSLayoutConstraint activateConstraints:@[
    [self.bufferingSpinner.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
    [self.bufferingSpinner.centerYAnchor constraintEqualToAnchor:self.centerYAnchor]
  ]];

  self.settingsMenu = [[MenuOverlayView alloc] initWithFrame:CGRectZero];
  self.settingsMenu.delegate = self;

  // 4. Unsupported Video Format Card
  [self setupUnsupportedVideoCard];
}

- (void)setupUnsupportedVideoCard {
  self.unsupportedVideoCard = [[UIView alloc] init];
  self.unsupportedVideoCard.backgroundColor = [UIColor colorWithRed:0.08 green:0.08 blue:0.08 alpha:0.88];
  self.unsupportedVideoCard.layer.cornerRadius = 10.0;
  self.unsupportedVideoCard.layer.borderWidth = 1.0;
  self.unsupportedVideoCard.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.18].CGColor;
  self.unsupportedVideoCard.clipsToBounds = YES;
  self.unsupportedVideoCard.translatesAutoresizingMaskIntoConstraints = NO;
  self.unsupportedVideoCard.userInteractionEnabled = NO;
  self.unsupportedVideoCard.hidden = YES;

  UIStackView *cardStack = [[UIStackView alloc] init];
  cardStack.axis = UILayoutConstraintAxisVertical;
  cardStack.alignment = UIStackViewAlignmentCenter;
  cardStack.spacing = 6.0;
  cardStack.translatesAutoresizingMaskIntoConstraints = NO;
  [self.unsupportedVideoCard addSubview:cardStack];

  UIImageView *unsupportedIcon = [[UIImageView alloc] init];
  unsupportedIcon.translatesAutoresizingMaskIntoConstraints = NO;
  unsupportedIcon.tintColor = [UIColor colorWithRed:0.95 green:0.65 blue:0.2 alpha:1.0];
  unsupportedIcon.contentMode = UIViewContentModeScaleAspectFit;
  if (@available(iOS 13.0, tvOS 13.0, *)) {
    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:24.0 weight:UIImageSymbolWeightMedium];
    unsupportedIcon.image = [UIImage systemImageNamed:@"video.slash.fill" withConfiguration:config]
      ?: [UIImage systemImageNamed:@"video.slash" withConfiguration:config]
      ?: [UIImage systemImageNamed:@"exclamationmark.triangle.fill" withConfiguration:config];
  }
  [cardStack addArrangedSubview:unsupportedIcon];

  UILabel *titleLabel = [[UILabel alloc] init];
  titleLabel.text = @"Video format not supported by OS";
  titleLabel.textColor = UIColor.whiteColor;
  titleLabel.font = [UIFont systemFontOfSize:14.0 weight:UIFontWeightSemibold];
  titleLabel.textAlignment = NSTextAlignmentCenter;
  titleLabel.numberOfLines = 0;
  [cardStack addArrangedSubview:titleLabel];

  UILabel *subLabel = [[UILabel alloc] init];
  subLabel.text = @"Playing audio only";
  subLabel.textColor = [UIColor colorWithWhite:0.75 alpha:1.0];
  subLabel.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightRegular];
  subLabel.textAlignment = NSTextAlignmentCenter;
  [cardStack addArrangedSubview:subLabel];

  [self addSubview:self.unsupportedVideoCard];

  [NSLayoutConstraint activateConstraints:@[
    [cardStack.topAnchor constraintEqualToAnchor:self.unsupportedVideoCard.topAnchor constant:12.0],
    [cardStack.bottomAnchor constraintEqualToAnchor:self.unsupportedVideoCard.bottomAnchor constant:-12.0],
    [cardStack.leadingAnchor constraintEqualToAnchor:self.unsupportedVideoCard.leadingAnchor constant:16.0],
    [cardStack.trailingAnchor constraintEqualToAnchor:self.unsupportedVideoCard.trailingAnchor constant:-16.0],
    [self.unsupportedVideoCard.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
    [self.unsupportedVideoCard.centerYAnchor constraintEqualToAnchor:self.centerYAnchor constant:-30.0],
    [self.unsupportedVideoCard.widthAnchor constraintLessThanOrEqualToAnchor:self.widthAnchor multiplier:0.85]
  ]];
}

#pragma mark - Unified Template Management

- (void)activateTemplateForCustomMode:(BOOL)useCustom {
  NativeLayoutResult *targetResult = nil;
  if (useCustom) {
    if (!self.customLayoutResult) {
      self.customLayoutResult = [GeneratedPlayerLayout buildCustomLayout];
      self.customLayoutResult.rootView.translatesAutoresizingMaskIntoConstraints = NO;
      [self.controlsContainerView addSubview:self.customLayoutResult.rootView];
      [self bindLayoutResult:self.customLayoutResult];
    } else {
      [GeneratedPlayerLayout applyCustomThemeTokens];
    }
    targetResult = self.customLayoutResult;
  } else {
    if (!self.defaultLayoutResult) {
      self.defaultLayoutResult = [GeneratedPlayerLayout buildDefaultLayout];
      self.defaultLayoutResult.rootView.translatesAutoresizingMaskIntoConstraints = NO;
      [self.controlsContainerView addSubview:self.defaultLayoutResult.rootView];
      [self bindLayoutResult:self.defaultLayoutResult];
    } else {
      [GeneratedPlayerLayout applyDefaultThemeTokens];
    }
    targetResult = self.defaultLayoutResult;
  }

  if (self.defaultLayoutResult && self.defaultLayoutResult != targetResult) {
    self.defaultLayoutResult.rootView.hidden = YES;
  }
  if (self.customLayoutResult && self.customLayoutResult != targetResult) {
    self.customLayoutResult.rootView.hidden = YES;
  }

  self.activeLayoutResult = targetResult;
  self.activeLayoutResult.rootView.hidden = NO;
  self.state.baseTheme = [targetResult.theme copyTheme];

  [self updateActiveLayoutConstraints];
  [self syncAllStateToActiveLayout];
  [self setNeedsLayout];
}

- (void)updateActiveLayoutConstraints {
  if (self.activeLayoutConstraints.count > 0) {
    [NSLayoutConstraint deactivateConstraints:self.activeLayoutConstraints];
    self.activeLayoutConstraints = nil;
  }

  UIView *root = self.activeLayoutResult.rootView;
  if (!root || root.superview != self.controlsContainerView) return;

  if (self.state.autoAdjustSafeArea) {
    self.activeLayoutConstraints = @[
      [root.leadingAnchor constraintEqualToAnchor:self.controlsContainerView.safeAreaLayoutGuide.leadingAnchor],
      [root.trailingAnchor constraintEqualToAnchor:self.controlsContainerView.safeAreaLayoutGuide.trailingAnchor],
      [root.topAnchor constraintEqualToAnchor:self.controlsContainerView.safeAreaLayoutGuide.topAnchor],
      [root.bottomAnchor constraintEqualToAnchor:self.controlsContainerView.safeAreaLayoutGuide.bottomAnchor]
    ];
  } else {
    self.activeLayoutConstraints = @[
      [root.leadingAnchor constraintEqualToAnchor:self.controlsContainerView.leadingAnchor],
      [root.trailingAnchor constraintEqualToAnchor:self.controlsContainerView.trailingAnchor],
      [root.topAnchor constraintEqualToAnchor:self.controlsContainerView.topAnchor],
      [root.bottomAnchor constraintEqualToAnchor:self.controlsContainerView.bottomAnchor]
    ];
  }
  [NSLayoutConstraint activateConstraints:self.activeLayoutConstraints];
}

- (void)bindLayoutResult:(NativeLayoutResult *)result {
  __weak ControlLayer *weakSelf = self;

  NativeInteractionHandler interactionHandler = ^(__kindof NativeBaseControl *control) {
    ControlLayer *strongSelf = weakSelf;
    if (!strongSelf) return;
    if (control.immunityMode == NativeImmunityModeNone) {
      [strongSelf resetAutoHideTimer];
    }
  };

  for (NativeButton *btn in result.buttons) {
    btn.onInteractionOccurred = interactionHandler;
    btn.onTap = ^(__kindof NativeBaseControl *control) {
      ControlLayer *strongSelf = weakSelf;
      if (!strongSelf) return;
      NativeButton *button = (NativeButton *)control;
      [strongSelf handleAction:button.actionIdentifier controlId:button.controlIdentifier];
    };
  }

  for (NativeScrubber *scrubber in result.scrubbers) {
    scrubber.onInteractionOccurred = interactionHandler;
    scrubber.onScrubStart = ^(__unused NativeScrubber *s) {
      ControlLayer *strongSelf = weakSelf;
      if (!strongSelf) return;
      [strongSelf invalidateAutoHideTimer];
      if (strongSelf->_coordinator) {
        strongSelf->_coordinator->startScrubbing();
      }
    };
    scrubber.onScrubUpdate = ^(__unused NativeScrubber *s, NSTimeInterval time) {
      ControlLayer *strongSelf = weakSelf;
      if (!strongSelf) return;
      if (strongSelf->_coordinator) {
        strongSelf->_coordinator->scrubTo(time);
      } else {
        [strongSelf.timelineBinder updateTime:time duration:strongSelf.state.lastDuration state:strongSelf.state layout:strongSelf.activeLayoutResult];
      }
    };
    scrubber.onScrubEnd = ^(__unused NativeScrubber *s, NSTimeInterval time) {
      ControlLayer *strongSelf = weakSelf;
      if (!strongSelf) return;
      if (strongSelf->_coordinator) {
        strongSelf->_coordinator->endScrubbing(time);
      } else if (strongSelf.player) {
        [strongSelf.player seekToTime:CMTimeMakeWithSeconds(time, NSEC_PER_SEC) toleranceBefore:kCMTimeZero toleranceAfter:kCMTimeZero];
      }
      if (strongSelf.state.playing) {
        [strongSelf resetAutoHideTimer];
      }
    };
  }

  for (NativeTimeLabel *timeLabel in result.timeLabels) {
    timeLabel.onInteractionOccurred = interactionHandler;
  }
}

- (void)syncAllStateToActiveLayout {
  NativeLayoutResult *layout = self.activeLayoutResult;
  [self.timelineBinder syncThemeTokensWithState:self.state layout:layout settingsMenu:self.settingsMenu];
  [self.chromeBinder syncTitleWithState:self.state layout:layout];
  [self.chromeBinder syncCustomIconsWithState:self.state layout:layout];
  [self.timelineBinder syncSliderThumbWithState:self.state layout:layout];
  [self.playbackBinder syncSkipControlsWithState:self.state layout:layout];
  [self.playbackBinder syncMuteControlsWithState:self.state layout:layout];
  [self.timelineBinder syncFullscreenControlsWithState:self.state layout:layout];
  [self.playbackBinder syncPlayStateWithState:self.state layout:layout];
  [self.playbackBinder syncVisibilityWithState:self.state layout:layout];
  [self.chromeBinder syncVisibilityWithState:self.state layout:layout];
  [self.timelineBinder syncVisibilityWithState:self.state layout:layout];
  [self.timelineBinder updateTime:self.state.lastCurrentTime duration:self.state.lastDuration state:self.state layout:layout];
  [self.timelineBinder updateBufferPercentage:self.state.lastBufferPercentage state:self.state layout:layout];
}

#pragma mark - Observer Updates

- (void)applyObserverPlaybackState:(BOOL)isPlaying isEnded:(BOOL)isEnded isBuffering:(BOOL)isBuffering {
  self.state.playing = isPlaying;
  self.state.isEnded = isEnded;
  [self.playbackBinder syncPlayStateWithState:self.state layout:self.activeLayoutResult];

  if (isBuffering) {
    [self.bufferingSpinner startAnimating];
  } else {
    [self.bufferingSpinner stopAnimating];
  }

  if (isPlaying) {
    [self resetAutoHideTimer];
  } else {
    [self showControlsAnimated:YES];
  }
}

- (void)applyObserverTime:(double)currentTime duration:(double)duration {
  [self.timelineBinder updateTime:currentTime duration:duration state:self.state layout:self.activeLayoutResult];
}

- (void)applyObserverBuffer:(double)percentage {
  [self.timelineBinder updateBufferPercentage:percentage state:self.state layout:self.activeLayoutResult];
}

- (void)applyObserverMuted:(BOOL)isMuted {
  self.state.isMuted = isMuted;
  [self.playbackBinder syncMuteControlsWithState:self.state layout:self.activeLayoutResult];
}

#pragma mark - Action Routing

- (void)handleAction:(nullable NSString *)action controlId:(nullable NSString *)controlId {
  [self resetAutoHideTimer];
  if (!action || action.length == 0) return;

  if ([self.playbackBinder handleAction:action withState:self.state layout:self.activeLayoutResult coordinator:_coordinator fallbackPlayer:self.player]) {
    if ([action isEqualToString:@"player:toggleMute"]) {
      [self.playbackBinder syncMuteControlsWithState:self.state layout:self.activeLayoutResult];
    } else if ([action isEqualToString:@"player:togglePlay"] && !_coordinator) {
      if (self.state.playing) {
        [self scheduleAutoHideControls];
      } else {
        [self invalidateAutoHideTimer];
      }
    }
    return;
  }

  if ([action isEqualToString:@"player:fullscreen"]) {
    BOOL target = !self.state.isFullscreen;
    if (self.onFullscreenToggleRequested) {
      self.onFullscreenToggleRequested(target);
    }
  } else if ([action isEqualToString:@"player:back"]) {
    if (self.state.isFullscreen && self.onFullscreenToggleRequested) {
      self.onFullscreenToggleRequested(NO);
    }
  } else if ([action isEqualToString:@"player:captions"]) {
    if (self.onCaptionsToggleRequested) {
      self.onCaptionsToggleRequested();
    }
  } else if ([action isEqualToString:@"player:settings"]) {
    [self invalidateAutoHideTimer];
    __weak ControlLayer *weakSelf = self;
    [self.menuCoordinator presentSettingsMenuInView:self
                                       settingsMenu:self.settingsMenu
                                              state:self.state
                               onPlaybackRateChange:^(float rate) {
      ControlLayer *strongSelf = weakSelf;
      if (!strongSelf) return;
      if (strongSelf->_coordinator) {
        strongSelf->_coordinator->requestPlaybackRate(rate);
      }
      if (strongSelf.onPlaybackRateSelected) {
        strongSelf.onPlaybackRateSelected(rate);
      }
    }
                                 onResizeModeChange:^(NSString *mode) {
      ControlLayer *strongSelf = weakSelf;
      if (strongSelf && strongSelf.onResizeModeSelected) {
        strongSelf.onResizeModeSelected(mode);
      }
    }];
  } else if (self.onCustomActionRequested) {
    self.onCustomActionRequested(action, controlId ?: @"");
  }
}

#pragma mark - Public Props & Configuration

- (BOOL)playing { return self.state.playing; }
- (void)setPlaying:(BOOL)playing { self.state.playing = playing; }
- (BOOL)isEnded { return self.state.isEnded; }
- (void)setIsEnded:(BOOL)isEnded { self.state.isEnded = isEnded; }
- (BOOL)isMuted { return self.state.isMuted; }
- (void)setIsMuted:(BOOL)isMuted { self.state.isMuted = isMuted; }
- (BOOL)isFullscreen { return self.state.isFullscreen; }
- (BOOL)autoAdjustSafeArea { return self.state.autoAdjustSafeArea; }
- (BOOL)enableCustomLayout { return self.state.enableCustomLayout; }
- (float)currentPlaybackRate { return self.state.currentPlaybackRate; }
- (void)setCurrentPlaybackRate:(float)rate { self.state.currentPlaybackRate = rate; }
- (NSString *)currentResizeMode { return self.state.currentResizeMode; }
- (void)setCurrentResizeMode:(NSString *)mode { self.state.currentResizeMode = [mode copy]; }

- (void)setEnableCustomLayout:(BOOL)enabled {
  if (self.state.enableCustomLayout == enabled && self.activeLayoutResult != nil) return;
  self.state.enableCustomLayout = enabled;
  [self activateTemplateForCustomMode:enabled];
}

- (void)setAutoAdjustSafeArea:(BOOL)autoAdjust {
  if (self.state.autoAdjustSafeArea == autoAdjust) return;
  self.state.autoAdjustSafeArea = autoAdjust;
  [self updateActiveLayoutConstraints];
  [self setNeedsLayout];
}

- (void)setCoordinator:(PlayerCore::PlayerStateCoordinator *)coordinator {
  if (_coordinator == coordinator && _observer) return;
  if (_coordinator && _observer) {
    _coordinator->removeObserver(_observer);
  }
  _observer = nullptr;
  _coordinator = coordinator;
  if (_coordinator) {
    _observer = std::make_shared<ControlLayerObserverImpl>(self);
    _coordinator->addObserver(_observer);
  }
}

- (void)setVideoPlayer:(AVPlayer *)player {
  self.player = player;
  self.state.playing = NO;
  self.state.isEnded = NO;
  [self.playbackBinder syncPlayStateWithState:self.state layout:self.activeLayoutResult];
  [player pause];
}

- (void)setFullscreen:(BOOL)isFullscreen {
  self.state.isFullscreen = isFullscreen;
  [self.timelineBinder syncFullscreenControlsWithState:self.state layout:self.activeLayoutResult];
}

- (void)setMuted:(BOOL)muted {
  self.state.isMuted = muted;
  [self.playbackBinder syncMuteControlsWithState:self.state layout:self.activeLayoutResult];
}

- (void)setShowFullscreenButton:(BOOL)show {
  self.state.showFullscreenButton = show;
  [self.timelineBinder syncVisibilityWithState:self.state layout:self.activeLayoutResult];
}

- (void)setShowSettingsButton:(BOOL)show {
  self.state.showSettingsButton = show;
  [self.chromeBinder syncVisibilityWithState:self.state layout:self.activeLayoutResult];
}

- (void)setTitle:(nullable NSString *)title {
  self.state.title = title;
  [self.chromeBinder syncTitleWithState:self.state layout:self.activeLayoutResult];
}

- (nullable NSString *)title {
  return self.state.title;
}

- (void)setCaptionsVisible:(BOOL)visible {
  self.state.captionsVisible = visible;
  [self.chromeBinder syncVisibilityWithState:self.state layout:self.activeLayoutResult];
}

- (void)setCaptionsActive:(BOOL)active {
  self.state.captionsActive = active;
  [self.chromeBinder syncVisibilityWithState:self.state layout:self.activeLayoutResult];
}

- (void)setIconsJSON:(nullable NSString *)iconsJSON {
  [self.state.customIcons removeAllObjects];
  [self.state.customIcons addEntriesFromDictionary:self.state.aotIcons];
  if (iconsJSON && iconsJSON.length > 0) {
    NSData *data = [iconsJSON dataUsingEncoding:NSUTF8StringEncoding];
    if (data) {
      NSError *err = nil;
      NSDictionary *dict = [NSJSONSerialization JSONObjectWithData:data options:0 error:&err];
      if ([dict isKindOfClass:[NSDictionary class]]) {
        [dict enumerateKeysAndObjectsUsingBlock:^(id key, id val, __unused BOOL *stop) {
          if ([key isKindOfClass:[NSString class]] && [val isKindOfClass:[NSString class]] && ((NSString *)val).length > 0) {
            self.state.customIcons[key] = val;
          }
        }];
      }
    }
  }
  [self syncAllStateToActiveLayout];
}

- (void)setAccentColorHex:(nullable NSString *)colorHex {
  UIColor *c = [NativeThemeSystem colorFromString:colorHex fallback:nil];
  self.state.explicitAccentColor = c ?: self.state.aotAccentColor;
  [self.timelineBinder syncThemeTokensWithState:self.state layout:self.activeLayoutResult settingsMenu:self.settingsMenu];
}

- (void)setTrackColorHex:(nullable NSString *)colorHex {
  UIColor *c = [NativeThemeSystem colorFromString:colorHex fallback:nil];
  self.state.explicitTrackColor = c ?: self.state.aotTrackColor;
  [self.timelineBinder syncThemeTokensWithState:self.state layout:self.activeLayoutResult settingsMenu:self.settingsMenu];
}

- (void)setBufferColorHex:(nullable NSString *)colorHex {
  UIColor *c = [NativeThemeSystem colorFromString:colorHex fallback:nil];
  self.state.explicitBufferColor = c ?: self.state.aotBufferColor;
  [self.timelineBinder syncThemeTokensWithState:self.state layout:self.activeLayoutResult settingsMenu:self.settingsMenu];
}

- (void)setSkipIntervalSeconds:(NSInteger)seconds {
  if (seconds > 0) {
    self.state.skipIntervalSeconds = seconds;
    [self.playbackBinder syncSkipControlsWithState:self.state layout:self.activeLayoutResult];
  }
}

- (void)setShowRewindButton:(BOOL)show {
  self.state.showRewindButton = show;
  [self.playbackBinder syncVisibilityWithState:self.state layout:self.activeLayoutResult];
}

- (void)setShowForwardButton:(BOOL)show {
  self.state.showForwardButton = show;
  [self.playbackBinder syncVisibilityWithState:self.state layout:self.activeLayoutResult];
}

- (void)setShowPlayPauseButton:(BOOL)show {
  self.state.showPlayPauseButton = show;
  [self.playbackBinder syncVisibilityWithState:self.state layout:self.activeLayoutResult];
}

- (void)setAutoHideTimeoutMs:(NSInteger)timeoutMs {
  self.state.autoHideTimeoutMs = timeoutMs;
  [self resetAutoHideTimer];
}

- (void)setControlsAllowed:(BOOL)allowed {
  self.state.controlsAllowed = allowed;
  if (!allowed) {
    [self invalidateAutoHideTimer];
    self.state.controlsVisible = NO;
    self.controlsContainerView.alpha = 0.0;
    self.controlsContainerView.hidden = YES;
    self.hidden = YES;
  } else {
    self.hidden = NO;
    self.userInteractionEnabled = YES;
    [self showControlsAnimated:NO];
  }
}

- (void)setControlsVisible:(BOOL)visible {
  [self setControlsAllowed:visible];
}

- (void)layoutSubviews {
  [super layoutSubviews];
  CGFloat width = self.bounds.size.width;
  CGFloat height = self.bounds.size.height;
  CGFloat topInset = self.state.autoAdjustSafeArea ? self.safeAreaInsets.top : 0.0;
  CGFloat bottomInset = self.state.autoAdjustSafeArea ? self.safeAreaInsets.bottom : 0.0;
  [CATransaction begin];
  [CATransaction setDisableActions:YES];
  self.topGradientLayer.frame = CGRectMake(0, 0, width, MIN(height * 0.45, MAX(90.0, topInset + 54.0)));
  self.bottomGradientLayer.frame = CGRectMake(0, MAX(0, height - MAX(100.0, bottomInset + 54.0)), width, MAX(100.0, bottomInset + 54.0));
  [CATransaction commit];
}

#pragma mark - UIGestureRecognizerDelegate & MenuOverlayViewDelegate

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
  (void)gestureRecognizer;
  if (self.settingsMenu.isPresented) return NO;
  if ([touch.view isKindOfClass:[UIControl class]] ||
      [touch.view isKindOfClass:[UIButton class]] ||
      [touch.view isKindOfClass:[UISlider class]]) {
    return NO;
  }
  return YES;
}

- (void)menuOverlayViewDidDismiss:(MenuOverlayView *)menuView {
  (void)menuView;
  if (self.state.playing) {
    [self resetAutoHideTimer];
  }
}

#pragma mark - Visibility & Auto-Hide Lifecycle

- (BOOL)controlsVisible { return self.state.controlsVisible; }
- (BOOL)isControlsVisible { return self.state.controlsVisible; }

- (void)handleBackgroundTap:(UITapGestureRecognizer *)recognizer {
  (void)recognizer;
  if (!self.state.controlsAllowed) return;
  if (self.state.controlsVisible) {
    [self hideControlsAnimated:YES];
  } else {
    [self showControlsAnimated:YES];
  }
}

- (void)showControlsAnimated:(BOOL)animated {
  if (!self.state.controlsAllowed) return;
  [self invalidateAutoHideTimer];
  self.state.controlsVisible = YES;
  self.controlsContainerView.hidden = NO;

  void (^showBlock)(void) = ^{
    self.controlsContainerView.alpha = 1.0;
  };
  if (animated) {
    [UIView animateWithDuration:0.25 animations:showBlock];
  } else {
    showBlock();
  }

  if (self.state.playing) {
    [self scheduleAutoHideControls];
  }
}

- (void)hideControlsAnimated:(BOOL)animated {
  [self invalidateAutoHideTimer];
  self.state.controlsVisible = NO;

  void (^hideBlock)(void) = ^{
    self.controlsContainerView.alpha = 0.0;
  };
  if (animated) {
    __weak ControlLayer *weakSelf = self;
    [UIView animateWithDuration:0.25 animations:hideBlock completion:^(__unused BOOL finished) {
      ControlLayer *strongSelf = weakSelf;
      if (strongSelf && !strongSelf.state.controlsVisible) {
        strongSelf.controlsContainerView.hidden = YES;
      }
    }];
  } else {
    hideBlock();
    self.controlsContainerView.hidden = YES;
  }
}

- (void)resetAutoHideTimer {
  [self invalidateAutoHideTimer];
  if (self.state.playing) {
    [self scheduleAutoHideControls];
  }
}

- (void)scheduleAutoHideControls {
  [self invalidateAutoHideTimer];
  if (self.state.autoHideTimeoutMs <= 0) return;
  NSTimeInterval interval = self.state.autoHideTimeoutMs / 1000.0;
  self.autoHideTimer = [NSTimer scheduledTimerWithTimeInterval:interval
                                                        target:self
                                                      selector:@selector(autoHideTimerFired:)
                                                      userInfo:nil
                                                       repeats:NO];
}

- (void)invalidateAutoHideTimer {
  if (self.autoHideTimer) {
    [self.autoHideTimer invalidate];
    self.autoHideTimer = nil;
  }
}

- (void)setVideoTrackSupported:(BOOL)supported {
  dispatch_async(dispatch_get_main_queue(), ^{
    self.unsupportedVideoCard.hidden = supported;
    if (!supported) {
      UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification,
                                      @"Video format not supported by OS. Playing audio only.");
    }
  });
}

- (void)autoHideTimerFired:(NSTimer *)timer {
  (void)timer;
  if (self.settingsMenu.isPresented) return;
  if (self.state.playing) {
    [self hideControlsAnimated:YES];
  }
}

- (void)dealloc {
  [self invalidateAutoHideTimer];
  if (_coordinator && _observer) {
    _coordinator->removeObserver(_observer);
  }
  _observer = nullptr;
  _coordinator = nullptr;
}

@end
