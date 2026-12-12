//
//  NativeScrubber.mm
//  Player
//
//  Universal timeline scrubber component extending NativeBaseControl.
//  Inherits universal hit-box expansion, theme tokens, and auto-hide scrub immunity.
//

#import "NativeScrubber.h"

#if !TARGET_OS_TV
@interface NativeTrackSlider : UISlider
@property (nonatomic, assign) CGFloat trackHeight;
@end

@implementation NativeTrackSlider
- (CGRect)trackRectForBounds:(CGRect)bounds {
  CGRect rect = [super trackRectForBounds:bounds];
  CGFloat h = self.trackHeight > 0 ? self.trackHeight : rect.size.height;
  rect.origin.y = CGRectGetMidY(bounds) - (h / 2.0);
  rect.size.height = h;
  return rect;
}
@end
#endif

@interface NativeScrubber ()
@property (nonatomic, assign, readwrite) BOOL isScrubbing;
#if !TARGET_OS_TV
@property (nonatomic, strong, readwrite) UISlider *slider;
@property (nonatomic, strong) NativeTrackSlider *trackSlider;
#else
@property (nonatomic, strong, readwrite) UIProgressView *tvProgressView;
@property (nonatomic, assign) CGFloat tvProgress;
#endif
@property (nonatomic, strong, readwrite) UIProgressView *bufferProgressView;
@property (nonatomic, strong) NSLayoutConstraint *bufferHeightConstraint;
@property (nonatomic, assign) BOOL hasCustomThumb;
@end

@implementation NativeScrubber

- (instancetype)initWithFrame:(CGRect)frame {
  self = [super initWithFrame:frame];
  if (self) {
    [self setupScrubberViews];
  }
  return self;
}

- (nullable instancetype)initWithCoder:(NSCoder *)coder {
  self = [super initWithCoder:coder];
  if (self) {
    [self setupScrubberViews];
  }
  return self;
}

- (void)setupScrubberViews {
  self.translatesAutoresizingMaskIntoConstraints = NO;
  self.enablePressPhysics = NO; // Scrubbers do not scale on touch
  self.immunityMode = NativeImmunityModeWhileActive; // Freeze auto-hide during scrub
  [self setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
  [self setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
  [self setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisVertical];
  
  _duration = 0.0;
  _trackHeight = 3.0;
  _thumbDiameter = 12.0;
  _isScrubbing = NO;
  _hasCustomThumb = NO;

  // 1. Buffer Progress View (layered beneath slider)
  _bufferProgressView = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
  _bufferProgressView.translatesAutoresizingMaskIntoConstraints = NO;
  _bufferProgressView.userInteractionEnabled = NO;
  _bufferProgressView.progress = 0.0;
  [self addSubview:_bufferProgressView];

  // 2. Interactive Slider (iOS) / Progress Track (tvOS)
#if !TARGET_OS_TV
  NativeTrackSlider *trackSlider = [[NativeTrackSlider alloc] initWithFrame:CGRectZero];
  trackSlider.trackHeight = _trackHeight;
  _trackSlider = trackSlider;
  _slider = trackSlider;
  _slider.translatesAutoresizingMaskIntoConstraints = NO;
  _slider.minimumValue = 0.0;
  _slider.maximumValue = 1.0;
  _slider.value = 0.0;
  _slider.continuous = YES;
  _slider.maximumTrackTintColor = UIColor.clearColor; // Reveals buffer track underneath
  
  // Attach touch & value events
  [_slider addTarget:self action:@selector(sliderTouchDown:) forControlEvents:UIControlEventTouchDown];
  [_slider addTarget:self action:@selector(sliderValueChanged:) forControlEvents:UIControlEventValueChanged];
  [_slider addTarget:self action:@selector(sliderTouchUp:) forControlEvents:(UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel)];
  
  [self addSubview:_slider];
#else
  _tvProgress = 0.0;
  _tvProgressView = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
  _tvProgressView.translatesAutoresizingMaskIntoConstraints = NO;
  _tvProgressView.progress = 0.0;
  _tvProgressView.trackTintColor = UIColor.clearColor;
  [self addSubview:_tvProgressView];
#endif

  // AutoLayout Pinning
  _bufferHeightConstraint = [_bufferProgressView.heightAnchor constraintEqualToConstant:_trackHeight];
  
  [NSLayoutConstraint activateConstraints:@[
    [_bufferProgressView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:2.0],
    [_bufferProgressView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-2.0],
    [_bufferProgressView.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
    _bufferHeightConstraint,
#if !TARGET_OS_TV
    [_slider.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
    [_slider.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
    [_slider.topAnchor constraintEqualToAnchor:self.topAnchor],
    [_slider.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
#else
    [_tvProgressView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:2.0],
    [_tvProgressView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-2.0],
    [_tvProgressView.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
    [_tvProgressView.heightAnchor constraintEqualToConstant:_trackHeight],
#endif
  ]];

  // Generate default thumb image
  [self updateDefaultThumb];

  // Accessibility
  self.isAccessibilityElement = YES;
  self.accessibilityLabel = @"Video timeline scrubber";
  self.accessibilityTraits = UIAccessibilityTraitAdjustable;

  [self applyThemeTokens:[NativeThemeSystem sharedTheme]];
}

#pragma mark - Sizing & Intrinsic Size

- (CGSize)intrinsicContentSize {
  return CGSizeMake(UIViewNoIntrinsicMetric, 32.0);
}

- (void)setTrackHeight:(CGFloat)trackHeight {
  _trackHeight = trackHeight;
  self.bufferHeightConstraint.constant = trackHeight;
#if !TARGET_OS_TV
  self.trackSlider.trackHeight = trackHeight;
  [self.slider setNeedsLayout];
#endif
  [self setNeedsLayout];
}

- (void)setThumbDiameter:(CGFloat)thumbDiameter {
  _thumbDiameter = thumbDiameter;
  if (!self.hasCustomThumb) {
    [self updateDefaultThumb];
  }
}

- (void)updateDefaultThumb {
  self.hasCustomThumb = NO;
#if !TARGET_OS_TV
  CGFloat d = self.thumbDiameter > 0 ? self.thumbDiameter : 12.0;
  CGSize size = CGSizeMake(d, d);
  UIColor *thumbColor = (self.activeTheme.accentColor ?: [NativeThemeSystem sharedTheme].accentColor) ?: UIColor.whiteColor;
  
  UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
  format.scale = [UIScreen mainScreen].scale;
  format.opaque = NO;
  
  UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:size format:format];
  UIImage *thumbImage = [renderer imageWithActions:^(UIGraphicsImageRendererContext * _Nonnull rendererContext) {
    CGContextRef ctx = rendererContext.CGContext;
    CGContextSetFillColorWithColor(ctx, thumbColor.CGColor);
    CGContextFillEllipseInRect(ctx, CGRectMake(0, 0, d, d));
  }];
  
  [self.slider setThumbImage:thumbImage forState:UIControlStateNormal];
  [self.slider setThumbImage:thumbImage forState:UIControlStateHighlighted];
#endif
}

- (void)setCustomThumbImage:(nullable UIImage *)thumbImage {
#if !TARGET_OS_TV
  if (thumbImage) {
    self.hasCustomThumb = YES;
    [self.slider setThumbImage:thumbImage forState:UIControlStateNormal];
    [self.slider setThumbImage:thumbImage forState:UIControlStateHighlighted];
  } else {
    [self updateDefaultThumb];
  }
#endif
}

- (void)setThumbFromSource:(nullable NSString *)source {
  if (!source || source.length == 0) {
    [self updateDefaultThumb];
    return;
  }

  // 1. Local file
  if ([source hasPrefix:@"file://"] || [source hasPrefix:@"/"]) {
    NSString *cleanPath = [source stringByReplacingOccurrencesOfString:@"file://" withString:@""];
    UIImage *img = [UIImage imageWithContentsOfFile:cleanPath];
    if (img) {
      [self setCustomThumbImage:img];
      return;
    }
  }
  // 2. Remote URL
  else if ([source hasPrefix:@"http://"] || [source hasPrefix:@"https://"]) {
    NSURL *url = [NSURL URLWithString:source];
    if (url) {
      __weak NativeScrubber *weakSelf = self;
      [[[NSURLSession sharedSession] dataTaskWithURL:url completionHandler:^(NSData * _Nullable data, __unused NSURLResponse * _Nullable response, NSError * _Nullable error) {
        UIImage *img = (data && !error) ? [UIImage imageWithData:data] : nil;
        dispatch_async(dispatch_get_main_queue(), ^{
          NativeScrubber *strongSelf = weakSelf;
          if (strongSelf) {
            if (img) {
              [strongSelf setCustomThumbImage:img];
            } else {
              [strongSelf updateDefaultThumb];
            }
          }
        });
      }] resume];
      return;
    }
  }
  // 3. Asset catalog
  else {
    UIImage *img = [UIImage imageNamed:source];
    if (img) {
      [self setCustomThumbImage:img];
      return;
    }
  }

  [self updateDefaultThumb];
}

#pragma mark - Progress & Buffer

- (CGFloat)progress {
#if !TARGET_OS_TV
  return self.slider.value;
#else
  return self.tvProgress;
#endif
}

- (void)setProgress:(CGFloat)progress {
  [self setProgress:progress animated:NO];
}

- (void)setProgress:(CGFloat)progress animated:(BOOL)animated {
  if (self.isScrubbing) return; // Do not overwrite while user is dragging
  CGFloat clamped = MAX(0.0, MIN(1.0, progress));
#if !TARGET_OS_TV
  [self.slider setValue:clamped animated:animated];
#else
  self.tvProgress = clamped;
  [self.tvProgressView setProgress:clamped animated:animated];
#endif
}

- (CGFloat)bufferProgress {
  return self.bufferProgressView.progress;
}

- (void)setBufferProgress:(CGFloat)bufferProgress {
  [self setBufferProgress:bufferProgress animated:NO];
}

- (void)setBufferProgress:(CGFloat)bufferProgress animated:(BOOL)animated {
  CGFloat clamped = MAX(0.0, MIN(1.0, bufferProgress));
  [self.bufferProgressView setProgress:clamped animated:animated];
}

- (NSTimeInterval)currentTime {
  return self.progress * self.duration;
}

#pragma mark - Theme Tokens

- (void)applyThemeTokens:(NativeThemeSystem *)theme {
  [super applyThemeTokens:theme];
  
#if !TARGET_OS_TV
  self.slider.minimumTrackTintColor = theme.accentColor;
  self.slider.thumbTintColor = theme.accentColor;
#else
  self.tvProgressView.progressTintColor = theme.accentColor;
#endif
  self.bufferProgressView.progressTintColor = theme.bufferColor;
  self.bufferProgressView.trackTintColor = theme.trackColor;
  if (!self.hasCustomThumb) {
    [self updateDefaultThumb];
  }
}

#pragma mark - 3-Phase Scrub Interactions

#if !TARGET_OS_TV
- (void)sliderTouchDown:(__unused UISlider *)sender {
  self.isScrubbing = YES;
  [self notifyInteractionOccurred];
  
  if (self.onScrubStart) {
    self.onScrubStart(self);
  }
}

- (void)sliderValueChanged:(UISlider *)sender {
  [self notifyInteractionOccurred];
  NSTimeInterval targetTime = sender.value * self.duration;
  
  if (self.onScrubUpdate) {
    self.onScrubUpdate(self, targetTime);
  }
}

- (void)sliderTouchUp:(UISlider *)sender {
  self.isScrubbing = NO;
  [self notifyInteractionOccurred];
  NSTimeInterval targetTime = sender.value * self.duration;
  
  if (self.onScrubEnd) {
    self.onScrubEnd(self, targetTime);
  }
}
#endif

#pragma mark - Accessibility

- (void)accessibilityIncrement {
  if (self.duration <= 0) return;
  NSTimeInterval step = 10.0; // 10s increment
  NSTimeInterval newTime = MIN(self.duration, self.currentTime + step);
  [self setProgress:(newTime / self.duration) animated:YES];
  if (self.onScrubEnd) {
    self.onScrubEnd(self, newTime);
  }
}

- (void)accessibilityDecrement {
  if (self.duration <= 0) return;
  NSTimeInterval step = 10.0; // 10s decrement
  NSTimeInterval newTime = MAX(0.0, self.currentTime - step);
  [self setProgress:(newTime / self.duration) animated:YES];
  if (self.onScrubEnd) {
    self.onScrubEnd(self, newTime);
  }
}

@end
