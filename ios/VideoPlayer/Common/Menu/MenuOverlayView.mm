//
//  MenuOverlayView.mm
//  Player
//
//  Created for Reusable Video Player Menu Subsystem.
//

#import "MenuOverlayView.h"
#import "../../Controls/NativeButton.h"

@implementation MenuItem

- (instancetype)initWithId:(NSString *)itemId
                     title:(NSString *)title
                  subtitle:(nullable NSString *)subtitle
                  iconName:(nullable NSString *)iconName
                isSelected:(BOOL)isSelected
                  subItems:(nullable NSArray<MenuItem *> *)subItems
                  onSelect:(nullable void (^)(MenuItem *item))onSelect {
  self = [super init];
  if (self) {
    _itemId = [itemId copy];
    _title = [title copy];
    _subtitle = [subtitle copy];
    _iconName = [iconName copy];
    _isSelected = isSelected;
    _subItems = subItems;
    _onSelect = [onSelect copy];
  }
  return self;
}

@end

#pragma mark - MenuRowButton (Internal Row View)

@interface MenuRowButton : UIControl

@property (nonatomic, strong) MenuItem *item;
@property (nonatomic, strong) UIColor *accentColor;
@property (nonatomic, strong) UIImageView *iconImageView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UIImageView *accessoryImageView;
@property (nonatomic, copy, nullable) void (^onRowTapped)(MenuItem *item);

@end

@implementation MenuRowButton

- (instancetype)initWithItem:(MenuItem *)item accentColor:(UIColor *)accentColor {
  self = [super initWithFrame:CGRectZero];
  if (self) {
    _item = item;
    _accentColor = accentColor ?: UIColor.whiteColor;
    self.translatesAutoresizingMaskIntoConstraints = NO;
    self.backgroundColor = UIColor.clearColor;
    self.layer.cornerRadius = 8.0;
    self.clipsToBounds = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;

    [self setupRowUI];
    [self addTarget:self action:@selector(handleTap) forControlEvents:UIControlEventTouchUpInside];
    [self addTarget:self action:@selector(handleTouchDown) forControlEvents:UIControlEventTouchDown];
    [self addTarget:self action:@selector(handleTouchUp) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
  }
  return self;
}

- (void)setupRowUI {
  UIStackView *contentStack = [[UIStackView alloc] init];
  contentStack.translatesAutoresizingMaskIntoConstraints = NO;
  contentStack.axis = UILayoutConstraintAxisHorizontal;
  contentStack.alignment = UIStackViewAlignmentCenter;
  contentStack.spacing = 12.0;
  contentStack.userInteractionEnabled = NO;
  [self addSubview:contentStack];

  [NSLayoutConstraint activateConstraints:@[
    [contentStack.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:12.0],
    [contentStack.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-12.0],
    [contentStack.topAnchor constraintEqualToAnchor:self.topAnchor constant:8.0],
    [contentStack.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-8.0],
    [self.heightAnchor constraintGreaterThanOrEqualToConstant:46.0]
  ]];

  // 1. Icon (Optional)
  if (self.item.iconName.length > 0) {
    self.iconImageView = [[UIImageView alloc] init];
    self.iconImageView.translatesAutoresizingMaskIntoConstraints = NO;
    self.iconImageView.contentMode = UIViewContentModeScaleAspectFit;
    self.iconImageView.tintColor = UIColor.whiteColor;
    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:17 weight:UIImageSymbolWeightMedium];
    self.iconImageView.image = [UIImage systemImageNamed:self.item.iconName withConfiguration:config];

    [NSLayoutConstraint activateConstraints:@[
      [self.iconImageView.widthAnchor constraintEqualToConstant:22.0],
      [self.iconImageView.heightAnchor constraintEqualToConstant:22.0]
    ]];
    [contentStack addArrangedSubview:self.iconImageView];
  }

  // 2. Titles Stack (Vertical)
  UIStackView *textStack = [[UIStackView alloc] init];
  textStack.axis = UILayoutConstraintAxisVertical;
  textStack.alignment = UIStackViewAlignmentLeading;
  textStack.spacing = 2.0;

  self.titleLabel = [[UILabel alloc] init];
  self.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
  self.titleLabel.textColor = UIColor.whiteColor;
  self.titleLabel.text = self.item.title;
  [textStack addArrangedSubview:self.titleLabel];

  if (self.item.subtitle.length > 0) {
    self.subtitleLabel = [[UILabel alloc] init];
    self.subtitleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    self.subtitleLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.65];
    self.subtitleLabel.text = self.item.subtitle;
    [textStack addArrangedSubview:self.subtitleLabel];
  }

  [contentStack addArrangedSubview:textStack];

  // 3. Accessory Icon (Checkmark or Chevron)
  self.accessoryImageView = [[UIImageView alloc] init];
  self.accessoryImageView.translatesAutoresizingMaskIntoConstraints = NO;
  self.accessoryImageView.contentMode = UIViewContentModeScaleAspectFit;

  if (self.item.subItems.count > 0) {
    UIImageSymbolConfiguration *chevronConfig = [UIImageSymbolConfiguration configurationWithPointSize:13 weight:UIImageSymbolWeightSemibold];
    self.accessoryImageView.image = [UIImage systemImageNamed:@"chevron.right" withConfiguration:chevronConfig];
    self.accessoryImageView.tintColor = [UIColor colorWithWhite:1.0 alpha:0.45];
    [contentStack addArrangedSubview:self.accessoryImageView];
  } else if (self.item.isSelected) {
    UIImageSymbolConfiguration *checkConfig = [UIImageSymbolConfiguration configurationWithPointSize:14 weight:UIImageSymbolWeightBold];
    self.accessoryImageView.image = [UIImage systemImageNamed:@"checkmark" withConfiguration:checkConfig];
    self.accessoryImageView.tintColor = self.accentColor;
    [contentStack addArrangedSubview:self.accessoryImageView];
  }

  [NSLayoutConstraint activateConstraints:@[
    [self.accessoryImageView.widthAnchor constraintEqualToConstant:18.0],
    [self.accessoryImageView.heightAnchor constraintEqualToConstant:18.0]
  ]];
}

- (void)handleTouchDown {
  self.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.12];
}

- (void)handleTouchUp {
  self.backgroundColor = UIColor.clearColor;
}

- (void)handleTap {
  if (self.onRowTapped) {
    self.onRowTapped(self.item);
  }
}

#if TARGET_OS_TV
- (BOOL)canBecomeFocused {
  return YES;
}

- (void)didUpdateFocusInContext:(UIFocusUpdateContext *)context withAnimationCoordinator:(UIFocusAnimationCoordinator *)coordinator {
  [coordinator addCoordinatedAnimations:^{
    if (self.isFocused) {
      self.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.25];
      self.transform = CGAffineTransformMakeScale(1.03, 1.03);
      self.layer.borderColor = UIColor.whiteColor.CGColor;
      self.layer.borderWidth = 1.5;
    } else {
      self.backgroundColor = UIColor.clearColor;
      self.transform = CGAffineTransformIdentity;
      self.layer.borderWidth = 0.0;
    }
  } completion:nil];
}
#endif

@end

#pragma mark - MenuOverlayView Implementation

@interface MenuOverlayView ()

@property (nonatomic, strong) UIView *scrimView;
@property (nonatomic, strong) UIVisualEffectView *cardBlurView;
@property (nonatomic, strong) UIView *headerView;
@property (nonatomic, strong) NativeButton *backButton;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) NativeButton *closeButton;
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIStackView *rowsStackView;

@property (nonatomic, strong) NSMutableArray<NSDictionary *> *navigationStack;
@property (nonatomic, strong) NSLayoutConstraint *cardTrailingConstraint;
@property (nonatomic, strong) NSLayoutConstraint *cardCenterYConstraint;
@property (nonatomic, strong) NSLayoutConstraint *cardWidthConstraint;
@property (nonatomic, strong) NSLayoutConstraint *cardHeightConstraint;

@end

@implementation MenuOverlayView

- (instancetype)initWithFrame:(CGRect)frame {
  self = [super initWithFrame:frame];
  if (self) {
    _navigationStack = [NSMutableArray array];
    _accentColor = [UIColor colorWithRed:0.9 green:0.1 blue:0.1 alpha:1.0]; // Default red accent
    self.translatesAutoresizingMaskIntoConstraints = NO;
    self.backgroundColor = UIColor.clearColor;
    self.alpha = 0.0;
    self.hidden = YES;

    [self setupUI];
  }
  return self;
}

- (void)setupUI {
  // 1. Scrim View
  self.scrimView = [[UIView alloc] init];
  self.scrimView.translatesAutoresizingMaskIntoConstraints = NO;
  self.scrimView.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.55];
  [self addSubview:self.scrimView];

  UITapGestureRecognizer *tapScrim = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleScrimTapped:)];
  [self.scrimView addGestureRecognizer:tapScrim];

  [NSLayoutConstraint activateConstraints:@[
    [self.scrimView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
    [self.scrimView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
    [self.scrimView.topAnchor constraintEqualToAnchor:self.topAnchor],
    [self.scrimView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor]
  ]];

  // 2. Card Blur View
  UIBlurEffect *blurEffect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleDark];
  self.cardBlurView = [[UIVisualEffectView alloc] initWithEffect:blurEffect];
  self.cardBlurView.translatesAutoresizingMaskIntoConstraints = NO;
  self.cardBlurView.layer.cornerRadius = 16.0;
  self.cardBlurView.clipsToBounds = YES;
  self.cardBlurView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.15].CGColor;
  self.cardBlurView.layer.borderWidth = 1.0;
  [self addSubview:self.cardBlurView];

  // Responsive floating card layout (centered vertically, anchored to trailing edge)
  self.cardWidthConstraint = [self.cardBlurView.widthAnchor constraintEqualToConstant:300.0];
  self.cardTrailingConstraint = [self.cardBlurView.trailingAnchor constraintEqualToAnchor:self.safeAreaLayoutGuide.trailingAnchor constant:-16.0];
  self.cardCenterYConstraint = [self.cardBlurView.centerYAnchor constraintEqualToAnchor:self.centerYAnchor];

  [NSLayoutConstraint activateConstraints:@[
    self.cardWidthConstraint,
    self.cardTrailingConstraint,
    self.cardCenterYConstraint,
    [self.cardBlurView.topAnchor constraintGreaterThanOrEqualToAnchor:self.safeAreaLayoutGuide.topAnchor constant:16.0],
    [self.cardBlurView.bottomAnchor constraintLessThanOrEqualToAnchor:self.safeAreaLayoutGuide.bottomAnchor constant:-16.0]
  ]];

  // 3. Header inside card contentView
  UIView *cardContent = self.cardBlurView.contentView;

  self.headerView = [[UIView alloc] init];
  self.headerView.translatesAutoresizingMaskIntoConstraints = NO;
  self.headerView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.04];
  [cardContent addSubview:self.headerView];

  self.backButton = [[NativeButton alloc] initWithSize:NativeButtonSizeSmall style:NativeButtonStyleClear];
  [self.backButton setSystemIcon:@"chevron.backward" pointSize:15 weight:UIImageSymbolWeightSemibold];
  [self.backButton configureAccessibilityWithLabel:@"Back" hint:@"Navigates to previous menu"];
  self.backButton.hidden = YES;
  __weak MenuOverlayView *weakSelf = self;
  self.backButton.onTap = ^(__kindof NativeBaseControl * _Nonnull control) {
    (void)control;
    [weakSelf popNavigation];
  };
  [self.headerView addSubview:self.backButton];

  self.titleLabel = [[UILabel alloc] init];
  self.titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
  self.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightBold];
  self.titleLabel.textColor = UIColor.whiteColor;
  self.titleLabel.text = @"Settings";
  [self.headerView addSubview:self.titleLabel];

  self.closeButton = [[NativeButton alloc] initWithSize:NativeButtonSizeSmall style:NativeButtonStyleClear];
  [self.closeButton setSystemIcon:@"xmark" pointSize:14 weight:UIImageSymbolWeightBold];
  [self.closeButton configureAccessibilityWithLabel:@"Close" hint:@"Dismisses menu"];
  self.closeButton.onTap = ^(__kindof NativeBaseControl * _Nonnull control) {
    (void)control;
    [weakSelf dismissAnimated:YES];
  };
  [self.headerView addSubview:self.closeButton];

  [NSLayoutConstraint activateConstraints:@[
    [self.headerView.leadingAnchor constraintEqualToAnchor:cardContent.leadingAnchor],
    [self.headerView.trailingAnchor constraintEqualToAnchor:cardContent.trailingAnchor],
    [self.headerView.topAnchor constraintEqualToAnchor:cardContent.topAnchor],
    [self.headerView.heightAnchor constraintEqualToConstant:48.0],

    [self.backButton.leadingAnchor constraintEqualToAnchor:self.headerView.leadingAnchor constant:6.0],
    [self.backButton.centerYAnchor constraintEqualToAnchor:self.headerView.centerYAnchor],

    [self.titleLabel.leadingAnchor constraintEqualToAnchor:self.headerView.leadingAnchor constant:44.0],
    [self.titleLabel.trailingAnchor constraintEqualToAnchor:self.closeButton.leadingAnchor constant:-8.0],
    [self.titleLabel.centerYAnchor constraintEqualToAnchor:self.headerView.centerYAnchor],

    [self.closeButton.trailingAnchor constraintEqualToAnchor:self.headerView.trailingAnchor constant:-6.0],
    [self.closeButton.centerYAnchor constraintEqualToAnchor:self.headerView.centerYAnchor]
  ]];

  // 4. Scrollable Rows Stack
  self.scrollView = [[UIScrollView alloc] init];
  self.scrollView.translatesAutoresizingMaskIntoConstraints = NO;
  self.scrollView.showsVerticalScrollIndicator = YES;
  [cardContent addSubview:self.scrollView];

  self.rowsStackView = [[UIStackView alloc] init];
  self.rowsStackView.translatesAutoresizingMaskIntoConstraints = NO;
  self.rowsStackView.axis = UILayoutConstraintAxisVertical;
  self.rowsStackView.spacing = 4.0;
  [self.scrollView addSubview:self.rowsStackView];

  [NSLayoutConstraint activateConstraints:@[
    [self.scrollView.leadingAnchor constraintEqualToAnchor:cardContent.leadingAnchor constant:8.0],
    [self.scrollView.trailingAnchor constraintEqualToAnchor:cardContent.trailingAnchor constant:-8.0],
    [self.scrollView.topAnchor constraintEqualToAnchor:self.headerView.bottomAnchor constant:8.0],
    [self.scrollView.bottomAnchor constraintEqualToAnchor:cardContent.bottomAnchor constant:-8.0],

    [self.rowsStackView.leadingAnchor constraintEqualToAnchor:self.scrollView.leadingAnchor],
    [self.rowsStackView.trailingAnchor constraintEqualToAnchor:self.scrollView.trailingAnchor],
    [self.rowsStackView.topAnchor constraintEqualToAnchor:self.scrollView.topAnchor],
    [self.rowsStackView.bottomAnchor constraintEqualToAnchor:self.scrollView.bottomAnchor],
    [self.rowsStackView.widthAnchor constraintEqualToAnchor:self.scrollView.widthAnchor]
  ]];

  // Adaptive height: hugs content stack up to available height
  self.cardHeightConstraint = [self.cardBlurView.heightAnchor constraintEqualToAnchor:self.rowsStackView.heightAnchor constant:68.0];
  self.cardHeightConstraint.priority = UILayoutPriorityDefaultHigh; // 750
  self.cardHeightConstraint.active = YES;
}

- (BOOL)isPresented {
  return !self.hidden && self.alpha > 0.0;
}

- (void)showInView:(UIView *)parentView withItems:(NSArray<MenuItem *> *)items title:(NSString *)title {
  if (self.superview != parentView) {
    [self removeFromSuperview];
    [parentView addSubview:self];
    [NSLayoutConstraint activateConstraints:@[
      [self.leadingAnchor constraintEqualToAnchor:parentView.leadingAnchor],
      [self.trailingAnchor constraintEqualToAnchor:parentView.trailingAnchor],
      [self.topAnchor constraintEqualToAnchor:parentView.topAnchor],
      [self.bottomAnchor constraintEqualToAnchor:parentView.bottomAnchor]
    ]];
  }

  [self.navigationStack removeAllObjects];
  [self.navigationStack addObject:@{ @"title": title ?: @"Settings", @"items": items }];

  [self renderCurrentStack];

  [self.layer removeAllAnimations];
  [self.cardBlurView.layer removeAllAnimations];
  self.hidden = NO;
  self.alpha = 0.0;
  self.cardBlurView.transform = CGAffineTransformMakeScale(0.94, 0.94);
  [UIView animateWithDuration:0.25 delay:0 usingSpringWithDamping:0.85 initialSpringVelocity:0.5 options:UIViewAnimationOptionCurveEaseOut animations:^{
    self.alpha = 1.0;
    self.cardBlurView.transform = CGAffineTransformIdentity;
  } completion:nil];
}

- (void)dismissAnimated:(BOOL)animated {
  if (!self.isPresented) return;

  if (animated) {
    [UIView animateWithDuration:0.2 delay:0 options:UIViewAnimationOptionCurveEaseIn animations:^{
      self.alpha = 0.0;
      self.cardBlurView.transform = CGAffineTransformMakeScale(0.94, 0.94);
    } completion:^(BOOL finished) {
      if (finished) {
        self.hidden = YES;
        [self.navigationStack removeAllObjects];
        if ([self.delegate respondsToSelector:@selector(menuOverlayViewDidDismiss:)]) {
          [self.delegate menuOverlayViewDidDismiss:self];
        }
      }
    }];
  } else {
    self.alpha = 0.0;
    self.hidden = YES;
    [self.navigationStack removeAllObjects];
    if ([self.delegate respondsToSelector:@selector(menuOverlayViewDidDismiss:)]) {
      [self.delegate menuOverlayViewDidDismiss:self];
    }
  }
}

- (void)handleScrimTapped:(UITapGestureRecognizer *)gesture {
  CGPoint point = [gesture locationInView:self];
  if (!CGRectContainsPoint(self.cardBlurView.frame, point)) {
    [self dismissAnimated:YES];
  }
}

- (void)renderCurrentStack {
  if (self.navigationStack.count == 0) return;

  NSDictionary *current = self.navigationStack.lastObject;
  NSString *title = current[@"title"];
  NSArray<MenuItem *> *items = current[@"items"];

  self.titleLabel.text = title;
  self.backButton.hidden = (self.navigationStack.count <= 1);

  // Clear existing row views
  for (UIView *view in self.rowsStackView.arrangedSubviews) {
    [self.rowsStackView removeArrangedSubview:view];
    [view removeFromSuperview];
  }

  __weak MenuOverlayView *weakSelf = self;
  for (MenuItem *item in items) {
    MenuRowButton *rowBtn = [[MenuRowButton alloc] initWithItem:item accentColor:self.accentColor];
    rowBtn.onRowTapped = ^(MenuItem *selectedItem) {
      [weakSelf handleItemTap:selectedItem];
    };
    [self.rowsStackView addArrangedSubview:rowBtn];
  }
}

- (void)handleItemTap:(MenuItem *)item {
  if (item.subItems.count > 0) {
    // Navigate into submenu
    [self.navigationStack addObject:@{ @"title": item.title, @"items": item.subItems }];
    [UIView transitionWithView:self.cardBlurView duration:0.2 options:UIViewAnimationOptionTransitionCrossDissolve animations:^{
      [self renderCurrentStack];
    } completion:nil];
  } else {
    // Leaf action
    if (item.onSelect) {
      item.onSelect(item);
    }
    if ([self.delegate respondsToSelector:@selector(menuOverlayView:didSelectItem:)]) {
      [self.delegate menuOverlayView:self didSelectItem:item];
    }
    // Dismiss after brief 150ms feedback
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
      [self dismissAnimated:YES];
    });
  }
}

- (void)popNavigation {
  if (self.navigationStack.count > 1) {
    [self.navigationStack removeLastObject];
    [UIView transitionWithView:self.cardBlurView duration:0.2 options:UIViewAnimationOptionTransitionCrossDissolve animations:^{
      [self renderCurrentStack];
    } completion:nil];
  }
}

@end

