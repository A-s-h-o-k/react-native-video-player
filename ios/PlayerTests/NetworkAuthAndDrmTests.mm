//
//  NetworkAuthAndDrmTests.mm
//  PlayerTests
//

#import <XCTest/XCTest.h>
#import "Network/NetworkAuthManager.h"
#import "Core/AVPlayerAdapter.h"
#import "PlayerStateCoordinator.hpp"
#include <memory>
#include <string>

@interface MockNetworkDrmDelegate : NSObject <NetworkAuthManagerDelegate>
@property (nonatomic, strong, nullable) NSError *lastError;
@end

@implementation MockNetworkDrmDelegate
- (void)networkAuthManagerDidEncounterDrmError:(NSError *)error {
  self.lastError = error;
}
@end

class CoordinatorErrorObserver : public PlayerCore::IPlayerStateObserver {
public:
  int lastErrorCode = 0;
  std::string lastErrorMessage;
  int errorCount = 0;

  void onStateChanged(PlayerCore::PlaybackState, PlayerCore::PlaybackState) override {}
  void onTimeUpdated(double, double) override {}
  void onBufferUpdated(double, double) override {}
  void onMuteChanged(bool, float) override {}
  void onPlaybackRateChanged(float) override {}
  void onError(int errorCode, const std::string &message) override {
    lastErrorCode = errorCode;
    lastErrorMessage = message;
    errorCount++;
  }
};

@interface NetworkAuthAndDrmTests : XCTestCase
@end

@implementation NetworkAuthAndDrmTests

- (void)testNonHttpsFairPlayLicenseUrlTriggersDrmErrorDelegate {
  NetworkAuthManager *manager = [[NetworkAuthManager alloc] init];
  MockNetworkDrmDelegate *delegate = [[MockNetworkDrmDelegate alloc] init];
  manager.delegate = delegate;

  [manager configureWithHeaders:@{ @"Authorization": @"Bearer token" }
                      drmConfig:@{ @"type": @"fairplay", @"licenseServerUrl": @"http://insecure.example.com/ckc" }];

  XCTAssertNotNil(delegate.lastError, @"Non-HTTPS FairPlay URL must notify delegate");
  XCTAssertEqual(delegate.lastError.code, 2002);
  XCTAssertNil(manager.drmLicenseServerUrl);

  // Clearing DRM config resets state cleanly
  [manager configureWithHeaders:nil drmConfig:nil];
  XCTAssertNil(manager.headers);
  XCTAssertNil(manager.drmLicenseServerUrl);
  XCTAssertNil(manager.drmCertificateUrl);
}

- (void)testAVPlayerAdapterWiresNetworkAuthDelegateToCoordinator {
  auto coordinator = std::make_unique<PlayerCore::PlayerStateCoordinator>();
  auto observer = std::make_shared<CoordinatorErrorObserver>();
  coordinator->addObserver(observer);

  AVPlayerAdapter *adapter = [[AVPlayerAdapter alloc] initWithCoordinator:coordinator.get()];
  XCTAssertTrue(adapter.networkAuthManager.delegate == (id<NetworkAuthManagerDelegate>)adapter,
                @"AVPlayerAdapter must wire NetworkAuthManagerDelegate so DRM errors reach coordinator");

  [adapter configureHeaders:nil drmConfig:@{ @"type": @"fairplay", @"licenseUrl": @"http://bad-drm.local/key" }];
  [adapter loadURL:[NSURL URLWithString:@"https://example.com/stream.m3u8"]];

  XCTAssertEqual(observer->errorCount, 1);
  XCTAssertEqual(observer->lastErrorCode, 2002);
  XCTAssertEqual(coordinator->getSnapshot().state, PlayerCore::PlaybackState::Error);

  [adapter cleanup];
}

@end
