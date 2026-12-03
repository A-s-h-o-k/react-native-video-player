//
//  NativeLayoutInflater.h
//  Player
//
//  Universal Native Layout Engine for inflating declarative JSON schemas into
//  pure native view hierarchies on iOS with zero JSX overlay overhead.
//

#import <UIKit/UIKit.h>
#import "NativeButton.h"
#import "NativeScrubber.h"
#import "NativeTimeLabel.h"
#import "NativeContainers.h"
#import "NativeThemeSystem.h"

NS_ASSUME_NONNULL_BEGIN

/**
 * Result object returned after declarative layout inflation.
 * Contains the top-level view tree and typed, fast O(1) indexed lookups
 * for controls, buttons, scrubbers, and time labels.
 */
@interface NativeLayoutResult : NSObject

/** Root native view container (typically NativeColumn or NativeRow) */
@property (nonatomic, strong, readonly) UIView *rootView;

/** Fast O(1) identifier-to-view registry */
@property (nonatomic, strong, readonly) NSDictionary<NSString *, UIView *> *controlsById;

/** All buttons instantiated in the layout tree */
@property (nonatomic, strong, readonly) NSArray<NativeButton *> *buttons;

/** All scrubbers instantiated in the layout tree */
@property (nonatomic, strong, readonly) NSArray<NativeScrubber *> *scrubbers;

/** All time labels instantiated in the layout tree */
@property (nonatomic, strong, readonly) NSArray<NativeTimeLabel *> *timeLabels;

- (instancetype)initWithRootView:(UIView *)rootView
                    controlsById:(NSDictionary<NSString *, UIView *> *)controlsById
                         buttons:(NSArray<NativeButton *> *)buttons
                       scrubbers:(NSArray<NativeScrubber *> *)scrubbers
                      timeLabels:(NSArray<NativeTimeLabel *> *)timeLabels NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

/** Fast O(1) lookup helper by control identifier */
- (nullable __kindof UIView *)controlForId:(NSString *)identifier;

@end

typedef void (^NativeLayoutActionHandler)(NSString *action, NSDictionary * _Nullable params);

/**
 * Declarative layout inflater converting JSON layout specifications into
 * 100% native view hierarchies.
 */
@interface NativeLayoutInflater : NSObject

/**
 * Inflates a layout hierarchy from a parsed JSON dictionary.
 * Ingests design tokens into NativeThemeSystem, instantiates native components,
 * and attaches action dispatch handlers.
 */
+ (nullable NativeLayoutResult *)inflateLayoutFromDictionary:(NSDictionary *)json
                                              actionHandler:(nullable NativeLayoutActionHandler)actionHandler;

/**
 * Inflates a layout hierarchy from a raw JSON string.
 */
+ (nullable NativeLayoutResult *)inflateLayoutFromJSONString:(NSString *)jsonString
                                              actionHandler:(nullable NativeLayoutActionHandler)actionHandler;

/**
 * Inflates a layout hierarchy from a bundled JSON resource file.
 */
+ (nullable NativeLayoutResult *)inflateLayoutFromBundleFile:(NSString *)fileName
                                              actionHandler:(nullable NativeLayoutActionHandler)actionHandler;

@end

NS_ASSUME_NONNULL_END
