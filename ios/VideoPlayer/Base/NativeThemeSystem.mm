//
//  NativeThemeSystem.mm
//  Player
//
//  Centralized design tokens and theme engine for native video player components.
//

#import "NativeThemeSystem.h"

static UIColor * _Nullable ColorFromHexString(NSString * _Nullable colorString, UIColor * _Nullable fallbackColor) {
  if (!colorString || ![colorString isKindOfClass:[NSString class]]) return fallbackColor;

  NSString *trimmed = [colorString stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
  if (trimmed.length == 0) return fallbackColor;

  NSString *lower = [trimmed lowercaseString];
  if ([lower hasPrefix:@"rgba("] || [lower hasPrefix:@"rgb("]) {
    NSRange openRange = [lower rangeOfString:@"("];
    NSRange closeRange = [lower rangeOfString:@")" options:NSBackwardsSearch];
    if (openRange.location != NSNotFound && closeRange.location != NSNotFound && closeRange.location > openRange.location) {
      NSString *inner = [lower substringWithRange:NSMakeRange(openRange.location + 1, closeRange.location - openRange.location - 1)];
      NSArray<NSString *> *parts = [inner componentsSeparatedByString:@","];
      if (parts.count >= 3) {
        CGFloat r = [[parts[0] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] doubleValue] / 255.0;
        CGFloat g = [[parts[1] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] doubleValue] / 255.0;
        CGFloat b = [[parts[2] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] doubleValue] / 255.0;
        CGFloat a = (parts.count >= 4)
          ? [[parts[3] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] doubleValue]
          : 1.0;
        return [UIColor colorWithRed:fmax(0.0, fmin(1.0, r))
                               green:fmax(0.0, fmin(1.0, g))
                                blue:fmax(0.0, fmin(1.0, b))
                               alpha:fmax(0.0, fmin(1.0, a))];
      }
    }
    return fallbackColor;
  }

  NSString *cleanString = [trimmed stringByReplacingOccurrencesOfString:@"#" withString:@""];
  if (cleanString.length == 3) {
    unichar c0 = [cleanString characterAtIndex:0];
    unichar c1 = [cleanString characterAtIndex:1];
    unichar c2 = [cleanString characterAtIndex:2];
    cleanString = [NSString stringWithFormat:@"%C%C%C%C%C%C", c0, c0, c1, c1, c2, c2];
  }

  unsigned int rgbValue = 0;
  NSScanner *scanner = [NSScanner scannerWithString:cleanString];
  if (![scanner scanHexInt:&rgbValue] || ![scanner isAtEnd]) return fallbackColor;

  if (cleanString.length == 6) {
    return [UIColor colorWithRed:((rgbValue & 0xFF0000) >> 16) / 255.0
                           green:((rgbValue & 0x00FF00) >> 8) / 255.0
                            blue:(rgbValue & 0x0000FF) / 255.0
                           alpha:1.0];
  } else if (cleanString.length == 8) {
    return [UIColor colorWithRed:((rgbValue & 0xFF000000) >> 24) / 255.0
                           green:((rgbValue & 0x00FF0000) >> 16) / 255.0
                            blue:((rgbValue & 0x0000FF00) >> 8) / 255.0
                           alpha:(rgbValue & 0x000000FF) / 255.0];
  }
  return fallbackColor;
}

@implementation NativeThemeSystem

+ (nullable UIColor *)colorFromString:(nullable NSString *)colorString
                             fallback:(nullable UIColor *)fallbackColor {
  return ColorFromHexString(colorString, fallbackColor);
}

+ (instancetype)sharedTheme {
  static NativeThemeSystem *instance = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    instance = [[NativeThemeSystem alloc] init];
  });
  return instance;
}

- (instancetype)init {
  self = [super init];
  if (self) {
    [self resetToDefaults];
  }
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone {
  NativeThemeSystem *copy = [[[self class] allocWithZone:zone] init];
  copy.accentColor = self.accentColor;
  copy.trackColor = self.trackColor;
  copy.bufferColor = self.bufferColor;
  copy.controlBackgroundColor = self.controlBackgroundColor;
  copy.textColor = self.textColor;
  copy.secondaryTextColor = self.secondaryTextColor;
  copy.cornerRadius = self.cornerRadius;
  copy.pressScale = self.pressScale;
  copy.focusScale = self.focusScale;
  copy.minimumTouchTarget = self.minimumTouchTarget;
  return copy;
}

- (instancetype)copyTheme {
  return [self copy];
}

- (void)resetToDefaults {
  self.accentColor = [UIColor colorWithRed:229.0/255.0 green:9.0/255.0 blue:20.0/255.0 alpha:1.0]; // Netflix Red #E50914
  self.trackColor = [UIColor colorWithWhite:1.0 alpha:0.25];
  self.bufferColor = [UIColor colorWithWhite:1.0 alpha:0.45];
  self.controlBackgroundColor = [UIColor colorWithWhite:0.0 alpha:0.55];
  self.textColor = [UIColor whiteColor];
  self.secondaryTextColor = [UIColor colorWithWhite:1.0 alpha:0.7];
  self.cornerRadius = 8.0;
  self.pressScale = 0.92;
  self.focusScale = 1.15;
  self.minimumTouchTarget = CGSizeMake(44.0, 44.0);
}

- (void)updateFromDictionary:(NSDictionary *)dictionary {
  if (!dictionary || ![dictionary isKindOfClass:[NSDictionary class]]) return;
  
  NSDictionary *themeDict = dictionary[@"theme"] ?: dictionary;
  
  if (themeDict[@"accentColor"]) {
    self.accentColor = ColorFromHexString(themeDict[@"accentColor"], self.accentColor);
  }
  if (themeDict[@"trackColor"]) {
    self.trackColor = ColorFromHexString(themeDict[@"trackColor"], self.trackColor);
  }
  if (themeDict[@"bufferColor"]) {
    self.bufferColor = ColorFromHexString(themeDict[@"bufferColor"], self.bufferColor);
  }
  if (themeDict[@"controlBackgroundColor"]) {
    self.controlBackgroundColor = ColorFromHexString(themeDict[@"controlBackgroundColor"], self.controlBackgroundColor);
  }
  if (themeDict[@"textColor"]) {
    self.textColor = ColorFromHexString(themeDict[@"textColor"], self.textColor);
  }
  if (themeDict[@"secondaryTextColor"]) {
    self.secondaryTextColor = ColorFromHexString(themeDict[@"secondaryTextColor"], self.secondaryTextColor);
  }
  if (themeDict[@"cornerRadius"]) {
    self.cornerRadius = [themeDict[@"cornerRadius"] doubleValue];
  }
  if (themeDict[@"pressScale"]) {
    self.pressScale = [themeDict[@"pressScale"] doubleValue];
  }
  if (themeDict[@"focusScale"]) {
    self.focusScale = [themeDict[@"focusScale"] doubleValue];
  }
}

@end
