//
//  NativeBaseControl.h
//  Player
//
//  Shared base control implementing universal hit-box expansion, micro-press physics,
//  TV focus engine scaling, auto-hide bus hooks, and theme token observation.
//

#import <UIKit/UIKit.h>
#import "NativeThemeSystem.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, NativeImmunityMode) {
  NativeImmunityModeNone,          // Standard button: tap resets 5s timer
  NativeImmunityModeWhileActive,   // Scrubber: drag suspends timer until release
  NativeImmunityModeIndefinite     // Menu: remains visible until explicitly dismissed
};

@class NativeBaseControl;

typedef void (^NativeControlTapHandler)(__kindof NativeBaseControl *control);
typedef void (^NativeInteractionHandler)(__kindof NativeBaseControl *control);

@interface NativeBaseControl : UIControl

/** Minimum touch target size (defaults to Apple HIG 44x44pt) */
@property (nonatomic, assign) CGSize minimumTouchTarget;

/** Whether to animate down-scale to pressScale on user touch (default: YES) */
@property (nonatomic, assign) BOOL enablePressPhysics;

/** Custom press scale factor (default: 0.92) */
@property (nonatomic, assign) CGFloat pressScale;

/** Whether to support tvOS UIFocusEngine scaling and glow (default: YES) */
@property (nonatomic, assign) BOOL enableTVFocusEngine;

/** Scale factor when focused on tvOS (default: 1.15) */
@property (nonatomic, assign) CGFloat focusScale;

/** Auto-hide immunity mode (default: NativeImmunityModeNone) */
@property (nonatomic, assign) NativeImmunityMode immunityMode;

/** Callback executed when user interaction occurs (used to reset auto-hide timer) */
@property (nonatomic, copy, nullable) NativeInteractionHandler onInteractionOccurred;

/** Block-based tap handler convenience */
@property (nonatomic, copy, nullable) NativeControlTapHandler onTap;

/** Designated Initializer */
- (instancetype)initWithFrame:(CGRect)frame NS_DESIGNATED_INITIALIZER;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_DESIGNATED_INITIALIZER;

/** Most recently applied theme tokens */
@property (nonatomic, strong) NativeThemeSystem *activeTheme;

/** Applies design tokens from the theme system. Subclasses override to update specific child views. */
- (void)applyThemeTokens:(NativeThemeSystem *)theme NS_REQUIRES_SUPER;

/** Convenience helper to trigger interaction hook */
- (void)notifyInteractionOccurred;

/** Action invoked on TouchUpInside. Subclasses can override to inject behavior before/after onTap. */
- (void)handleTouchUpInsideAction NS_REQUIRES_SUPER;

@end

NS_ASSUME_NONNULL_END
