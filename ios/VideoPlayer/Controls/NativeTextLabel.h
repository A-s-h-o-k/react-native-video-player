//
//  NativeTextLabel.h
//  Player
//
//  Universal text / video title label component for declarative layouts.
//  Configured with tail truncation, flex expansion, and theme token binding.
//

#import <UIKit/UIKit.h>
#import "../Base/NativeThemeSystem.h"

NS_ASSUME_NONNULL_BEGIN

@interface NativeTextLabel : UIView

/** Underlying UILabel */
@property (nonatomic, strong, readonly) UILabel *label;

/** Displayed text */
@property (nonatomic, copy, nullable) NSString *text;

/** Font size in points (default: 15.0) */
@property (nonatomic, assign) CGFloat fontSize;

/** Font weight (default: UIFontWeightSemibold) */
@property (nonatomic, assign) UIFontWeight fontWeight;

/** Maximum line count (default: 1) */
@property (nonatomic, assign) NSInteger maxLines;

/** Whether ControlLayer should bind this label to the dynamic video title prop (default: NO) */
@property (nonatomic, assign) BOOL isDynamicTitle;

/** Applies design tokens from NativeThemeSystem */
- (void)applyThemeTokens:(NativeThemeSystem *)theme;

@end

NS_ASSUME_NONNULL_END
