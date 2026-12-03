//
//  MenuOverlayView.h
//  Player
//
//  Created for Reusable Video Player Menu Subsystem.
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface MenuItem : NSObject

@property (nonatomic, copy) NSString *itemId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy, nullable) NSString *subtitle;
@property (nonatomic, copy, nullable) NSString *iconName;
@property (nonatomic, assign) BOOL isSelected;
@property (nonatomic, strong, nullable) NSArray<MenuItem *> *subItems;
@property (nonatomic, copy, nullable) void (^onSelect)(MenuItem *item);

- (instancetype)initWithId:(NSString *)itemId
                     title:(NSString *)title
                  subtitle:(nullable NSString *)subtitle
                  iconName:(nullable NSString *)iconName
                isSelected:(BOOL)isSelected
                  subItems:(nullable NSArray<MenuItem *> *)subItems
                  onSelect:(nullable void (^)(MenuItem *item))onSelect;

@end

@class MenuOverlayView;

@protocol MenuOverlayViewDelegate <NSObject>
@optional
- (void)menuOverlayView:(MenuOverlayView *)menuView didSelectItem:(MenuItem *)item;
- (void)menuOverlayViewDidDismiss:(MenuOverlayView *)menuView;
@end

@interface MenuOverlayView : UIView

@property (nonatomic, weak, nullable) id<MenuOverlayViewDelegate> delegate;
@property (nonatomic, strong) UIColor *accentColor;
@property (nonatomic, assign, readonly) BOOL isPresented;

- (void)showInView:(UIView *)parentView withItems:(NSArray<MenuItem *> *)items title:(NSString *)title;
- (void)dismissAnimated:(BOOL)animated;

@end

NS_ASSUME_NONNULL_END

