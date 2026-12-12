//
//  ControlLayerState.mm
//  Player
//

#import "ControlLayerState.h"
#import "../../Base/NativeThemeSystem.h"
#import "../../Generated/PlayerThemeGenerated.h"

@implementation ControlLayerState

- (instancetype)init {
  self = [super init];
  if (self) {
    _playing = NO;
    _isEnded = NO;
    _isMuted = NO;
    _isFullscreen = NO;
    _autoAdjustSafeArea = YES;
    _controlsVisible = YES;
    _controlsAllowed = YES;
    _enableCustomLayout = NO;

    _skipIntervalSeconds = 15;
    _autoHideTimeoutMs = 5000;
    _showRewindButton = YES;
    _showForwardButton = YES;
    _showPlayPauseButton = YES;
    _showSettingsButton = YES;
    _showFullscreenButton = NO;
    _captionsVisible = YES;
    _captionsActive = NO;

    _lastCurrentTime = 0.0;
    _lastDuration = 0.0;
    _lastBufferPercentage = 0.0;

    _currentPlaybackRate = 1.0f;
    _currentResizeMode = @"contain";
    _aotIcons = [NSMutableDictionary dictionary];
    _customIcons = [NSMutableDictionary dictionary];
    _baseTheme = [[NativeThemeSystem sharedTheme] copyTheme];
    _theme = [_baseTheme copyTheme];
  }
  return self;
}

- (void)applyAotGeneratedThemeDefaults {
  _autoHideTimeoutMs = THEME_GEN_AUTO_HIDE_TIMEOUT;
  if (THEME_GEN_SKIP_INTERVAL > 0) {
    _skipIntervalSeconds = THEME_GEN_SKIP_INTERVAL;
  }
  _showRewindButton = THEME_GEN_SHOW_REWIND_BUTTON;
  _showForwardButton = THEME_GEN_SHOW_FORWARD_BUTTON;
  _showPlayPauseButton = THEME_GEN_SHOW_PLAY_PAUSE_BUTTON;
  _showSettingsButton = THEME_GEN_SHOW_SETTINGS_BUTTON;
  _showFullscreenButton = THEME_GEN_SHOW_FULLSCREEN_BUTTON;

  if (THEME_GEN_IS_CUSTOM) {
    _aotAccentColor = [NativeThemeSystem colorFromString:THEME_GEN_ACCENT_COLOR fallback:nil];
    _aotTrackColor = [NativeThemeSystem colorFromString:THEME_GEN_TRACK_COLOR fallback:nil];
    _aotBufferColor = [NativeThemeSystem colorFromString:THEME_GEN_BUFFER_COLOR fallback:nil];
    _explicitAccentColor = _aotAccentColor;
    _explicitTrackColor = _aotTrackColor;
    _explicitBufferColor = _aotBufferColor;

    NSDictionary<NSString *, NSString *> *aotIcons = @{
      @"play": THEME_GEN_ICON_PLAY,
      @"pause": THEME_GEN_ICON_PAUSE,
      @"replay": THEME_GEN_ICON_REPLAY,
      @"rewind": THEME_GEN_ICON_REWIND,
      @"forward": THEME_GEN_ICON_FORWARD,
      @"mute": THEME_GEN_ICON_MUTE,
      @"unmute": THEME_GEN_ICON_UNMUTE,
      @"fullscreenEnter": THEME_GEN_ICON_FULLSCREEN_ENTER,
      @"fullscreenExit": THEME_GEN_ICON_FULLSCREEN_EXIT,
      @"sliderThumb": THEME_GEN_ICON_SLIDER_THUMB,
      @"back": THEME_GEN_ICON_BACK,
      @"captions": THEME_GEN_ICON_CAPTIONS,
      @"settings": THEME_GEN_ICON_SETTINGS,
    };
    [aotIcons enumerateKeysAndObjectsUsingBlock:^(NSString *key, NSString *val, BOOL *stop) {
      (void)stop;
      if (val.length > 0) {
        self->_aotIcons[key] = val;
        self->_customIcons[key] = val;
      }
    }];
  }
}

@end
