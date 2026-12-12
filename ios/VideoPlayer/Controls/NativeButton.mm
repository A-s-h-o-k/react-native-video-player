//
//  NativeButton.mm
//  Player
//
//  Universal native button component extending NativeBaseControl.
//  Inherits universal hit-box expansion, micro-press physics, TV focus scaling,
//  theme tokens, and auto-hide hooks with zero duplicated styling code.
//

#import "NativeButton.h"

@interface NativeButton ()
@property (nonatomic, assign, readwrite) CGFloat resolvedDimension;
@property (nonatomic, strong, readwrite) UIImageView *iconImageView;
@property (nonatomic, strong, readwrite) UILabel *badgeLabel;
@end

@implementation NativeButton

- (instancetype)initWithSize:(NativeButtonSize)size style:(NativeButtonStyle)style {
  self = [super initWithFrame:CGRectZero];
  if (self) {
    _buttonSize = size;
    _buttonStyle = style;
    _customDimension = 48.0;
    _preferredIconPointSize = (size == NativeButtonSizeLarge) ? 32.0 : (size == NativeButtonSizeSmall ? 16.0 : 22.0);
    _preferredIconWeight = (size == NativeButtonSizeLarge) ? UIImageSymbolWeightBold : UIImageSymbolWeightSemibold;
    [self setupButtonViews];
    [self applyStyleAndSize];
  }
  return self;
}

- (instancetype)initWithFrame:(CGRect)frame {
  self = [super initWithFrame:frame];
  if (self) {
    _buttonSize = NativeButtonSizeMedium;
    _buttonStyle = NativeButtonStyleTranslucentCircle;
    _customDimension = 48.0;
    _preferredIconPointSize = 22.0;
    _preferredIconWeight = UIImageSymbolWeightSemibold;
    [self setupButtonViews];
    [self applyStyleAndSize];
  }
  return self;
}

- (nullable instancetype)initWithCoder:(NSCoder *)coder {
  self = [super initWithCoder:coder];
  if (self) {
    _buttonSize = NativeButtonSizeMedium;
    _buttonStyle = NativeButtonStyleTranslucentCircle;
    _customDimension = 48.0;
    _preferredIconPointSize = 22.0;
    _preferredIconWeight = UIImageSymbolWeightSemibold;
    [self setupButtonViews];
    [self applyStyleAndSize];
  }
  return self;
}

- (void)setupButtonViews {
  self.translatesAutoresizingMaskIntoConstraints = NO;
  self.isAccessibilityElement = YES;
  self.accessibilityTraits = UIAccessibilityTraitButton;
  [self setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
  [self setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];

  // 1. Icon Image View
  _iconImageView = [[UIImageView alloc] initWithFrame:CGRectZero];
  _iconImageView.translatesAutoresizingMaskIntoConstraints = NO;
  _iconImageView.contentMode = UIViewContentModeScaleAspectFit;
  _iconImageView.tintColor = UIColor.whiteColor;
  _iconImageView.userInteractionEnabled = NO;
  [self addSubview:_iconImageView];

  // 2. Badge / Text Label
  _badgeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
  _badgeLabel.translatesAutoresizingMaskIntoConstraints = NO;
  _badgeLabel.textAlignment = NSTextAlignmentCenter;
  _badgeLabel.font = [UIFont systemFontOfSize:11.0 weight:UIFontWeightBold];
  _badgeLabel.textColor = UIColor.whiteColor;
  _badgeLabel.userInteractionEnabled = NO;
  _badgeLabel.hidden = YES;
  [self addSubview:_badgeLabel];

  // Center constraints
  [NSLayoutConstraint activateConstraints:@[
    [_iconImageView.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
    [_iconImageView.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
    [_iconImageView.widthAnchor constraintLessThanOrEqualToAnchor:self.widthAnchor multiplier:0.65],
    [_iconImageView.heightAnchor constraintLessThanOrEqualToAnchor:self.heightAnchor multiplier:0.65],

    [_badgeLabel.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
    [_badgeLabel.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
  ]];
}

#pragma mark - Geometry & Styles

- (void)setButtonSize:(NativeButtonSize)buttonSize {
  _buttonSize = buttonSize;
  [self applyStyleAndSize];
}

- (void)setButtonStyle:(NativeButtonStyle)buttonStyle {
  _buttonStyle = buttonStyle;
  [self applyStyleAndSize];
}

- (void)setCustomDimension:(CGFloat)customDimension {
  _customDimension = customDimension;
  if (self.buttonSize == NativeButtonSizeCustom) {
    [self applyStyleAndSize];
  }
}

- (void)applyStyleAndSize {
  switch (self.buttonSize) {
    case NativeButtonSizeSmall:
      self.resolvedDimension = 36.0;
      break;
    case NativeButtonSizeMedium:
      self.resolvedDimension = 48.0;
      break;
    case NativeButtonSizeLarge:
      self.resolvedDimension = 72.0;
      break;
    case NativeButtonSizeCustom:
      self.resolvedDimension = self.customDimension > 0 ? self.customDimension : 48.0;
      break;
  }

  NativeThemeSystem *theme = self.activeTheme ?: [NativeThemeSystem sharedTheme];

  switch (self.buttonStyle) {
    case NativeButtonStyleTranslucentCircle:
      self.backgroundColor = theme.controlBackgroundColor;
      self.layer.cornerRadius = self.resolvedDimension / 2.0;
      self.clipsToBounds = YES;
      break;
    case NativeButtonStyleClear:
      self.backgroundColor = UIColor.clearColor;
      self.layer.cornerRadius = 0.0;
      self.clipsToBounds = NO;
      break;
    case NativeButtonStyleSolid:
      self.backgroundColor = [UIColor colorWithWhite:0.15 alpha:1.0];
      self.layer.cornerRadius = self.resolvedDimension / 2.0;
      self.clipsToBounds = YES;
      break;
  }

  [self invalidateIntrinsicContentSize];
}

- (CGSize)intrinsicContentSize {
  return CGSizeMake(self.resolvedDimension, self.resolvedDimension);
}

#pragma mark - Theme Tokens Override

- (void)applyThemeTokens:(NativeThemeSystem *)theme {
  [super applyThemeTokens:theme];
  
  self.iconImageView.tintColor = theme.textColor;
  self.badgeLabel.textColor = theme.textColor;
  
  [self applyStyleAndSize];
}

#pragma mark - Icon Configuration

- (void)setSystemIcon:(NSString *)iconName pointSize:(CGFloat)pointSize weight:(UIImageSymbolWeight)weight {
  UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:pointSize weight:weight];
  UIImage *image = [UIImage systemImageNamed:iconName withConfiguration:config];
  self.iconImageView.image = image;
  self.badgeLabel.hidden = YES;
}

- (void)setIconSource:(nullable NSString *)iconSource
   fallbackSystemIcon:(NSString *)fallbackSystemIcon
            pointSize:(CGFloat)pointSize
               weight:(UIImageSymbolWeight)weight {
  if (pointSize > 0) {
    _preferredIconPointSize = pointSize;
    _preferredIconWeight = weight;
  }
  CGFloat resolvedPt = _preferredIconPointSize > 0 ? _preferredIconPointSize : 22.0;
  if (iconSource && iconSource.length > 0) {
    // 1. Local filesystem path
    if ([iconSource hasPrefix:@"file://"] || [iconSource hasPrefix:@"/"]) {
      NSString *cleanPath = [iconSource stringByReplacingOccurrencesOfString:@"file://" withString:@""];
      UIImage *image = [UIImage imageWithContentsOfFile:cleanPath];
      if (image) {
        self.iconImageView.image = image;
        self.badgeLabel.hidden = YES;
        return;
      }
    }
    // 2. Remote HTTP/HTTPS URL
    else if ([iconSource hasPrefix:@"http://"] || [iconSource hasPrefix:@"https://"]) {
      NSURL *url = [NSURL URLWithString:iconSource];
      if (url) {
        __weak NativeButton *weakSelf = self;
        [[[NSURLSession sharedSession] dataTaskWithURL:url completionHandler:^(NSData * _Nullable data, __unused NSURLResponse * _Nullable response, NSError * _Nullable error) {
          if (data && !error) {
            UIImage *image = [UIImage imageWithData:data];
            if (image) {
              dispatch_async(dispatch_get_main_queue(), ^{
                NativeButton *strongSelf = weakSelf;
                if (!strongSelf) return;
                strongSelf.iconImageView.image = image;
                strongSelf.badgeLabel.hidden = YES;
              });
            }
          }
        }] resume];
        return;
      }
    }
    // 3. Asset Catalog or SF Symbol
    else {
      UIImage *assetImg = [UIImage imageNamed:iconSource];
      if (assetImg) {
        self.iconImageView.image = assetImg;
        self.badgeLabel.hidden = YES;
        return;
      }
      
      UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:resolvedPt weight:_preferredIconWeight];
      UIImage *symbolImg = [UIImage systemImageNamed:iconSource withConfiguration:config];
      if (symbolImg) {
        self.iconImageView.image = symbolImg;
        self.badgeLabel.hidden = YES;
        return;
      }
    }
  }

  // Fallback to system icon
  [self setSystemIcon:fallbackSystemIcon pointSize:resolvedPt weight:_preferredIconWeight];
}

#pragma mark - Badge / Label

- (void)setBadgeText:(nullable NSString *)text {
  if (text && text.length > 0) {
    self.badgeLabel.text = text;
    self.badgeLabel.hidden = NO;
  } else {
    self.badgeLabel.text = nil;
    self.badgeLabel.hidden = YES;
  }
}

#pragma mark - Accessibility

- (void)configureAccessibilityWithLabel:(NSString *)label hint:(nullable NSString *)hint {
  self.accessibilityLabel = label;
  self.accessibilityHint = hint;
}

@end
