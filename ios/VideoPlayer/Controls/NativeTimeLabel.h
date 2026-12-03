//
//  NativeTimeLabel.h
//  Player
//
//  Universal zero-jitter timecode label extending NativeBaseControl.
//  Inherits universal hit-box expansion, theme tokens, and auto-hide hooks.
//

#import "NativeBaseControl.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, NativeTimeLabelMode) {
  NativeTimeLabelModeElapsed,   // "01:23"
  NativeTimeLabelModeDuration,  // "12:45"
  NativeTimeLabelModeRemaining, // "-04:15"
  NativeTimeLabelModeCombined,  // "01:23 / 12:45"
  NativeTimeLabelModeLive       // "● LIVE"
};

@interface NativeTimeLabel : NativeBaseControl

/** Time display mode (default: NativeTimeLabelModeElapsed) */
@property (nonatomic, assign) NativeTimeLabelMode mode;

/** Current playhead time in seconds */
@property (nonatomic, assign) NSTimeInterval currentTime;

/** Total media duration in seconds */
@property (nonatomic, assign) NSTimeInterval duration;

/** Whether tapping toggles between Elapsed and Remaining (default: NO) */
@property (nonatomic, assign) BOOL tapToToggle;

/** Font size (default: 12.0pt) */
@property (nonatomic, assign) CGFloat fontSize;

/** Font weight (default: UIFontWeightMedium) */
@property (nonatomic, assign) UIFontWeight fontWeight;

/** Internal text label */
@property (nonatomic, strong, readonly) UILabel *label;

/** Designated Initializer with mode */
- (instancetype)initWithMode:(NativeTimeLabelMode)mode;

/** High-speed update method */
- (void)updateTime:(NSTimeInterval)current duration:(NSTimeInterval)duration;

@end

NS_ASSUME_NONNULL_END
