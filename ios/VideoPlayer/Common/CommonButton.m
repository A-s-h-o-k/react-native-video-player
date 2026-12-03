//
//  CommonButton.m
//  Player
//
//  Universal button component extending NativeButton.
//  Backed by NativeBaseControl and NativeThemeSystem for zero-duplication styling.
//

#import "CommonButton.h"

@implementation CommonButton

@synthesize onTap = _onTap;

- (instancetype)initWithSize:(CommonButtonSize)size style:(CommonButtonStyle)style {
  self = [super initWithSize:(NativeButtonSize)size style:(NativeButtonStyle)style];
  if (self) {
    [self setupTapBridging];
  }
  return self;
}

- (instancetype)initWithFrame:(CGRect)frame {
  self = [super initWithFrame:frame];
  if (self) {
    [self setupTapBridging];
  }
  return self;
}

- (nullable instancetype)initWithCoder:(NSCoder *)coder {
  self = [super initWithCoder:coder];
  if (self) {
    [self setupTapBridging];
  }
  return self;
}

- (void)setupTapBridging {
  __weak CommonButton *weakSelf = self;
  super.onTap = ^(__kindof NativeBaseControl * _Nonnull control) {
    CommonButton *strongSelf = weakSelf;
    if (strongSelf && strongSelf.onTap) {
      strongSelf.onTap(strongSelf);
    }
  };
}

- (void)setOnTap:(void (^)(CommonButton * _Nonnull))onTap {
  _onTap = [onTap copy];
  if (onTap) {
    __weak CommonButton *weakSelf = self;
    super.onTap = ^(__kindof NativeBaseControl * _Nonnull control) {
      CommonButton *strongSelf = weakSelf;
      if (strongSelf && strongSelf.onTap) {
        strongSelf.onTap(strongSelf);
      }
    };
  } else {
    super.onTap = nil;
  }
}

- (void)setImage:(nullable UIImage *)image forState:(UIControlState)state {
  self.iconImageView.image = image;
  if (image) {
    self.badgeLabel.hidden = YES;
  }
}

@end
