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

@end

#pragma mark - NativeCenterCluster

/**
 * Centered horizontal cluster container tuned for hero center controls (Rewind, Play/Pause, Forward).
 */
@interface NativeCenterCluster : NativeRow

- (instancetype)init;

@end

NS_ASSUME_NONNULL_END
