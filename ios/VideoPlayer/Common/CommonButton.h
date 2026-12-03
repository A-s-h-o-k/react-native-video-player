//
//  CommonButton.h
//  Player
//
//  Universal button component extending NativeButton.
//  Backed by NativeBaseControl and NativeThemeSystem for zero-duplication styling.
//

#import <UIKit/UIKit.h>
#import "../Controls/NativeButton.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, CommonButtonSize) {
  CommonButtonSizeSmall = NativeButtonSizeSmall,
  CommonButtonSizeMedium = NativeButtonSizeMedium,
  CommonButtonSizeLarge = NativeButtonSizeLarge,
  CommonButtonSizeCustom = NativeButtonSizeCustom
};

typedef NS_ENUM(NSInteger, CommonButtonStyle) {
  CommonButtonStyleTranslucentCircle = NativeButtonStyleTranslucentCircle,
  CommonButtonStyleClear = NativeButtonStyleClear,
  CommonButtonStyleSolid = NativeButtonStyleSolid
};

@interface CommonButton : NativeButton

/** Block-based tap callback */
@property (nonatomic, copy, nullable) void (^onTap)(CommonButton *button);

/** Designated Initializer with preset size and style */
- (instancetype)initWithSize:(CommonButtonSize)size style:(CommonButtonStyle)style;

/** Direct image setter helper */
- (void)setImage:(nullable UIImage *)image forState:(UIControlState)state;

@end

NS_ASSUME_NONNULL_END
