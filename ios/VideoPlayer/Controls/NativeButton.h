//
//  NativeButton.h
//  Player
//
//  Universal native button component extending NativeBaseControl.
//  Inherits universal hit-box expansion, micro-press physics, TV focus scaling,
//  theme tokens, and auto-hide hooks with zero duplicated styling code.
//

#import "NativeBaseControl.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, NativeButtonSize) {
  NativeButtonSizeSmall,   // 36x36pt
  NativeButtonSizeMedium,  // 48x48pt
  NativeButtonSizeLarge,   // 72x72pt (Hero Play/Pause)
  NativeButtonSizeCustom   // Configurable dimension
};

typedef NS_ENUM(NSInteger, NativeButtonStyle) {
  NativeButtonStyleTranslucentCircle, // Dark semi-transparent circle/rounded shape
  NativeButtonStyleClear,             // Icon/label only, transparent background
  NativeButtonStyleSolid              // Opaque dark background
};

@interface NativeButton : NativeBaseControl

/** Size preset */
@property (nonatomic, assign) NativeButtonSize buttonSize;

/** Visual style preset */
@property (nonatomic, assign) NativeButtonStyle buttonStyle;

/** Custom dimension when buttonSize is NativeButtonSizeCustom (default: 48.0) */
@property (nonatomic, assign) CGFloat customDimension;

/** Resolved width/height dimension */
@property (nonatomic, assign, readonly) CGFloat resolvedDimension;

/** Internal icon image view */
@property (nonatomic, strong, readonly) UIImageView *iconImageView;

/** Internal badge or title label */
@property (nonatomic, strong, readonly) UILabel *badgeLabel;

/** Action identifier for coordinator action dispatch (e.g. @"player:togglePlay") */
@property (nonatomic, copy, nullable) NSString *actionIdentifier;

/** Node identifier from layout JSON (e.g. @"btn_next") */
@property (nonatomic, copy, nullable) NSString *controlIdentifier;

/** Preferred icon point size (defaults automatically from buttonSize, or explicit override) */
@property (nonatomic, assign) CGFloat preferredIconPointSize;

/** Preferred icon symbol weight */
@property (nonatomic, assign) UIImageSymbolWeight preferredIconWeight;

/** Designated Initializer with size and style */
- (instancetype)initWithSize:(NativeButtonSize)size style:(NativeButtonStyle)style;

/** Convenience helper for SF Symbol icons */
- (void)setSystemIcon:(NSString *)iconName pointSize:(CGFloat)pointSize weight:(UIImageSymbolWeight)weight;

/** Sets custom icon from asset name, SF Symbol, file path, or remote URL with system fallback */
- (void)setIconSource:(nullable NSString *)iconSource
   fallbackSystemIcon:(NSString *)fallbackSystemIcon
            pointSize:(CGFloat)pointSize
               weight:(UIImageSymbolWeight)weight;

/** Sets text badge or label */
- (void)setBadgeText:(nullable NSString *)text;

/** Accessibility helper for VoiceOver */
- (void)configureAccessibilityWithLabel:(NSString *)label hint:(nullable NSString *)hint;

@end

NS_ASSUME_NONNULL_END
