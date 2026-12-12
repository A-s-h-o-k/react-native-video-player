//
//  NativeContainers.h
//  Player
//
//  Structural layout containers for native player controls.
//  Includes NativeRow, NativeColumn, NativeCenterCluster, and NativeSpacer with touch pass-through.
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

#pragma mark - NativeSpacer

/**
 * Flexible expanding spacer view that pushes adjacent items apart along the stack axis.
 */
@interface NativeSpacer : UIView
@end

#pragma mark - NativeRow

/**
 * Horizontal layout stack with configurable spacing, padding, and touch pass-through.
 */
@interface NativeRow : UIStackView

/** Whether touches on transparent container space pass through to the underlying video surface (default: YES) */
@property (nonatomic, assign) BOOL touchPassThrough;

/** Convenience initializer with spacing */
- (instancetype)initWithSpacing:(CGFloat)spacing;

/** Sets inner padding margins */
- (void)setPaddingInsets:(UIEdgeInsets)insets;

/** Applies optional card/pill background, corner radius, and border styling */
- (void)setContainerBackgroundColor:(nullable UIColor *)backgroundColor
                       cornerRadius:(CGFloat)cornerRadius
                        borderColor:(nullable UIColor *)borderColor
                        borderWidth:(CGFloat)borderWidth;

@end

#pragma mark - NativeColumn

/**
 * Vertical layout stack with configurable spacing, padding, and touch pass-through.
 */
@interface NativeColumn : UIStackView

/** Whether touches on transparent container space pass through to the underlying video surface (default: YES) */
@property (nonatomic, assign) BOOL touchPassThrough;

/** Convenience initializer with spacing */
- (instancetype)initWithSpacing:(CGFloat)spacing;

/** Sets inner padding margins */
- (void)setPaddingInsets:(UIEdgeInsets)insets;

/** Applies optional card/pill background, corner radius, and border styling */
- (void)setContainerBackgroundColor:(nullable UIColor *)backgroundColor
                       cornerRadius:(CGFloat)cornerRadius
                        borderColor:(nullable UIColor *)borderColor
                        borderWidth:(CGFloat)borderWidth;

@end

#pragma mark - NativeCenterCluster

/**
 * Centered horizontal cluster container tuned for hero center controls (Rewind, Play/Pause, Forward).
 * Centers an internal horizontal UIStackView so parent columns never stretch or spread buttons apart.
 */
@interface NativeCenterCluster : UIView

/** Whether touches on transparent container space pass through to the underlying video surface (default: YES) */
@property (nonatomic, assign) BOOL touchPassThrough;

/** Spacing between cluster controls (default: 24.0) */
@property (nonatomic, assign) CGFloat spacing;

/** Vertical alignment inside cluster (default: UIStackViewAlignmentCenter) */
@property (nonatomic, assign) UIStackViewAlignment alignment;

/** Internal arranged subviews */
@property (nonatomic, copy, readonly) NSArray<__kindof UIView *> *arrangedSubviews;

- (instancetype)init;
- (instancetype)initWithSpacing:(CGFloat)spacing;
- (void)addArrangedSubview:(UIView *)view;
- (void)setPaddingInsets:(UIEdgeInsets)insets;
- (void)setContainerBackgroundColor:(nullable UIColor *)backgroundColor
                       cornerRadius:(CGFloat)cornerRadius
                        borderColor:(nullable UIColor *)borderColor
                        borderWidth:(CGFloat)borderWidth;

@end

NS_ASSUME_NONNULL_END
