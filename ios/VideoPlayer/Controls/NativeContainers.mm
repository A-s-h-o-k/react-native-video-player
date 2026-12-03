//
//  NativeContainers.mm
//  Player
//
//  Structural layout containers for native player controls.
//  Includes NativeRow, NativeColumn, NativeCenterCluster, and NativeSpacer with touch pass-through.
//

#import "NativeContainers.h"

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

- (void)setPaddingInsets:(UIEdgeInsets)insets {
  self.layoutMargins = insets;
  self.layoutMarginsRelativeArrangement = YES;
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

- (void)setPaddingInsets:(UIEdgeInsets)insets {
  self.layoutMargins = insets;
  self.layoutMarginsRelativeArrangement = YES;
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

@implementation NativeCenterCluster

- (instancetype)init {
  self = [super initWithSpacing:24.0];
  if (self) {
    self.alignment = UIStackViewAlignmentCenter;
    self.distribution = UIStackViewDistributionEqualSpacing;
  }
  return self;
}

@end
