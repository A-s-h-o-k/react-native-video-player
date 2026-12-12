//
//  NativeScrubber.h
//  Player
//
//  Universal timeline scrubber component extending NativeBaseControl.
//  Inherits universal hit-box expansion, theme tokens, and auto-hide scrub immunity.
//

#import "NativeBaseControl.h"

NS_ASSUME_NONNULL_BEGIN

@class NativeScrubber;

typedef void (^NativeScrubberStateBlock)(NativeScrubber *scrubber);
typedef void (^NativeScrubberTimeBlock)(NativeScrubber *scrubber, NSTimeInterval timeSeconds);

@interface NativeScrubber : NativeBaseControl

/** Current playback progress ratio (0.0 to 1.0) */
@property (nonatomic, assign) CGFloat progress;

/** Current buffered progress ratio (0.0 to 1.0) */
@property (nonatomic, assign) CGFloat bufferProgress;

/** Total media duration in seconds */
@property (nonatomic, assign) NSTimeInterval duration;

/** Current elapsed time computed from progress * duration */
@property (nonatomic, assign, readonly) NSTimeInterval currentTime;

/** Whether user is actively dragging the scrubber thumb */
@property (nonatomic, assign, readonly) BOOL isScrubbing;

/** Visual height of the track line (default: 3.0pt) */
@property (nonatomic, assign) CGFloat trackHeight;

/** Diameter of the circular thumb notch (default: 12.0pt) */
@property (nonatomic, assign) CGFloat thumbDiameter;

/** 3-Phase Scrub Engine Callbacks */
@property (nonatomic, copy, nullable) NativeScrubberStateBlock onScrubStart;
@property (nonatomic, copy, nullable) NativeScrubberTimeBlock onScrubUpdate;
@property (nonatomic, copy, nullable) NativeScrubberTimeBlock onScrubEnd;

/** Underlying UIKit slider (iOS) */
#if !TARGET_OS_TV
@property (nonatomic, strong, readonly) UISlider *slider;
#else
@property (nonatomic, strong, readonly) UIProgressView *tvProgressView;
#endif

/** Underlying UIKit buffer progress view */
@property (nonatomic, strong, readonly) UIProgressView *bufferProgressView;

/** Sets progress with optional animation */
- (void)setProgress:(CGFloat)progress animated:(BOOL)animated;

/** Sets buffer progress with optional animation */
- (void)setBufferProgress:(CGFloat)bufferProgress animated:(BOOL)animated;

/** Sets custom thumb image */
- (void)setCustomThumbImage:(nullable UIImage *)thumbImage;

/** Loads thumb image from asset name, file path, or remote URL */
- (void)setThumbFromSource:(nullable NSString *)source;

@end

NS_ASSUME_NONNULL_END
