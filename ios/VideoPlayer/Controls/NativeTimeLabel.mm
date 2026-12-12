//
//  NativeTimeLabel.mm
//  Player
//
//  Universal zero-jitter timecode label extending NativeBaseControl.
//  Inherits universal hit-box expansion, theme tokens, and auto-hide hooks.
//

#import "NativeTimeLabel.h"

static NSString *FormatTimecode(NSTimeInterval seconds, BOOL forceHours) {
  if (isnan(seconds) || seconds < 0) seconds = 0;
  NSInteger totalSec = (NSInteger)seconds;
  NSInteger hours = totalSec / 3600;
  NSInteger minutes = (totalSec % 3600) / 60;
  NSInteger secs = totalSec % 60;
  
  if (hours > 0 || forceHours) {
    return [NSString stringWithFormat:@"%ld:%02ld:%02ld", (long)hours, (long)minutes, (long)secs];
  } else {
    return [NSString stringWithFormat:@"%02ld:%02ld", (long)minutes, (long)secs];
  }
}

static NSString *SpokenTimeString(NSTimeInterval seconds) {
  if (isnan(seconds) || seconds < 0) seconds = 0;
  NSInteger totalSec = (NSInteger)seconds;
  NSInteger hours = totalSec / 3600;
  NSInteger minutes = (totalSec % 3600) / 60;
  NSInteger secs = totalSec % 60;
  
  if (hours > 0) {
    return [NSString stringWithFormat:@"%ld hours %ld minutes %ld seconds", (long)hours, (long)minutes, (long)secs];
  } else {
    return [NSString stringWithFormat:@"%ld minutes %ld seconds", (long)minutes, (long)secs];
  }
}

@interface NativeTimeLabel ()
@property (nonatomic, strong, readwrite) UILabel *label;
@property (nonatomic, copy) NSString *cachedText;
@end

@implementation NativeTimeLabel

- (instancetype)initWithMode:(NativeTimeLabelMode)mode {
  self = [super initWithFrame:CGRectZero];
  if (self) {
    _mode = mode;
    [self setupTimeLabel];
  }
  return self;
}

- (instancetype)initWithFrame:(CGRect)frame {
  self = [super initWithFrame:frame];
  if (self) {
    _mode = NativeTimeLabelModeElapsed;
    [self setupTimeLabel];
  }
  return self;
}

- (nullable instancetype)initWithCoder:(NSCoder *)coder {
  self = [super initWithCoder:coder];
  if (self) {
    _mode = NativeTimeLabelModeElapsed;
    [self setupTimeLabel];
  }
  return self;
}

- (void)setupTimeLabel {
  self.translatesAutoresizingMaskIntoConstraints = NO;
  self.enablePressPhysics = NO; // Text labels do not scale on touch
  self.isAccessibilityElement = YES;
  [self setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
  [self setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
  
  _currentTime = 0.0;
  _duration = 0.0;
  _tapToToggle = NO;
  _fontSize = 12.0;
  _fontWeight = UIFontWeightMedium;
  _cachedText = @"";

  _label = [[UILabel alloc] initWithFrame:CGRectZero];
  _label.translatesAutoresizingMaskIntoConstraints = NO;
  _label.textAlignment = NSTextAlignmentCenter;
  _label.font = [UIFont monospacedDigitSystemFontOfSize:_fontSize weight:_fontWeight];
  _label.textColor = UIColor.whiteColor;
  _label.userInteractionEnabled = NO;

  // High content-hugging and compression resistance to prevent truncation
  [_label setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
  [_label setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];

  [self addSubview:_label];

  [NSLayoutConstraint activateConstraints:@[
    [_label.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
    [_label.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
    [_label.topAnchor constraintEqualToAnchor:self.topAnchor],
    [_label.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
  ]];

  [self updateLabelText];
  [self applyThemeTokens:[NativeThemeSystem sharedTheme]];
}

#pragma mark - Properties

- (void)setMode:(NativeTimeLabelMode)mode {
  if (_mode != mode) {
    _mode = mode;
    [self updateLabelText];
  }
}

- (void)setFontSize:(CGFloat)fontSize {
  _fontSize = fontSize;
  self.label.font = [UIFont monospacedDigitSystemFontOfSize:_fontSize weight:_fontWeight];
  [self invalidateIntrinsicContentSize];
}

- (void)setFontWeight:(UIFontWeight)fontWeight {
  _fontWeight = fontWeight;
  self.label.font = [UIFont monospacedDigitSystemFontOfSize:_fontSize weight:_fontWeight];
}

- (void)setCurrentTime:(NSTimeInterval)currentTime {
  _currentTime = currentTime;
  [self updateLabelText];
}

- (void)setDuration:(NSTimeInterval)duration {
  _duration = duration;
  [self updateLabelText];
}

- (void)updateTime:(NSTimeInterval)current duration:(NSTimeInterval)duration {
  _currentTime = current;
  _duration = duration;
  [self updateLabelText];
}

#pragma mark - High-Speed Formatter

- (void)updateLabelText {
  BOOL forceHours = (self.duration >= 3600.0) || (self.currentTime >= 3600.0);
  NSString *newText = @"00:00";
  NSString *spokenValue = @"";

  switch (self.mode) {
    case NativeTimeLabelModeElapsed: {
      newText = FormatTimecode(self.currentTime, forceHours);
      spokenValue = [NSString stringWithFormat:@"%@ elapsed", SpokenTimeString(self.currentTime)];
      self.accessibilityLabel = @"Elapsed playback time";
      break;
    }
    case NativeTimeLabelModeDuration: {
      if (self.duration <= 0.0) {
        newText = @"--:--";
        spokenValue = @"Indefinite duration";
      } else {
        newText = FormatTimecode(self.duration, forceHours);
        spokenValue = [NSString stringWithFormat:@"Total duration %@", SpokenTimeString(self.duration)];
      }
      self.accessibilityLabel = @"Total media duration";
      break;
    }
    case NativeTimeLabelModeRemaining: {
      if (self.duration <= 0.0) {
        newText = @"--:--";
        spokenValue = @"Live stream";
      } else {
        NSTimeInterval remaining = MAX(0.0, self.duration - self.currentTime);
        newText = [NSString stringWithFormat:@"-%@", FormatTimecode(remaining, forceHours)];
        spokenValue = [NSString stringWithFormat:@"%@ remaining", SpokenTimeString(remaining)];
      }
      self.accessibilityLabel = @"Remaining playback time";
      break;
    }
    case NativeTimeLabelModeCombined: {
      NSString *curStr = FormatTimecode(self.currentTime, forceHours);
      NSString *durStr = (self.duration > 0.0) ? FormatTimecode(self.duration, forceHours) : @"--:--";
      newText = [NSString stringWithFormat:@"%@ / %@", curStr, durStr];
      spokenValue = [NSString stringWithFormat:@"%@ of %@", SpokenTimeString(self.currentTime), SpokenTimeString(self.duration)];
      self.accessibilityLabel = @"Playback time";
      break;
    }
    case NativeTimeLabelModeLive: {
      if (self.currentTime < 0.0) {
        NSTimeInterval offset = fabs(self.currentTime);
        newText = [NSString stringWithFormat:@"● LIVE -%@", FormatTimecode(offset, NO)];
        spokenValue = [NSString stringWithFormat:@"Live broadcast, %@ behind live edge", SpokenTimeString(offset)];
      } else {
        newText = @"● LIVE";
        spokenValue = @"Live broadcast";
      }
      self.accessibilityLabel = @"Live stream status";
      break;
    }
  }

  // Fast string equality check before triggering layout invalidation
  if (![newText isEqualToString:self.cachedText]) {
    NSUInteger oldLen = self.cachedText.length;
    self.cachedText = newText;
    self.label.text = newText;
    self.accessibilityValue = spokenValue;

    if (newText.length != oldLen) {
      [self invalidateIntrinsicContentSize];
    }
  }
}

#pragma mark - Tap to Toggle

- (void)handleTouchUpInsideAction {
  [super handleTouchUpInsideAction];
  
  if (self.tapToToggle) {
    if (self.mode == NativeTimeLabelModeElapsed) {
      self.mode = NativeTimeLabelModeRemaining;
    } else if (self.mode == NativeTimeLabelModeRemaining) {
      self.mode = NativeTimeLabelModeElapsed;
    }
  }
}

#pragma mark - Theme Tokens

- (void)applyThemeTokens:(NativeThemeSystem *)theme {
  [super applyThemeTokens:theme];
  
  if (self.mode == NativeTimeLabelModeDuration) {
    self.label.textColor = [theme.textColor colorWithAlphaComponent:0.7];
  } else if (self.mode == NativeTimeLabelModeLive) {
    self.label.textColor = theme.accentColor;
  } else {
    self.label.textColor = theme.textColor;
  }
}

- (CGSize)intrinsicContentSize {
  return [self.label intrinsicContentSize];
}

@end
