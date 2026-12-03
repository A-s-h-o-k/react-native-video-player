//
//  NativeLayoutInflater.mm
//  Player
//
//  Universal Native Layout Engine for inflating declarative JSON schemas into
//  pure native view hierarchies on iOS with zero JSX overlay overhead.
//

#import "NativeLayoutInflater.h"

@interface NativeLayoutResult ()
@property (nonatomic, strong, readwrite) UIView *rootView;
@property (nonatomic, strong, readwrite) NSDictionary<NSString *, UIView *> *controlsById;
@property (nonatomic, strong, readwrite) NSArray<NativeButton *> *buttons;
@property (nonatomic, strong, readwrite) NSArray<NativeScrubber *> *scrubbers;
@property (nonatomic, strong, readwrite) NSArray<NativeTimeLabel *> *timeLabels;
@end

@implementation NativeLayoutResult

- (instancetype)initWithRootView:(UIView *)rootView
                    controlsById:(NSDictionary<NSString *, UIView *> *)controlsById
                         buttons:(NSArray<NativeButton *> *)buttons
                       scrubbers:(NSArray<NativeScrubber *> *)scrubbers
                      timeLabels:(NSArray<NativeTimeLabel *> *)timeLabels {
  self = [super init];
  if (self) {
    _rootView = rootView;
    _controlsById = [controlsById copy];
    _buttons = [buttons copy];
    _scrubbers = [scrubbers copy];
    _timeLabels = [timeLabels copy];
  }
  return self;
}

- (nullable __kindof UIView *)controlForId:(NSString *)identifier {
  if (!identifier || identifier.length == 0) return nil;
  return self.controlsById[identifier];
}

@end

@implementation NativeLayoutInflater

+ (nullable NativeLayoutResult *)inflateLayoutFromDictionary:(NSDictionary *)json
                                              actionHandler:(nullable NativeLayoutActionHandler)actionHandler {
  if (!json || ![json isKindOfClass:[NSDictionary class]]) {
    NSLog(@"[NativeLayoutInflater] Error: Provided JSON is not a valid dictionary");
    return nil;
  }

  // 1. Ingest Design Tokens into NativeThemeSystem
  NSDictionary *themeDict = json[@"theme"];
  if ([themeDict isKindOfClass:[NSDictionary class]]) {
    [[NativeThemeSystem sharedTheme] updateFromDictionary:themeDict];
  }

  // 2. Identify Root Node
  NSDictionary *rootNode = json[@"root"];
  if (!rootNode || ![rootNode isKindOfClass:[NSDictionary class]]) {
    rootNode = json;
  }

  // 3. Traversal registries
  NSMutableDictionary<NSString *, UIView *> *controlsById = [NSMutableDictionary dictionary];
  NSMutableArray<NativeButton *> *buttons = [NSMutableArray array];
  NSMutableArray<NativeScrubber *> *scrubbers = [NSMutableArray array];
  NSMutableArray<NativeTimeLabel *> *timeLabels = [NSMutableArray array];

  UIView *rootView = [self inflateNode:rootNode
                          controlsById:controlsById
                               buttons:buttons
                             scrubbers:scrubbers
                            timeLabels:timeLabels
                         actionHandler:actionHandler];

  if (!rootView) {
    NSLog(@"[NativeLayoutInflater] Error: Failed to inflate root view node");
    return nil;
  }

  return [[NativeLayoutResult alloc] initWithRootView:rootView
                                         controlsById:controlsById
                                              buttons:buttons
                                            scrubbers:scrubbers
                                           timeLabels:timeLabels];
}

+ (nullable NativeLayoutResult *)inflateLayoutFromJSONString:(NSString *)jsonString
                                              actionHandler:(nullable NativeLayoutActionHandler)actionHandler {
  if (!jsonString || jsonString.length == 0) return nil;
  NSData *data = [jsonString dataUsingEncoding:NSUTF8StringEncoding];
  if (!data) return nil;

  NSError *error = nil;
  NSDictionary *dict = [NSJSONSerialization JSONObjectWithData:data options:0 error:&error];
  if (error || ![dict isKindOfClass:[NSDictionary class]]) {
    NSLog(@"[NativeLayoutInflater] Error parsing JSON string: %@", error.localizedDescription);
    return nil;
  }

  return [self inflateLayoutFromDictionary:dict actionHandler:actionHandler];
}

+ (nullable NativeLayoutResult *)inflateLayoutFromBundleFile:(NSString *)fileName
                                              actionHandler:(nullable NativeLayoutActionHandler)actionHandler {
  NSString *resourceName = [fileName stringByDeletingPathExtension];
  NSString *extension = [fileName pathExtension];
  if (extension.length == 0) {
    extension = @"json";
  }

  NSString *path = [[NSBundle mainBundle] pathForResource:resourceName ofType:extension];
  if (!path) {
    path = [[NSBundle bundleForClass:[self class]] pathForResource:resourceName ofType:extension];
  }
  if (!path) {
    path = [[[NSBundle mainBundle] bundlePath] stringByAppendingPathComponent:fileName];
  }

  if (!path || ![[NSFileManager defaultManager] fileExistsAtPath:path]) {
    NSLog(@"[NativeLayoutInflater] Warning: Could not locate bundle file %@", fileName);
    return nil;
  }

  NSData *data = [NSData dataWithContentsOfFile:path];
  if (!data) return nil;

  NSError *error = nil;
  NSDictionary *dict = [NSJSONSerialization JSONObjectWithData:data options:0 error:&error];
  if (error || ![dict isKindOfClass:[NSDictionary class]]) {
    NSLog(@"[NativeLayoutInflater] Error parsing JSON file %@: %@", fileName, error.localizedDescription);
    return nil;
  }

  return [self inflateLayoutFromDictionary:dict actionHandler:actionHandler];
}

#pragma mark - Recursive Node Inflater

+ (nullable UIView *)inflateNode:(NSDictionary *)node
                    controlsById:(NSMutableDictionary<NSString *, UIView *> *)controlsById
                         buttons:(NSMutableArray<NativeButton *> *)buttons
                       scrubbers:(NSMutableArray<NativeScrubber *> *)scrubbers
                      timeLabels:(NSMutableArray<NativeTimeLabel *> *)timeLabels
                   actionHandler:(nullable NativeLayoutActionHandler)actionHandler {
  if (![node isKindOfClass:[NSDictionary class]]) return nil;

  NSString *type = [node[@"type"] lowercaseString];
  NSString *nodeId = node[@"id"];
  NSDictionary *style = [node[@"style"] isKindOfClass:[NSDictionary class]] ? node[@"style"] : @{};
  UIView *createdView = nil;

  if ([type isEqualToString:@"column"]) {
    NativeColumn *column = [[NativeColumn alloc] init];

    // Padding
    id padding = style[@"padding"];
    if ([padding isKindOfClass:[NSArray class]] && [padding count] == 4) {
      CGFloat top = [padding[0] doubleValue];
      CGFloat right = [padding[1] doubleValue];
      CGFloat bottom = [padding[2] doubleValue];
      CGFloat left = [padding[3] doubleValue];
      [column setPaddingInsets:UIEdgeInsetsMake(top, left, bottom, right)];
    } else if ([padding isKindOfClass:[NSNumber class]]) {
      CGFloat p = [padding doubleValue];
      [column setPaddingInsets:UIEdgeInsetsMake(p, p, p, p)];
    }

    // Spacing
    if (style[@"spacing"]) {
      column.spacing = [style[@"spacing"] doubleValue];
    }

    // Alignment
    NSString *align = [style[@"alignment"] lowercaseString];
    if ([align isEqualToString:@"center"]) {
      column.alignment = UIStackViewAlignmentCenter;
    } else if ([align isEqualToString:@"leading"]) {
      column.alignment = UIStackViewAlignmentLeading;
    } else if ([align isEqualToString:@"trailing"]) {
      column.alignment = UIStackViewAlignmentTrailing;
    } else {
      column.alignment = UIStackViewAlignmentFill;
    }

    // Children
    NSArray *children = node[@"children"];
    if ([children isKindOfClass:[NSArray class]]) {
      for (NSDictionary *childDict in children) {
        if ([childDict isKindOfClass:[NSDictionary class]]) {
          UIView *childView = [self inflateNode:childDict
                                   controlsById:controlsById
                                        buttons:buttons
                                      scrubbers:scrubbers
                                     timeLabels:timeLabels
                                  actionHandler:actionHandler];
          if (childView) {
            [column addArrangedSubview:childView];
          }
        }
      }
    }
    createdView = column;
  }
  else if ([type isEqualToString:@"row"]) {
    NativeRow *row = [[NativeRow alloc] init];

    // Padding
    id padding = style[@"padding"];
    if ([padding isKindOfClass:[NSArray class]] && [padding count] == 4) {
      CGFloat top = [padding[0] doubleValue];
      CGFloat right = [padding[1] doubleValue];
      CGFloat bottom = [padding[2] doubleValue];
      CGFloat left = [padding[3] doubleValue];
      [row setPaddingInsets:UIEdgeInsetsMake(top, left, bottom, right)];
    } else if ([padding isKindOfClass:[NSNumber class]]) {
      CGFloat p = [padding doubleValue];
      [row setPaddingInsets:UIEdgeInsetsMake(p, p, p, p)];
    }

    // Spacing
    if (style[@"spacing"]) {
      row.spacing = [style[@"spacing"] doubleValue];
    }

    // Alignment
    NSString *align = [style[@"alignment"] lowercaseString];
    if ([align isEqualToString:@"center"]) {
      row.alignment = UIStackViewAlignmentCenter;
    } else if ([align isEqualToString:@"top"]) {
      row.alignment = UIStackViewAlignmentTop;
    } else if ([align isEqualToString:@"bottom"]) {
      row.alignment = UIStackViewAlignmentBottom;
    } else {
      row.alignment = UIStackViewAlignmentFill;
    }

    // Children
    NSArray *children = node[@"children"];
    if ([children isKindOfClass:[NSArray class]]) {
      for (NSDictionary *childDict in children) {
        if ([childDict isKindOfClass:[NSDictionary class]]) {
          UIView *childView = [self inflateNode:childDict
                                   controlsById:controlsById
                                        buttons:buttons
                                      scrubbers:scrubbers
                                     timeLabels:timeLabels
                                  actionHandler:actionHandler];
          if (childView) {
            [row addArrangedSubview:childView];
          }
        }
      }
    }
    createdView = row;
  }
  else if ([type isEqualToString:@"center_cluster"]) {
    NativeCenterCluster *cluster = [[NativeCenterCluster alloc] init];

    // Spacing
    if (style[@"spacing"]) {
      cluster.spacing = [style[@"spacing"] doubleValue];
    }

    // Children
    NSArray *children = node[@"children"];
    if ([children isKindOfClass:[NSArray class]]) {
      for (NSDictionary *childDict in children) {
        if ([childDict isKindOfClass:[NSDictionary class]]) {
          UIView *childView = [self inflateNode:childDict
                                   controlsById:controlsById
                                        buttons:buttons
                                      scrubbers:scrubbers
                                     timeLabels:timeLabels
                                  actionHandler:actionHandler];
          if (childView) {
            [cluster addArrangedSubview:childView];
          }
        }
      }
    }
    createdView = cluster;
  }
  else if ([type isEqualToString:@"spacer"]) {
    NativeSpacer *spacer = [[NativeSpacer alloc] init];
    createdView = spacer;
  }
  else if ([type isEqualToString:@"button"]) {
    // Sizing
    NSString *sizeStr = [node[@"size"] lowercaseString];
    NativeButtonSize btnSize = NativeButtonSizeMedium;
    if ([sizeStr isEqualToString:@"small"]) {
      btnSize = NativeButtonSizeSmall;
    } else if ([sizeStr isEqualToString:@"large"]) {
      btnSize = NativeButtonSizeLarge;
    } else if ([sizeStr isEqualToString:@"custom"]) {
      btnSize = NativeButtonSizeCustom;
    }

    // Styling
    NSString *styleStr = [node[@"style"] lowercaseString];
    NativeButtonStyle btnStyle = NativeButtonStyleTranslucentCircle;
    if ([styleStr isEqualToString:@"clear"]) {
      btnStyle = NativeButtonStyleClear;
    } else if ([styleStr isEqualToString:@"solid"]) {
      btnStyle = NativeButtonStyleSolid;
    }

    NativeButton *button = [[NativeButton alloc] initWithSize:btnSize style:btnStyle];

    if (btnSize == NativeButtonSizeCustom && node[@"customDimension"]) {
      button.customDimension = [node[@"customDimension"] doubleValue];
    }

    // Icon
    NSString *icon = node[@"icon"];
    NSString *fallback = node[@"fallbackIcon"] ?: icon ?: @"play.fill";
    CGFloat ptSize = (btnSize == NativeButtonSizeLarge) ? 36.0 : (btnSize == NativeButtonSizeSmall ? 18.0 : 24.0);
    if (node[@"iconSize"]) {
      ptSize = [node[@"iconSize"] doubleValue];
    }
    [button setIconSource:icon fallbackSystemIcon:fallback pointSize:ptSize weight:UIImageSymbolWeightRegular];

    // Badge
    if (node[@"badge"]) {
      [button setBadgeText:node[@"badge"]];
    }

    // Accessibility
    NSDictionary *a11y = node[@"accessibility"];
    if ([a11y isKindOfClass:[NSDictionary class]]) {
      [button configureAccessibilityWithLabel:a11y[@"label"] hint:a11y[@"hint"]];
    }

    // Action Dispatch
    NSString *action = node[@"action"];
    button.actionIdentifier = action;
    if (actionHandler && action && action.length > 0) {
      NSString *capturedAction = [action copy];
      NSString *capturedId = [nodeId copy] ?: @"";
      button.onTap = ^(NativeBaseControl *control) {
        actionHandler(capturedAction, @{ @"id": capturedId });
      };
    }

    [buttons addObject:button];
    createdView = button;
  }
  else if ([type isEqualToString:@"scrubber"]) {
    NativeScrubber *scrubber = [[NativeScrubber alloc] init];
    if (node[@"trackHeight"]) {
      scrubber.trackHeight = [node[@"trackHeight"] doubleValue];
    }
    if (node[@"thumbDiameter"]) {
      scrubber.thumbDiameter = [node[@"thumbDiameter"] doubleValue];
    }

    [scrubbers addObject:scrubber];
    createdView = scrubber;
  }
  else if ([type isEqualToString:@"time_label"]) {
    NSString *modeStr = [node[@"mode"] lowercaseString];
    NativeTimeLabelMode mode = NativeTimeLabelModeElapsed;
    if ([modeStr isEqualToString:@"duration"]) {
      mode = NativeTimeLabelModeDuration;
    } else if ([modeStr isEqualToString:@"remaining"]) {
      mode = NativeTimeLabelModeRemaining;
    } else if ([modeStr isEqualToString:@"combined"]) {
      mode = NativeTimeLabelModeCombined;
    } else if ([modeStr isEqualToString:@"live"]) {
      mode = NativeTimeLabelModeLive;
    }

    NativeTimeLabel *timeLabel = [[NativeTimeLabel alloc] initWithMode:mode];

    if (node[@"tapToToggle"]) {
      timeLabel.tapToToggle = [node[@"tapToToggle"] boolValue];
    }
    if (node[@"fontSize"]) {
      timeLabel.fontSize = [node[@"fontSize"] doubleValue];
    }

    [timeLabels addObject:timeLabel];
    createdView = timeLabel;
  }

  // Registry indexing by id
  if (createdView && nodeId && [nodeId isKindOfClass:[NSString class]] && nodeId.length > 0) {
    controlsById[nodeId] = createdView;
  }

  return createdView;
}

@end
