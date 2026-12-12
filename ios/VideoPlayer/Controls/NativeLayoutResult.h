//
//  NativeLayoutResult.h
//  Player
//
//  Lightweight layout result container produced by build-time AOT GeneratedPlayerLayout.
//  Contains the top-level view tree and O(1) indexed control lookups.
//

#import <UIKit/UIKit.h>
#import "NativeButton.h"
#import "NativeScrubber.h"
#import "NativeTimeLabel.h"
#import "NativeTextLabel.h"
#import "NativeContainers.h"
#import "NativeThemeSystem.h"

NS_ASSUME_NONNULL_BEGIN

/**
 * Result object returned by declarative or AOT layout instantiation.
 * Contains the top-level view tree and indexed O(1) lookups for controls and actions.
 */
@interface NativeLayoutResult : NSObject

/** Root native view container (typically NativeColumn or NativeRow) */
@property (nonatomic, strong, readonly) UIView *rootView;

/** Fast O(1) identifier-to-view registry */
@property (nonatomic, strong, readonly) NSDictionary<NSString *, UIView *> *controlsById;

/** All buttons instantiated in the layout tree */
@property (nonatomic, strong, readonly) NSArray<NativeButton *> *buttons;

/** O(1) lookup mapping actionIdentifier -> matching NativeButton list */
@property (nonatomic, strong, readonly) NSDictionary<NSString *, NSArray<NativeButton *> *> *buttonsByAction;

/** All scrubbers instantiated in the layout tree */
@property (nonatomic, strong, readonly) NSArray<NativeScrubber *> *scrubbers;

/** All time labels instantiated in the layout tree */
@property (nonatomic, strong, readonly) NSArray<NativeTimeLabel *> *timeLabels;

/** All text / title labels instantiated in the layout tree */
@property (nonatomic, strong, readonly) NSArray<NativeTextLabel *> *textLabels;

/** Isolated theme tokens used by this layout */
@property (nonatomic, strong) NativeThemeSystem *theme;

- (instancetype)initWithRootView:(UIView *)rootView
                    controlsById:(NSDictionary<NSString *, UIView *> *)controlsById
                         buttons:(NSArray<NativeButton *> *)buttons
                 buttonsByAction:(NSDictionary<NSString *, NSArray<NativeButton *> *> *)buttonsByAction
                       scrubbers:(NSArray<NativeScrubber *> *)scrubbers
                      timeLabels:(NSArray<NativeTimeLabel *> *)timeLabels
                      textLabels:(NSArray<NativeTextLabel *> *)textLabels NS_DESIGNATED_INITIALIZER;

- (instancetype)initWithRootView:(UIView *)rootView
                    controlsById:(NSDictionary<NSString *, UIView *> *)controlsById
                         buttons:(NSArray<NativeButton *> *)buttons
                       scrubbers:(NSArray<NativeScrubber *> *)scrubbers
                      timeLabels:(NSArray<NativeTimeLabel *> *)timeLabels
                      textLabels:(NSArray<NativeTextLabel *> *)textLabels;

- (instancetype)initWithRootView:(UIView *)rootView
                    controlsById:(NSDictionary<NSString *, UIView *> *)controlsById
                         buttons:(NSArray<NativeButton *> *)buttons
                       scrubbers:(NSArray<NativeScrubber *> *)scrubbers
                      timeLabels:(NSArray<NativeTimeLabel *> *)timeLabels;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

/** Groups a flat button array into an O(1) actionIdentifier -> buttons lookup dictionary */
+ (NSDictionary<NSString *, NSArray<NativeButton *> *> *)groupButtonsByAction:(NSArray<NativeButton *> *)buttons;

/** Fast O(1) lookup helper by control identifier */
- (nullable __kindof UIView *)controlForId:(NSString *)identifier;

/** Fast O(1) lookup helper returning all buttons bound to a given actionIdentifier */
- (NSArray<NativeButton *> *)buttonsForAction:(NSString *)action;

@end

NS_ASSUME_NONNULL_END
