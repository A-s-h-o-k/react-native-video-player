//
//  GeneratedPlayerLayout.h
//  Player
//
//  AUTO-GENERATED AT BUILD TIME BY scripts/build-layout.js
//  DO NOT EDIT DIRECTLY.
//

#import <UIKit/UIKit.h>
#import "../Controls/NativeLayoutResult.h"

NS_ASSUME_NONNULL_BEGIN

@interface GeneratedPlayerLayout : NSObject

/** Whether a root player-layout.json override was compiled */
+ (BOOL)hasCustomLayoutOverride;

/** Builds the pre-compiled default template layout (from src/default-player-layout.json) */
+ (NativeLayoutResult *)buildDefaultLayout;

/** Builds the pre-compiled custom template layout (from player-layout.json, or default fallback) */
+ (NativeLayoutResult *)buildCustomLayout;

/** Alias for buildCustomLayout */
+ (NativeLayoutResult *)buildLayout;

/** Applies compiled theme tokens to NativeThemeSystem */
+ (void)applyDefaultThemeTokens;
+ (void)applyCustomThemeTokens;

@end

NS_ASSUME_NONNULL_END
