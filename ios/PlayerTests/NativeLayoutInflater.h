//
//  NativeLayoutInflater.h
//  PlayerTests
//
//  Test-only declarative JSON layout inflater verifying schema inflation and theme isolation.
//  Production builds execute AOT-compiled GeneratedPlayerLayout backed by NativeLayoutResult.
//

#import <UIKit/UIKit.h>
#import "Controls/NativeLayoutResult.h"

NS_ASSUME_NONNULL_BEGIN

typedef void (^NativeLayoutActionHandler)(NSString *action, NSDictionary * _Nullable params);

@interface NativeLayoutInflater : NSObject

+ (nullable NativeLayoutResult *)inflateLayoutFromDictionary:(NSDictionary *)json
                                              actionHandler:(nullable NativeLayoutActionHandler)actionHandler;

+ (nullable NativeLayoutResult *)inflateLayoutFromJSONString:(NSString *)jsonString
                                              actionHandler:(nullable NativeLayoutActionHandler)actionHandler;

+ (nullable NativeLayoutResult *)inflateLayoutFromBundleFile:(NSString *)fileName
                                              actionHandler:(nullable NativeLayoutActionHandler)actionHandler;

+ (NSDictionary<NSString *, NSArray<NativeButton *> *> *)groupButtonsByAction:(NSArray<NativeButton *> *)buttons;

@end

NS_ASSUME_NONNULL_END
