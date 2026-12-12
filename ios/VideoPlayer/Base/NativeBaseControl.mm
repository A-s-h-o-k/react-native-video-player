//
//  NativeBaseControl.mm
//  Player
//
//  Shared base control implementing universal hit-box expansion, micro-press physics,
//  TV focus engine scaling, auto-hide bus hooks, and theme token observation.
//

#import "NativeBaseControl.h"

@interface NativeBaseControl ()
@property (nonatomic, assign) BOOL isFocusedState;
@end

@implementation NativeBaseControl

- (instancetype)initWithFrame:(CGRect)frame {
  self = [super initWithFrame:frame];
  if (self) {
    [self commonInit];
  }
  return self;
}

- (nullable instancetype)initWithCoder:(NSCoder *)coder {
  self = [super initWithCoder:coder];
  if (self) {
    [self commonInit];
  }
  return self;
}

- (void)commonInit {
  NativeThemeSystem *theme = [NativeThemeSystem sharedTheme];
  self.minimumTouchTarget = theme.minimumTouchTarget;
  self.enablePressPhysics = YES;
  self.pressScale = theme.pressScale;
  self.enableTVFocusEngine = YES;
  self.focusScale = theme.focusScale;
  self.immunityMode = NativeImmunityModeNone;
  self.clipsToBounds = NO;
  self.exclusiveTouch = YES;

  [self addTarget:self action:@selector(handleTouchDown) forControlEvents:UIControlEventTouchDown];
  [self addTarget:self action:@selector(handleTouchUp) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
  [self addTarget:self action:@selector(handleTouchUpInsideAction) forControlEvents:UIControlEventTouchUpInside];
  
  [self applyThemeTokens:theme];
}

#pragma mark - Universal Hit-Target Expansion

- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
  CGSize minSize = self.minimumTouchTarget;
  CGFloat width = self.bounds.size.width;
  CGFloat height = self.bounds.size.height;
  
  // Symmetrically expand touch bounds if smaller than minimumTouchTarget
  CGFloat dx = (width < minSize.width) ? (minSize.width - width) / 2.0 : 0.0;
  CGFloat dy = (height < minSize.height) ? (minSize.height - height) / 2.0 : 0.0;
  
  CGRect hitBounds = CGRectInset(self.bounds, -dx, -dy);
  return CGRectContainsPoint(hitBounds, point);
}

#pragma mark - Micro-Press Spring Physics

- (void)handleTouchDown {
  [self notifyInteractionOccurred];
  
  if (!self.enablePressPhysics) return;
  
  [UIView animateWithDuration:0.1
                        delay:0.0
                      options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionCurveEaseOut
                   animations:^{
    self.transform = CGAffineTransformMakeScale(self.pressScale, self.pressScale);
  } completion:nil];
}

- (void)handleTouchUp {
  if (!self.enablePressPhysics) return;
  
  CGAffineTransform targetTransform = self.isFocusedState ? CGAffineTransformMakeScale(self.focusScale, self.focusScale) : CGAffineTransformIdentity;
  
  [UIView animateWithDuration:0.35
                        delay:0.0
       usingSpringWithDamping:0.6
        initialSpringVelocity:0.5
                      options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                   animations:^{
    self.transform = targetTransform;
  } completion:nil];
}

- (void)handleTouchUpInsideAction {
  if (self.onTap) {
    self.onTap(self);
  }
}

- (void)notifyInteractionOccurred {
  if (self.onInteractionOccurred) {
    self.onInteractionOccurred(self);
  }
}

#pragma mark - tvOS Focus Engine

#if TARGET_OS_TV
- (BOOL)canBecomeFocused {
  return self.enableTVFocusEngine && self.isEnabled && !self.isHidden && self.alpha > 0.01;
}

- (void)didUpdateFocusInContext:(UIFocusUpdateContext *)context withAnimationCoordinator:(UIFocusAnimationCoordinator *)coordinator {
  [super didUpdateFocusInContext:context withAnimationCoordinator:coordinator];
  
  BOOL isFocused = (context.nextFocusedView == self);
  self.isFocusedState = isFocused;
  
  [coordinator addCoordinatedAnimations:^{
    if (isFocused) {
      self.transform = CGAffineTransformMakeScale(self.focusScale, self.focusScale);
      UIColor *glowColor = self.activeTheme.accentColor ?: [NativeThemeSystem sharedTheme].accentColor;
      self.layer.shadowColor = glowColor.CGColor;
      self.layer.shadowRadius = 8.0;
      self.layer.shadowOpacity = 0.8;
      self.layer.shadowOffset = CGSizeZero;
    } else {
      self.transform = CGAffineTransformIdentity;
      self.layer.shadowOpacity = 0.0;
    }
  } completion:nil];
}
#endif

#pragma mark - Theme Tokens

- (void)applyThemeTokens:(NativeThemeSystem *)theme {
  self.activeTheme = theme ?: [NativeThemeSystem sharedTheme];
  self.pressScale = self.activeTheme.pressScale;
  self.focusScale = self.activeTheme.focusScale;
  self.minimumTouchTarget = self.activeTheme.minimumTouchTarget;
}

@end
