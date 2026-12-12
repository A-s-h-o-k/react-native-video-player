//
//  NativeThemeSystem.h
//  Player
//
//  Centralized design tokens and theme engine for native video player components.
//

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface NativeThemeSystem : NSObject <NSCopying>

/** Shared singleton instance */
+ (instancetype)sharedTheme;

/** Creates an isolated mutable copy of this theme */
- (instancetype)copyTheme;

/** Parses #RGB, #RRGGBB, #RRGGBBAA, rgb(...), or rgba(...) into a UIColor */
+ (nullable UIColor *)colorFromString:(nullable NSString *)colorString
                             fallback:(nullable UIColor *)fallbackColor;

/** Brand accent highlight color (thumb, progress, focus rings) */
@property (nonatomic, strong) UIColor *accentColor;

/** Background timeline track color */
@property (nonatomic, strong) UIColor *trackColor;

/** Buffered network chunks color */
@property (nonatomic, strong) UIColor *bufferColor;

/** Semi-transparent control button background */
@property (nonatomic, strong) UIColor *controlBackgroundColor;

/** Primary text and icon tint */
@property (nonatomic, strong) UIColor *textColor;

/** Secondary / muted text color */
@property (nonatomic, strong) UIColor *secondaryTextColor;

/** Base corner radius for controls and overlays */
@property (nonatomic, assign) CGFloat cornerRadius;

/** Scale factor on user press (default: 0.92) */
@property (nonatomic, assign) CGFloat pressScale;

/** Scale factor when focused on tvOS (default: 1.15) */
@property (nonatomic, assign) CGFloat focusScale;

/** Minimum touch target size (default: 44x44pt) */
@property (nonatomic, assign) CGSize minimumTouchTarget;

/** Updates tokens from a JSON dictionary (from Fabric props or player-theme.json) */
- (void)updateFromDictionary:(NSDictionary *)dictionary;

/** Resets all tokens to default cinema theme */
- (void)resetToDefaults;

@end

NS_ASSUME_NONNULL_END
