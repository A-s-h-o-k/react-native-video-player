//
//  MetadataSubtitlePlaybackTests.mm
//  PlayerTests
//

#import <XCTest/XCTest.h>
#import <MediaPlayer/MediaPlayer.h>
#import "Metadata/MediaMetadataResolver.h"
#import "Subtitles/SubtitleManager.h"
#import "Thumbnail/ThumbnailProvider.h"
#import "MediaSession/MediaSessionManager.h"
#import "PlayerStateCoordinator.hpp"
#include <memory>

class MetadataCoordinatorObserver : public PlayerCore::IPlayerStateObserver {
public:
  int timeUpdates = 0;
  double lastTime = -1.0;

  void onStateChanged(PlayerCore::PlaybackState, PlayerCore::PlaybackState) override {}
  void onTimeUpdated(double currentTime, double) override {
    timeUpdates++;
    lastTime = currentTime;
  }
  void onBufferUpdated(double, double) override {}
  void onMuteChanged(bool, float) override {}
  void onPlaybackRateChanged(float) override {}
  void onError(int, const std::string &) override {}
};

@interface MetadataSubtitlePlaybackTests : XCTestCase
@end

@implementation MetadataSubtitlePlaybackTests

- (void)testMetadataResolverExplicitAndSlugFallback {
  MediaMetadataResolver *resolver = [[MediaMetadataResolver alloc] init];

  MediaMetadataInfo *explicitInfo = [resolver resolveWithExplicitTitle:@"Custom Movie"
                                                            playerItem:nil
                                                                   url:[NSURL URLWithString:@"https://cdn.example.com/big_buck_bunny.mp4"]];
  XCTAssertEqualObjects(explicitInfo.title, @"Custom Movie");

  MediaMetadataInfo *slugInfo = [resolver resolveWithExplicitTitle:nil
                                                        playerItem:nil
                                                               url:[NSURL URLWithString:@"https://cdn.example.com/Big_Buck_Bunny_1080p.mp4"]];
  XCTAssertGreaterThan(slugInfo.title.length, 0);
}

- (void)testMediaSessionUpdateSkipInterval {
  MediaSessionManager *session = [[MediaSessionManager alloc] init];
  [session setupRemoteCommandsWithSkipInterval:10.0];
  MPRemoteCommandCenter *cc = [MPRemoteCommandCenter sharedCommandCenter];
  XCTAssertEqualObjects(cc.skipForwardCommand.preferredIntervals.firstObject, @10.0);

  [session updateSkipInterval:30.0];
  XCTAssertEqualObjects(cc.skipForwardCommand.preferredIntervals.firstObject, @30.0);
  XCTAssertEqualObjects(cc.skipBackwardCommand.preferredIntervals.firstObject, @30.0);
  [session cleanup];
}

- (void)testThumbnailProviderHandlesNilAndEmbeddedArtworkData {
  ThumbnailProvider *provider = [[ThumbnailProvider alloc] init];

  XCTestExpectation *nilExp = [self expectationWithDescription:@"nil-image"];
  [provider loadImageForURL:nil headers:nil completion:^(UIImage * _Nullable image) {
    XCTAssertNil(image);
    [nilExp fulfill];
  }];

  // Generate 2x2 PNG bytes in-memory to exercise embedded artwork decode + cache
  UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(2, 2)];
  UIImage *sampleImg = [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
    [UIColor.redColor setFill];
    [ctx fillRect:CGRectMake(0, 0, 2, 2)];
  }];
  NSData *pngData = UIImagePNGRepresentation(sampleImg);

  XCTestExpectation *artExp = [self expectationWithDescription:@"artwork-decode"];
  [provider loadThumbnailForURL:nil artworkData:pngData headers:nil completion:^(UIImage * _Nullable image) {
    XCTAssertNotNil(image);
    [artExp fulfill];
  }];

  [self waitForExpectations:@[nilExp, artExp] timeout:2.0];
  [provider clearCache];
}

- (void)testCoordinatorSeekVolumeAndLoopParity {
  PlayerCore::PlayerStateCoordinator coordinator;
  auto obs = std::make_shared<MetadataCoordinatorObserver>();
  coordinator.addObserver(obs);

  coordinator.notifyEngineState(PlayerCore::PlaybackState::Loading);
  coordinator.notifyEngineDuration(100.0);
  coordinator.notifyEngineState(PlayerCore::PlaybackState::Ready);
  coordinator.notifyEngineState(PlayerCore::PlaybackState::Paused);

  int countBefore = obs->timeUpdates;
  coordinator.requestSeek(30.0);
  XCTAssertGreaterThan(obs->timeUpdates, countBefore);
  XCTAssertEqualWithAccuracy(obs->lastTime, 30.0, 0.001);

  coordinator.requestLoop(true);
  coordinator.notifyEngineState(PlayerCore::PlaybackState::Playing);
  coordinator.notifyEngineTime(99.8);
  XCTAssertNotEqual(coordinator.getSnapshot().state, PlayerCore::PlaybackState::Ended);
}

@end
