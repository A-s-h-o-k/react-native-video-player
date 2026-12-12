//
//  NativeLayoutResult.mm
//  Player
//
//  Lightweight layout result container backed by AOT GeneratedPlayerLayout.
//

#import "NativeLayoutResult.h"

@interface NativeLayoutResult ()
@property (nonatomic, strong, readwrite) UIView *rootView;
@property (nonatomic, strong, readwrite) NSDictionary<NSString *, UIView *> *controlsById;
@property (nonatomic, strong, readwrite) NSArray<NativeButton *> *buttons;
@property (nonatomic, strong, readwrite) NSDictionary<NSString *, NSArray<NativeButton *> *> *buttonsByAction;
@property (nonatomic, strong, readwrite) NSArray<NativeScrubber *> *scrubbers;
@property (nonatomic, strong, readwrite) NSArray<NativeTimeLabel *> *timeLabels;
@property (nonatomic, strong, readwrite) NSArray<NativeTextLabel *> *textLabels;
@end

@implementation NativeLayoutResult

+ (NSDictionary<NSString *, NSArray<NativeButton *> *> *)groupButtonsByAction:(NSArray<NativeButton *> *)buttons {
  NSMutableDictionary<NSString *, NSMutableArray<NativeButton *> *> *grouped = [NSMutableDictionary dictionary];
  for (NativeButton *btn in buttons) {
    if (btn.actionIdentifier.length > 0) {
      NSMutableArray<NativeButton *> *list = grouped[btn.actionIdentifier];
      if (!list) {
        list = [NSMutableArray array];
        grouped[btn.actionIdentifier] = list;
      }
      [list addObject:btn];
    }
  }
  NSMutableDictionary<NSString *, NSArray<NativeButton *> *> *immutable = [NSMutableDictionary dictionaryWithCapacity:grouped.count];
  [grouped enumerateKeysAndObjectsUsingBlock:^(NSString *key, NSMutableArray<NativeButton *> *val, BOOL *stop) {
    (void)stop;
    immutable[key] = [val copy];
  }];
  return [immutable copy];
}

- (instancetype)initWithRootView:(UIView *)rootView
                    controlsById:(NSDictionary<NSString *, UIView *> *)controlsById
                         buttons:(NSArray<NativeButton *> *)buttons
                       scrubbers:(NSArray<NativeScrubber *> *)scrubbers
                      timeLabels:(NSArray<NativeTimeLabel *> *)timeLabels {
  return [self initWithRootView:rootView
                   controlsById:controlsById
                        buttons:buttons
                buttonsByAction:[NativeLayoutResult groupButtonsByAction:buttons]
                      scrubbers:scrubbers
                     timeLabels:timeLabels
                     textLabels:@[]];
}

- (instancetype)initWithRootView:(UIView *)rootView
                    controlsById:(NSDictionary<NSString *, UIView *> *)controlsById
                         buttons:(NSArray<NativeButton *> *)buttons
                       scrubbers:(NSArray<NativeScrubber *> *)scrubbers
                      timeLabels:(NSArray<NativeTimeLabel *> *)timeLabels
                      textLabels:(NSArray<NativeTextLabel *> *)textLabels {
  return [self initWithRootView:rootView
                   controlsById:controlsById
                        buttons:buttons
                buttonsByAction:[NativeLayoutResult groupButtonsByAction:buttons]
                      scrubbers:scrubbers
                     timeLabels:timeLabels
                     textLabels:textLabels];
}

- (instancetype)initWithRootView:(UIView *)rootView
                    controlsById:(NSDictionary<NSString *, UIView *> *)controlsById
                         buttons:(NSArray<NativeButton *> *)buttons
                 buttonsByAction:(NSDictionary<NSString *, NSArray<NativeButton *> *> *)buttonsByAction
                       scrubbers:(NSArray<NativeScrubber *> *)scrubbers
                      timeLabels:(NSArray<NativeTimeLabel *> *)timeLabels
                      textLabels:(NSArray<NativeTextLabel *> *)textLabels {
  self = [super init];
  if (self) {
    _rootView = rootView;
    _controlsById = [controlsById copy];
    _buttons = [buttons copy];
    _buttonsByAction = [buttonsByAction copy];
    _scrubbers = [scrubbers copy];
    _timeLabels = [timeLabels copy];
    _textLabels = [textLabels copy];
    _theme = [[NativeThemeSystem sharedTheme] copyTheme];
  }
  return self;
}

- (nullable __kindof UIView *)controlForId:(NSString *)identifier {
  if (!identifier || identifier.length == 0) return nil;
  return self.controlsById[identifier];
}

- (NSArray<NativeButton *> *)buttonsForAction:(NSString *)action {
  if (!action || action.length == 0) return @[];
  return self.buttonsByAction[action] ?: @[];
}

@end
