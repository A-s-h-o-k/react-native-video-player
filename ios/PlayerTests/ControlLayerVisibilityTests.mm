//
//  ControlLayerVisibilityTests.mm
//  PlayerTests
//

#import <XCTest/XCTest.h>
#import "Layers/ControlLayer/ControlLayer.h"
#import "Layers/ControlLayer/ControlLayerState.h"
#import "Layers/ControlLayer/SettingsMenuCoordinator.h"
#import "Controls/NativeButton.h"
#import "Controls/NativeScrubber.h"

@interface ControlLayerVisibilityTests : XCTestCase
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) ControlLayer *controlLayer;
@end

@implementation ControlLayerVisibilityTests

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

- (void)testInitialVisibilityAndShowHideLifecycle {
  XCTAssertTrue(self.controlLayer.isControlsVisible);
  XCTAssertFalse(self.controlLayer.controlsContainerView.hidden);

  [self.controlLayer hideControlsAnimated:NO];
  XCTAssertFalse(self.controlLayer.isControlsVisible);
  XCTAssertTrue(self.controlLayer.controlsContainerView.hidden);

  [self.controlLayer showControlsAnimated:NO];
  XCTAssertTrue(self.controlLayer.isControlsVisible);
  XCTAssertFalse(self.controlLayer.controlsContainerView.hidden);
}

- (void)testControlsAllowedBlocksManualShowWhenFalse {
  [self.controlLayer setControlsAllowed:NO];
  XCTAssertFalse(self.controlLayer.isControlsVisible);
  XCTAssertTrue(self.controlLayer.hidden);

  [self.controlLayer showControlsAnimated:NO];
  XCTAssertFalse(self.controlLayer.isControlsVisible, @"showControlsAnimated must be blocked while controlsAllowed is NO");

  [self.controlLayer setControlsAllowed:YES];
  XCTAssertFalse(self.controlLayer.hidden);
  XCTAssertTrue(self.controlLayer.isControlsVisible);
}

- (void)testImmunitiesPauseScrubMenuAndCaptionsAutoHide {
  [self.controlLayer setAutoHideTimeoutMs:150];
  self.controlLayer.playing = YES;
  [self.controlLayer resetAutoHideTimer];
  XCTAssertTrue(self.controlLayer.isControlsVisible);

  // Wait beyond 150ms -> controls should auto-hide while playing
  [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.30]];
  XCTAssertFalse(self.controlLayer.isControlsVisible, @"Controls must auto-hide after timeout while playing");

  // Pause immunity: paused player keeps controls visible indefinitely
  self.controlLayer.playing = NO;
  [self.controlLayer showControlsAnimated:NO];
  [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.30]];
  XCTAssertTrue(self.controlLayer.isControlsVisible, @"Pause immunity must prevent auto-hide");

  // Scrub immunity flag verification
  NativeScrubber *scrubber = self.controlLayer.activeLayoutResult.scrubbers.firstObject;
  XCTAssertEqual(scrubber.immunityMode, NativeImmunityModeWhileActive);

  // SettingsMenu immunity: open menu holds controls visible even while playing
  self.controlLayer.playing = YES;
  NativeButton *settingsBtn = [self.controlLayer.activeLayoutResult controlForId:@"btn_settings"];
  if (settingsBtn.onTap) {
    settingsBtn.onTap(settingsBtn);
  }
  XCTAssertTrue(self.controlLayer.settingsMenu.isPresented);
  [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.30]];
  XCTAssertTrue(self.controlLayer.isControlsVisible, @"Settings menu immunity must keep controls visible");

  [self.controlLayer.settingsMenu dismissAnimated:NO];

  // Captions tap resets timer instead of holding controls visible forever
  [self.controlLayer showControlsAnimated:NO];
  NativeButton *captionsBtn = [self.controlLayer.activeLayoutResult controlForId:@"btn_captions"];
  if (captionsBtn.onTap) {
    captionsBtn.onTap(captionsBtn);
  }
  [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.30]];
  XCTAssertFalse(self.controlLayer.isControlsVisible, @"Captions toggle must still allow auto-hide after timeout");
}

- (void)testSettingsMenuSpeedFormattingPrecision {
  MenuOverlayView *menu = [[MenuOverlayView alloc] initWithFrame:CGRectMake(0, 0, 400, 300)];
  ControlLayerState *state = [[ControlLayerState alloc] init];
  state.currentPlaybackRate = 1.25f;
  SettingsMenuCoordinator *coord = [[SettingsMenuCoordinator alloc] init];

  [coord presentSettingsMenuInView:self.controlLayer
                      settingsMenu:menu
                             state:state
              onPlaybackRateChange:nil
                onResizeModeChange:nil];
  XCTAssertTrue(menu.isPresented);

  __block BOOL foundExactRateSubtitle = NO;
  void (^__block scanLabels)(UIView *) = ^(UIView *v) {
    if ([v isKindOfClass:[UILabel class]]) {
      NSString *text = ((UILabel *)v).text;
      if ([text isEqualToString:@"1.25x"]) {
        foundExactRateSubtitle = YES;
      }
    }
    for (UIView *sub in v.subviews) {
      scanLabels(sub);
    }
  };
  scanLabels(menu);
  XCTAssertTrue(foundExactRateSubtitle, @"1.25f rate must render as '1.25x' without %.2gx truncation");
}

@end
