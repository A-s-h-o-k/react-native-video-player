//
//  NativeThemeSystem.mm
//  Player
//
//  Centralized design tokens and theme engine for native video player components.
//

#import "NativeThemeSystem.h"

static UIColor *ColorFromHexString(NSString *hexString, UIColor *fallbackColor) {
  if (!hexString || ![hexString isKindOfClass:[NSString class]]) return fallbackColor;
  
  NSString *cleanString = [hexString stringByReplacingOccurrencesOfString:@"#" withString:@""];
  cleanString = [cleanString stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
  
  unsigned int rgbValue = 0;
  NSScanner *scanner = [NSScanner scannerWithString:cleanString];
  if (![scanner scanHexInt:&rgbValue]) return fallbackColor;
  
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
