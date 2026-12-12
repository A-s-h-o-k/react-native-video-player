//
//  NativeLayoutInflater.mm
//  PlayerTests
//
//  Test-only declarative JSON layout inflater.
//

#import "NativeLayoutInflater.h"

static void ApplyContainerPaddingAndCardStyle(UIView *view, NSDictionary *style) {
  if (![style isKindOfClass:[NSDictionary class]]) return;

  id padding = style[@"padding"];
  UIEdgeInsets insets = UIEdgeInsetsZero;
  BOOL hasPadding = NO;
  if ([padding isKindOfClass:[NSArray class]] && [padding count] == 4) {
    insets = UIEdgeInsetsMake([padding[0] doubleValue], [padding[3] doubleValue], [padding[2] doubleValue], [padding[1] doubleValue]);
    hasPadding = YES;
  } else if ([padding isKindOfClass:[NSNumber class]]) {
    CGFloat p = [padding doubleValue];
    insets = UIEdgeInsetsMake(p, p, p, p);
    hasPadding = YES;
  }
  if (hasPadding && [view respondsToSelector:@selector(setPaddingInsets:)]) {
    [(id)view setPaddingInsets:insets];
  }

  UIColor *bg = [NativeThemeSystem colorFromString:style[@"backgroundColor"] fallback:nil];
  CGFloat radius = [style[@"cornerRadius"] isKindOfClass:[NSNumber class]] ? [style[@"cornerRadius"] doubleValue] : 0.0;
  UIColor *borderColor = [NativeThemeSystem colorFromString:style[@"borderColor"] fallback:nil];
  CGFloat borderWidth = [style[@"borderWidth"] isKindOfClass:[NSNumber class]] ? [style[@"borderWidth"] doubleValue] : 0.0;
  if ((bg || radius > 0.0 || (borderColor && borderWidth > 0.0)) &&
      [view respondsToSelector:@selector(setContainerBackgroundColor:cornerRadius:borderColor:borderWidth:)]) {
    [(id)view setContainerBackgroundColor:bg cornerRadius:radius borderColor:borderColor borderWidth:borderWidth];
  }
}

@implementation NativeLayoutInflater

+ (nullable NativeLayoutResult *)inflateLayoutFromDictionary:(NSDictionary *)json
                                              actionHandler:(nullable NativeLayoutActionHandler)actionHandler {
  if (!json || ![json isKindOfClass:[NSDictionary class]]) {
    NSLog(@"[NativeLayoutInflater] Error: Provided JSON is not a valid dictionary");
    return nil;
  }

  NativeThemeSystem *localTheme = [[NativeThemeSystem sharedTheme] copyTheme];
  NSDictionary *themeDict = json[@"theme"];
  if ([themeDict isKindOfClass:[NSDictionary class]]) {
    [localTheme updateFromDictionary:themeDict];
  }

  NSDictionary *rootNode = json[@"root"];
  if (!rootNode || ![rootNode isKindOfClass:[NSDictionary class]]) {
    rootNode = json;
  }

  NSMutableDictionary<NSString *, UIView *> *controlsById = [NSMutableDictionary dictionary];
  NSMutableArray<NativeButton *> *buttons = [NSMutableArray array];
  NSMutableArray<NativeScrubber *> *scrubbers = [NSMutableArray array];
  NSMutableArray<NativeTimeLabel *> *timeLabels = [NSMutableArray array];
  NSMutableArray<NativeTextLabel *> *textLabels = [NSMutableArray array];

  UIView *rootView = [self inflateNode:rootNode
                          controlsById:controlsById
                               buttons:buttons
                             scrubbers:scrubbers
                            timeLabels:timeLabels
                            textLabels:textLabels
                         actionHandler:actionHandler];

  if (!rootView) {
    NSLog(@"[NativeLayoutInflater] Error: Failed to inflate root view node");
    return nil;
  }

  for (NativeButton *btn in buttons) {
    [btn applyThemeTokens:localTheme];
  }
  for (NativeScrubber *scrubber in scrubbers) {
    [scrubber applyThemeTokens:localTheme];
  }
  for (NativeTimeLabel *label in timeLabels) {
    [label applyThemeTokens:localTheme];
  }
  for (NativeTextLabel *label in textLabels) {
    [label applyThemeTokens:localTheme];
  }

  NativeLayoutResult *result = [[NativeLayoutResult alloc] initWithRootView:rootView
                                                               controlsById:controlsById
                                                                    buttons:buttons
                                                            buttonsByAction:[NativeLayoutResult groupButtonsByAction:buttons]
                                                                  scrubbers:scrubbers
                                                                 timeLabels:timeLabels
                                                                 textLabels:textLabels];
  result.theme = localTheme;
  return result;
}

+ (NSDictionary<NSString *, NSArray<NativeButton *> *> *)groupButtonsByAction:(NSArray<NativeButton *> *)buttons {
  return [NativeLayoutResult groupButtonsByAction:buttons];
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
                      textLabels:(NSMutableArray<NativeTextLabel *> *)textLabels
                   actionHandler:(nullable NativeLayoutActionHandler)actionHandler {
  if (![node isKindOfClass:[NSDictionary class]]) return nil;

  NSString *type = [node[@"type"] lowercaseString];
  NSString *nodeId = node[@"id"];
  NSDictionary *style = [node[@"style"] isKindOfClass:[NSDictionary class]] ? node[@"style"] : @{};
  UIView *createdView = nil;

  if ([type isEqualToString:@"column"]) {
    NativeColumn *column = [[NativeColumn alloc] init];
    ApplyContainerPaddingAndCardStyle(column, style);

    if (style[@"spacing"]) {
      column.spacing = [style[@"spacing"] doubleValue];
    }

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

    NSArray *children = node[@"children"];
    if ([children isKindOfClass:[NSArray class]]) {
      for (NSDictionary *childDict in children) {
        if ([childDict isKindOfClass:[NSDictionary class]]) {
          UIView *childView = [self inflateNode:childDict
                                   controlsById:controlsById
                                        buttons:buttons
                                      scrubbers:scrubbers
                                     timeLabels:timeLabels
                                     textLabels:textLabels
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
    ApplyContainerPaddingAndCardStyle(row, style);

    if (style[@"spacing"]) {
      row.spacing = [style[@"spacing"] doubleValue];
    }

    NSString *align = [style[@"alignment"] lowercaseString];
    if ([align isEqualToString:@"center"]) {
      row.alignment = UIStackViewAlignmentCenter;
    } else if ([align isEqualToString:@"top"]) {
      row.alignment = UIStackViewAlignmentTop;
    } else if ([align isEqualToString:@"bottom"]) {
      row.alignment = UIStackViewAlignmentBottom;
    } else if ([align isEqualToString:@"fill"]) {
      row.alignment = UIStackViewAlignmentFill;
    } else {
      row.alignment = UIStackViewAlignmentCenter;
    }

    NSArray *children = node[@"children"];
    if ([children isKindOfClass:[NSArray class]]) {
      for (NSDictionary *childDict in children) {
        if ([childDict isKindOfClass:[NSDictionary class]]) {
          UIView *childView = [self inflateNode:childDict
                                   controlsById:controlsById
                                        buttons:buttons
                                      scrubbers:scrubbers
                                     timeLabels:timeLabels
                                     textLabels:textLabels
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
    ApplyContainerPaddingAndCardStyle(cluster, style);

    if (style[@"spacing"]) {
      cluster.spacing = [style[@"spacing"] doubleValue];
    }

    NSArray *children = node[@"children"];
    if ([children isKindOfClass:[NSArray class]]) {
      for (NSDictionary *childDict in children) {
        if ([childDict isKindOfClass:[NSDictionary class]]) {
          UIView *childView = [self inflateNode:childDict
                                   controlsById:controlsById
                                        buttons:buttons
                                      scrubbers:scrubbers
                                     timeLabels:timeLabels
                                     textLabels:textLabels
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
    NSString *sizeStr = [node[@"size"] lowercaseString];
    NativeButtonSize btnSize = NativeButtonSizeMedium;
    if ([sizeStr isEqualToString:@"small"]) {
      btnSize = NativeButtonSizeSmall;
    } else if ([sizeStr isEqualToString:@"large"]) {
      btnSize = NativeButtonSizeLarge;
    } else if ([sizeStr isEqualToString:@"custom"]) {
      btnSize = NativeButtonSizeCustom;
    }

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

    NSString *icon = node[@"icon"];
    NSString *fallback = node[@"fallbackIcon"] ?: icon ?: @"play.fill";
    CGFloat ptSize = (btnSize == NativeButtonSizeLarge) ? 32.0 : (btnSize == NativeButtonSizeSmall ? 16.0 : 22.0);
    if (node[@"iconSize"]) {
      ptSize = [node[@"iconSize"] doubleValue];
    }
    UIImageSymbolWeight symWeight = (btnSize == NativeButtonSizeLarge) ? UIImageSymbolWeightBold : UIImageSymbolWeightSemibold;
    [button setIconSource:icon fallbackSystemIcon:fallback pointSize:ptSize weight:symWeight];

    if (node[@"badge"]) {
      [button setBadgeText:node[@"badge"]];
    }

    NSDictionary *a11y = node[@"accessibility"];
    if ([a11y isKindOfClass:[NSDictionary class]]) {
      [button configureAccessibilityWithLabel:a11y[@"label"] hint:a11y[@"hint"]];
    }

    NSString *action = node[@"action"];
    button.controlIdentifier = ([nodeId isKindOfClass:[NSString class]] && nodeId.length > 0) ? nodeId : nil;
    button.actionIdentifier = action;
    if (actionHandler && action && action.length > 0) {
      NSString *capturedAction = [action copy];
      NSString *capturedId = [nodeId copy] ?: @"";
      button.onTap = ^(NativeBaseControl *control) {
        (void)control;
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
  else if ([type isEqualToString:@"title"] || [type isEqualToString:@"text"]) {
    NativeTextLabel *textLabel = [[NativeTextLabel alloc] init];
    textLabel.isDynamicTitle = [type isEqualToString:@"title"];
    NSString *initialText = [node[@"text"] isKindOfClass:[NSString class]]
      ? node[@"text"]
      : ([node[@"title"] isKindOfClass:[NSString class]] ? node[@"title"] : nil);
    if (initialText) {
      textLabel.text = initialText;
    }
    if (node[@"fontSize"]) {
      textLabel.fontSize = [node[@"fontSize"] doubleValue];
    }
    if (node[@"maxLines"]) {
      textLabel.maxLines = [node[@"maxLines"] integerValue];
    }
    [textLabels addObject:textLabel];
    createdView = textLabel;
  }

  if (createdView && nodeId && [nodeId isKindOfClass:[NSString class]] && nodeId.length > 0) {
    controlsById[nodeId] = createdView;
  }

  return createdView;
}

@end
