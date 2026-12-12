//
//  NativeTextLabel.mm
//  Player
//
//  Universal text / video title label component for declarative layouts.
//  Configured with tail truncation, flex expansion, and theme token binding.
//

#import "NativeTextLabel.h"

@interface NativeTextLabel ()
@property (nonatomic, strong, readwrite) UILabel *label;
@end

@implementation NativeTextLabel

- (instancetype)initWithFrame:(CGRect)frame {
  self = [super initWithFrame:frame];
  if (self) {
    [self setupTextLabel];
  }
  return self;
}

- (nullable instancetype)initWithCoder:(NSCoder *)coder {
  self = [super initWithCoder:coder];
  if (self) {
    [self setupTextLabel];
  }
  return self;
}

- (void)setupTextLabel {
  self.translatesAutoresizingMaskIntoConstraints = NO;
  self.backgroundColor = UIColor.clearColor;
  self.userInteractionEnabled = NO; // Pass empty taps through to ControlLayer background tap

  _fontSize = 15.0;
  _fontWeight = UIFontWeightSemibold;
  _maxLines = 1;
  _isDynamicTitle = NO;

  _label = [[UILabel alloc] initWithFrame:CGRectZero];
  _label.translatesAutoresizingMaskIntoConstraints = NO;
  _label.font = [UIFont systemFontOfSize:_fontSize weight:_fontWeight];
  _label.textColor = [NativeThemeSystem sharedTheme].textColor;
  _label.shadowColor = [UIColor colorWithWhite:0.0 alpha:0.5];
  _label.shadowOffset = CGSizeMake(0.0, 1.0);
  _label.lineBreakMode = NSLineBreakByTruncatingTail;
  _label.numberOfLines = _maxLines;
  _label.text = @"";
  _label.isAccessibilityElement = YES;
  _label.accessibilityTraits = UIAccessibilityTraitHeader;

  // Default compact hugging unless marked as flexible dynamic title
  [self updateHuggingForDynamicTitle:_isDynamicTitle];

  [self addSubview:_label];

  [NSLayoutConstraint activateConstraints:@[
    [_label.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
    [_label.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
    [_label.topAnchor constraintEqualToAnchor:self.topAnchor],
    [_label.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
  ]];
}

- (void)updateHuggingForDynamicTitle:(BOOL)dynamicTitle {
  UILayoutPriority priority = dynamicTitle ? UILayoutPriorityDefaultLow : UILayoutPriorityRequired;
  [self setContentHuggingPriority:priority forAxis:UILayoutConstraintAxisHorizontal];
  [self setContentCompressionResistancePriority:dynamicTitle ? UILayoutPriorityDefaultLow : UILayoutPriorityDefaultHigh
                                        forAxis:UILayoutConstraintAxisHorizontal];
  [self.label setContentHuggingPriority:priority forAxis:UILayoutConstraintAxisHorizontal];
  [self.label setContentCompressionResistancePriority:dynamicTitle ? UILayoutPriorityDefaultLow : UILayoutPriorityDefaultHigh
                                              forAxis:UILayoutConstraintAxisHorizontal];
}

- (void)setIsDynamicTitle:(BOOL)isDynamicTitle {
  _isDynamicTitle = isDynamicTitle;
  [self updateHuggingForDynamicTitle:isDynamicTitle];
}

- (void)setText:(nullable NSString *)text {
  _text = [text copy];
  self.label.text = text ?: @"";
  self.label.accessibilityLabel = text;
  [self invalidateIntrinsicContentSize];
}

- (void)setFontSize:(CGFloat)fontSize {
  _fontSize = fontSize;
  self.label.font = [UIFont systemFontOfSize:_fontSize weight:_fontWeight];
  [self invalidateIntrinsicContentSize];
}

- (void)setFontWeight:(UIFontWeight)fontWeight {
  _fontWeight = fontWeight;
  self.label.font = [UIFont systemFontOfSize:_fontSize weight:_fontWeight];
  [self invalidateIntrinsicContentSize];
}

- (void)setMaxLines:(NSInteger)maxLines {
  _maxLines = maxLines;
  self.label.numberOfLines = maxLines;
  [self invalidateIntrinsicContentSize];
}

- (void)applyThemeTokens:(NativeThemeSystem *)theme {
  self.label.textColor = theme.textColor;
}

- (CGSize)intrinsicContentSize {
  return [self.label intrinsicContentSize];
}

@end
