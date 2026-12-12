//
//  ControlLayerAlignmentTests.mm
//  PlayerTests
//

#import <XCTest/XCTest.h>
#import "Layers/ControlLayer/ControlLayer.h"
#import "Layers/ControlLayer/ControlLayerState.h"
#import "NativeLayoutInflater.h"
#import "Controls/NativeContainers.h"
#import "Controls/NativeButton.h"
#import "Controls/NativeScrubber.h"
#import "Controls/NativeTextLabel.h"
#import "Base/NativeThemeSystem.h"

@interface ControlLayerAlignmentTests : XCTestCase
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) ControlLayer *controlLayer;
@end

@implementation ControlLayerAlignmentTests

- (void)setUp {
  [super setUp];
  self.window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 844, 390)];
  self.controlLayer = [[ControlLayer alloc] initWithFrame:self.window.bounds];
  [self.window addSubview:self.controlLayer];
  [self.controlLayer layoutIfNeeded];
}

- (void)tearDown {
  [self.controlLayer removeFromSuperview];
  self.controlLayer = nil;
  self.window = nil;
  [super tearDown];
}

- (void)testDefaultTemplateHierarchyAndPositioningInvariance {
  NativeLayoutResult *result = self.controlLayer.defaultLayoutResult;
  XCTAssertNotNil(result, @"Default template must be mounted on init");

  NativeColumn *rootCol = [result controlForId:@"root_column"];
  XCTAssertNotNil(rootCol);
  XCTAssertEqualWithAccuracy(rootCol.spacing, 8.0, 0.01);

  NativeRow *topBar = [result controlForId:@"top_bar"];
  XCTAssertNotNil(topBar);
  XCTAssertEqualWithAccuracy(topBar.spacing, 12.0, 0.01);
  XCTAssertNotNil([result controlForId:@"btn_back"]);
  XCTAssertNotNil([result controlForId:@"video_title"]);
  XCTAssertNotNil([result controlForId:@"btn_captions"]);
  XCTAssertNotNil([result controlForId:@"btn_settings"]);

  NativeCenterCluster *center = [result controlForId:@"center_controls"];
  XCTAssertNotNil(center);
  XCTAssertEqualWithAccuracy(center.spacing, 32.0, 0.01);
  XCTAssertNotNil([result controlForId:@"btn_rewind"]);
  XCTAssertNotNil([result controlForId:@"btn_play_pause"]);
  XCTAssertNotNil([result controlForId:@"btn_forward"]);

  NativeRow *bottomBar = [result controlForId:@"bottom_bar"];
  XCTAssertNotNil(bottomBar);
  XCTAssertNotNil([result controlForId:@"label_current_time"]);
  XCTAssertNotNil([result controlForId:@"timeline_scrubber"]);
  XCTAssertNotNil([result controlForId:@"label_duration"]);
  XCTAssertNotNil([result controlForId:@"btn_fullscreen"]);
}

- (void)testRuntimeInflaterDefaultsAndThemeIsolation {
  UIColor *globalAccentBefore = [NativeThemeSystem sharedTheme].accentColor;

  NSDictionary *schema = @{
    @"theme": @{ @"accentColor": @"#00FFAA" },
    @"root": @{
      @"type": @"row",
      @"id": @"custom_row",
      @"children": @[
        @{ @"type": @"button", @"id": @"btn_play", @"action": @"player:togglePlay", @"size": @"medium" },
        @{ @"type": @"scrubber", @"id": @"custom_scrubber", @"trackHeight": @6.0, @"thumbDiameter": @20.0 }
      ]
    }
  };

  NativeLayoutResult *inflated = [NativeLayoutInflater inflateLayoutFromDictionary:schema actionHandler:nil];
  XCTAssertNotNil(inflated);
  XCTAssertTrue([[NativeThemeSystem sharedTheme].accentColor isEqual:globalAccentBefore],
                @"Runtime JSON inflation must not mutate global NativeThemeSystem.sharedTheme");

  NativeRow *row = [inflated controlForId:@"custom_row"];
  XCTAssertEqual(row.alignment, UIStackViewAlignmentCenter, @"Default row alignment must be Center");

  NativeScrubber *scrubber = [inflated controlForId:@"custom_scrubber"];
  XCTAssertNotNil(scrubber);
  XCTAssertEqualWithAccuracy(scrubber.trackHeight, 6.0, 0.01);
  XCTAssertEqualWithAccuracy(scrubber.thumbDiameter, 20.0, 0.01);
#if !TARGET_OS_TV
  CGRect trackRect = [scrubber.slider trackRectForBounds:CGRectMake(0, 0, 200, 32)];
  XCTAssertEqualWithAccuracy(trackRect.size.height, 6.0, 0.01);
  [scrubber setThumbFromSource:nil];
  XCTAssertNotNil([scrubber.slider thumbImageForState:UIControlStateNormal]);
#endif
}

- (void)testMultiPlayerThemeIsolationAndColorReset {
  ControlLayer *secondLayer = [[ControlLayer alloc] initWithFrame:CGRectMake(0, 0, 400, 300)];
  NativeScrubber *secondScrubber = secondLayer.activeLayoutResult.scrubbers.firstObject;
  NativeScrubber *firstScrubber = self.controlLayer.activeLayoutResult.scrubbers.firstObject;
#if !TARGET_OS_TV
  UIColor *baselineTint = secondScrubber.slider.minimumTrackTintColor;

  [self.controlLayer setAccentColorHex:@"#1122EE"];
  XCTAssertEqualObjects(secondScrubber.slider.minimumTrackTintColor, baselineTint,
                        @"Changing accentColor on one ControlLayer must not leak into another player");
  XCTAssertNotEqualObjects(firstScrubber.slider.minimumTrackTintColor, baselineTint);

  [self.controlLayer setAccentColorHex:nil];
  XCTAssertEqualObjects(firstScrubber.slider.minimumTrackTintColor, baselineTint);
#endif
}

@end
