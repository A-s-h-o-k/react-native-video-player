//
//  NativeContainers.mm
//  Player
//
//  Structural layout containers for native player controls.
//  Includes NativeRow, NativeColumn, NativeCenterCluster, and NativeSpacer with touch pass-through.
//

#import "NativeContainers.h"

static void ApplyContainerCardStyle(UIView *view,
                                    UIColor * _Nullable backgroundColor,
                                    CGFloat cornerRadius,
                                    UIColor * _Nullable borderColor,
                                    CGFloat borderWidth) {
  if (backgroundColor) {
    view.backgroundColor = backgroundColor;
  }
  if (cornerRadius > 0.0) {
    view.layer.cornerRadius = cornerRadius;
    view.layer.masksToBounds = YES;
  }
  if (borderWidth > 0.0 && borderColor) {
    view.layer.borderColor = borderColor.CGColor;
    view.layer.borderWidth = borderWidth;
  }
}

#pragma mark - NativeSpacer

@implementation NativeSpacer

- (instancetype)initWithFrame:(CGRect)frame {
  self = [super initWithFrame:frame];
  if (self) {
    [self commonInit];
  }
  return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
  self = [super initWithCoder:coder];
  if (self) {
    [self commonInit];
  }
  return self;
}

- (void)commonInit {
  self.translatesAutoresizingMaskIntoConstraints = NO;
  self.backgroundColor = UIColor.clearColor;
  self.userInteractionEnabled = NO;

  [self setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
  [self setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisVertical];
  [self setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
  [self setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisVertical];
}

@end

#pragma mark - NativeRow

@interface NativeRow ()
@property (nonatomic, weak, nullable) NativeSpacer *firstSpacer;
@end

@implementation NativeRow

- (instancetype)initWithSpacing:(CGFloat)spacing {
  self = [super initWithFrame:CGRectZero];
  if (self) {
    self.spacing = spacing;
    [self commonRowInit];
  }
  return self;
}

- (instancetype)initWithFrame:(CGRect)frame {
  self = [super initWithFrame:frame];
  if (self) {
    self.spacing = 12.0;
    [self commonRowInit];
  }
  return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
  self = [super initWithCoder:coder];
  if (self) {
    self.spacing = 12.0;
    [self commonRowInit];
  }
  return self;
}

- (void)commonRowInit {
  self.translatesAutoresizingMaskIntoConstraints = NO;
  self.axis = UILayoutConstraintAxisHorizontal;
  self.alignment = UIStackViewAlignmentCenter;
  self.distribution = UIStackViewDistributionFill;
  self.insetsLayoutMarginsFromSafeArea = NO;
  self.touchPassThrough = YES;
}

- (void)addArrangedSubview:(UIView *)view {
  [super addArrangedSubview:view];
  if ([view isKindOfClass:[NativeSpacer class]]) {
    NativeSpacer *spacer = (NativeSpacer *)view;
    if (!self.firstSpacer) {
      self.firstSpacer = spacer;
    } else if (self.firstSpacer != spacer) {
      NSLayoutConstraint *eq = [spacer.widthAnchor constraintEqualToAnchor:self.firstSpacer.widthAnchor];
      eq.priority = UILayoutPriorityDefaultHigh;
      eq.active = YES;
    }
  }
}

- (void)setPaddingInsets:(UIEdgeInsets)insets {
  self.layoutMargins = insets;
  self.layoutMarginsRelativeArrangement = YES;
}

- (void)setContainerBackgroundColor:(nullable UIColor *)backgroundColor
                       cornerRadius:(CGFloat)cornerRadius
                        borderColor:(nullable UIColor *)borderColor
                        borderWidth:(CGFloat)borderWidth {
  ApplyContainerCardStyle(self, backgroundColor, cornerRadius, borderColor, borderWidth);
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
  UIView *hitView = [super hitTest:point withEvent:event];
  if (self.touchPassThrough && hitView == self) {
    return nil; // Transparent empty areas pass through to underlying video
  }
  return hitView;
}

@end

#pragma mark - NativeColumn

@interface NativeColumn ()
@property (nonatomic, weak, nullable) NativeSpacer *firstSpacer;
@end

@implementation NativeColumn

- (instancetype)initWithSpacing:(CGFloat)spacing {
  self = [super initWithFrame:CGRectZero];
  if (self) {
    self.spacing = spacing;
    [self commonColumnInit];
  }
  return self;
}

- (instancetype)initWithFrame:(CGRect)frame {
  self = [super initWithFrame:frame];
  if (self) {
    self.spacing = 8.0;
    [self commonColumnInit];
  }
  return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
  self = [super initWithCoder:coder];
  if (self) {
    self.spacing = 8.0;
    [self commonColumnInit];
  }
  return self;
}

- (void)commonColumnInit {
  self.translatesAutoresizingMaskIntoConstraints = NO;
  self.axis = UILayoutConstraintAxisVertical;
  self.alignment = UIStackViewAlignmentFill;
  self.distribution = UIStackViewDistributionFill;
  self.insetsLayoutMarginsFromSafeArea = NO;
  self.touchPassThrough = YES;
}

- (void)addArrangedSubview:(UIView *)view {
  [super addArrangedSubview:view];
  if ([view isKindOfClass:[NativeSpacer class]]) {
    NativeSpacer *spacer = (NativeSpacer *)view;
    if (!self.firstSpacer) {
      self.firstSpacer = spacer;
    } else if (self.firstSpacer != spacer) {
      NSLayoutConstraint *eq = [spacer.heightAnchor constraintEqualToAnchor:self.firstSpacer.heightAnchor];
      eq.priority = UILayoutPriorityDefaultHigh;
      eq.active = YES;
    }
  }
}

- (void)setPaddingInsets:(UIEdgeInsets)insets {
  self.layoutMargins = insets;
  self.layoutMarginsRelativeArrangement = YES;
}

- (void)setContainerBackgroundColor:(nullable UIColor *)backgroundColor
                       cornerRadius:(CGFloat)cornerRadius
                        borderColor:(nullable UIColor *)borderColor
                        borderWidth:(CGFloat)borderWidth {
  ApplyContainerCardStyle(self, backgroundColor, cornerRadius, borderColor, borderWidth);
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
  UIView *hitView = [super hitTest:point withEvent:event];
  if (self.touchPassThrough && hitView == self) {
    return nil; // Transparent empty areas pass through to underlying video
  }
  return hitView;
}

@end

#pragma mark - NativeCenterCluster

@interface NativeCenterCluster ()
@property (nonatomic, strong) NativeRow *innerRow;
@end

@implementation NativeCenterCluster

- (instancetype)init {
  return [self initWithSpacing:24.0];
}

- (instancetype)initWithSpacing:(CGFloat)spacing {
  self = [super initWithFrame:CGRectZero];
  if (self) {
    [self commonClusterInitWithSpacing:spacing];
  }
  return self;
}

- (instancetype)initWithFrame:(CGRect)frame {
  self = [super initWithFrame:frame];
  if (self) {
    [self commonClusterInitWithSpacing:24.0];
  }
  return self;
}

- (nullable instancetype)initWithCoder:(NSCoder *)coder {
  self = [super initWithCoder:coder];
  if (self) {
    [self commonClusterInitWithSpacing:24.0];
  }
  return self;
}

- (void)commonClusterInitWithSpacing:(CGFloat)spacing {
  self.translatesAutoresizingMaskIntoConstraints = NO;
  self.backgroundColor = UIColor.clearColor;
  _touchPassThrough = YES;

  _innerRow = [[NativeRow alloc] initWithSpacing:spacing];
  _innerRow.alignment = UIStackViewAlignmentCenter;
  _innerRow.distribution = UIStackViewDistributionFill;
  _innerRow.touchPassThrough = YES;
  [self addSubview:_innerRow];

  [NSLayoutConstraint activateConstraints:@[
    [_innerRow.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
    [_innerRow.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
    [_innerRow.topAnchor constraintGreaterThanOrEqualToAnchor:self.topAnchor],
    [_innerRow.bottomAnchor constraintLessThanOrEqualToAnchor:self.bottomAnchor],
    [_innerRow.leadingAnchor constraintGreaterThanOrEqualToAnchor:self.leadingAnchor],
    [_innerRow.trailingAnchor constraintLessThanOrEqualToAnchor:self.trailingAnchor],
    [_innerRow.heightAnchor constraintEqualToAnchor:self.heightAnchor]
  ]];
}

- (CGFloat)spacing {
  return self.innerRow.spacing;
}

- (void)setSpacing:(CGFloat)spacing {
  self.innerRow.spacing = spacing;
}

- (UIStackViewAlignment)alignment {
  return self.innerRow.alignment;
}

- (void)setAlignment:(UIStackViewAlignment)alignment {
  self.innerRow.alignment = alignment;
}

- (void)setTouchPassThrough:(BOOL)touchPassThrough {
  _touchPassThrough = touchPassThrough;
  self.innerRow.touchPassThrough = touchPassThrough;
}

- (NSArray<__kindof UIView *> *)arrangedSubviews {
  return self.innerRow.arrangedSubviews;
}

- (void)addArrangedSubview:(UIView *)view {
  [self.innerRow addArrangedSubview:view];
}

- (void)setPaddingInsets:(UIEdgeInsets)insets {
  [self.innerRow setPaddingInsets:insets];
}

- (void)setContainerBackgroundColor:(nullable UIColor *)backgroundColor
                       cornerRadius:(CGFloat)cornerRadius
                        borderColor:(nullable UIColor *)borderColor
                        borderWidth:(CGFloat)borderWidth {
  ApplyContainerCardStyle(self.innerRow, backgroundColor, cornerRadius, borderColor, borderWidth);
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
  UIView *hitView = [super hitTest:point withEvent:event];
  if (self.touchPassThrough && (hitView == self || hitView == self.innerRow)) {
    return nil;
  }
  return hitView;
}

@end
