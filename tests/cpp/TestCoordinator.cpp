//
//  TestCoordinator.cpp
//  Player
//
//  Deterministic unit tests for PlayerStateCoordinator C++ Core under AddressSanitizer.
//

#include "PlayerStateCoordinator.hpp"
#include <iostream>
#include <cassert>
#include <cmath>
#include <thread>
#include <vector>

using namespace PlayerCore;

class MockEngineBridge : public IPlaybackEngineBridge {
public:
    int playCallCount = 0;
    int pauseCallCount = 0;
    int seekCallCount = 0;
    double lastSeekSeconds = -1.0;
    float lastPlaybackRate = 1.0f;
    float lastVolume = 1.0f;
    bool lastMuted = false;

    void executePlay() override { playCallCount++; }
    void executePause() override { pauseCallCount++; }
    void executeSeek(double seconds) override {
        seekCallCount++;
        lastSeekSeconds = seconds;
    }
    void executePlaybackRate(float rate) override { lastPlaybackRate = rate; }
    void executeVolume(float volume) override { lastVolume = volume; }
    void executeMute(bool muted) override { lastMuted = muted; }
};

class MockObserver : public IPlayerStateObserver {
public:
    int stateChangeCount = 0;
    PlaybackState lastNewState = PlaybackState::Idle;
    PlaybackState lastOldState = PlaybackState::Idle;
    double lastCurrentTime = 0.0;
    double lastDuration = 0.0;
    double lastBufferedTime = 0.0;
    int timeUpdateCount = 0;
    int errorCount = 0;

    void onStateChanged(PlaybackState newState, PlaybackState oldState) override {
        stateChangeCount++;
        lastNewState = newState;
        lastOldState = oldState;
    }
    void onTimeUpdated(double currentTime, double duration) override {
        lastCurrentTime = currentTime;
        lastDuration = duration;
        timeUpdateCount++;
    }
    void onBufferUpdated(double bufferedTime, double /*percentage*/) override {
        lastBufferedTime = bufferedTime;
    }
    void onMuteChanged(bool /*isMuted*/, float /*volume*/) override {}
    void onPlaybackRateChanged(float /*rate*/) override {}
    void onError(int /*errorCode*/, const std::string& /*message*/) override {
        errorCount++;
    }
};

static void testInitialStateAndTransitions() {
    std::cout << "[Test 1] Deterministic State Machine Transitions..." << std::endl;
    PlayerStateCoordinator coordinator;
    auto snapshot = coordinator.getSnapshot();
    assert(snapshot.state == PlaybackState::Idle);
    assert(snapshot.currentTime == 0.0);
    assert(snapshot.duration == 0.0);

    auto observer = std::make_shared<MockObserver>();
    coordinator.addObserver(observer);

    // Idle -> Loading
    coordinator.notifyEngineState(PlaybackState::Loading);
    assert(coordinator.getSnapshot().state == PlaybackState::Loading);
    assert(observer->lastNewState == PlaybackState::Loading);
    assert(observer->lastOldState == PlaybackState::Idle);

    // Loading -> Ready
    coordinator.notifyEngineDuration(120.0);
    coordinator.notifyEngineState(PlaybackState::Ready);
    assert(coordinator.getSnapshot().state == PlaybackState::Ready);
    assert(coordinator.getSnapshot().duration == 120.0);

    // Ready -> Playing
    coordinator.notifyEngineState(PlaybackState::Playing);
    assert(coordinator.getSnapshot().state == PlaybackState::Playing);

    // Playing -> Paused
    coordinator.notifyEngineState(PlaybackState::Paused);
    assert(coordinator.getSnapshot().state == PlaybackState::Paused);

    // Reset
    coordinator.requestReset();
    assert(coordinator.getSnapshot().state == PlaybackState::Idle);
    assert(coordinator.getSnapshot().currentTime == 0.0);
    std::cout << "  ✓ State transitions verified." << std::endl;
}

static void testEngineBridgeCommands() {
    std::cout << "[Test 2] Engine Bridge Command Dispatch..." << std::endl;
    PlayerStateCoordinator coordinator;
    auto bridge = std::make_shared<MockEngineBridge>();
    coordinator.setEngineBridge(bridge);

    coordinator.requestPlay();
    assert(bridge->playCallCount == 1);

    coordinator.requestPause();
    assert(bridge->pauseCallCount == 1);

    coordinator.requestSeek(45.5);
    assert(bridge->seekCallCount == 1);
    assert(std::fabs(bridge->lastSeekSeconds - 45.5) < 0.001);

    coordinator.requestPlaybackRate(1.5f);
    assert(std::fabs(bridge->lastPlaybackRate - 1.5f) < 0.001);

    coordinator.requestVolume(0.8f);
    assert(std::fabs(bridge->lastVolume - 0.8f) < 0.001);

    coordinator.requestMute(true);
    assert(bridge->lastMuted == true);
    std::cout << "  ✓ Engine bridge dispatch verified." << std::endl;
}

static void testThreePhaseScrubbingLifecycle() {
    std::cout << "[Test 3] 3-Phase Scrubbing Lifecycle & Pause Immunity..." << std::endl;
    PlayerStateCoordinator coordinator;
    auto bridge = std::make_shared<MockEngineBridge>();
    coordinator.setEngineBridge(bridge);

    // Transition properly: Idle -> Loading -> Ready -> Playing
    coordinator.notifyEngineState(PlaybackState::Loading);
    coordinator.notifyEngineDuration(200.0);
    coordinator.notifyEngineState(PlaybackState::Ready);
    coordinator.notifyEngineState(PlaybackState::Playing);
    assert(coordinator.getSnapshot().state == PlaybackState::Playing);

    // Scenario A: Scrubbing while Playing -> Should restore Playing on endScrubbing
    coordinator.startScrubbing();
    assert(coordinator.getSnapshot().isScrubbing == true);

    coordinator.scrubTo(75.0);
    assert(coordinator.getSnapshot().currentTime == 75.0);

    coordinator.endScrubbing(80.0);
    assert(coordinator.getSnapshot().isScrubbing == false);
    assert(coordinator.getSnapshot().currentTime == 80.0);
    assert(bridge->seekCallCount == 1);
    assert(std::fabs(bridge->lastSeekSeconds - 80.0) < 0.001);
    assert(bridge->playCallCount == 1); // Restored playback!

    // Scenario B: Scrubbing while Paused -> Should remain Paused on endScrubbing
    coordinator.notifyEngineState(PlaybackState::Paused);
    assert(coordinator.getSnapshot().state == PlaybackState::Paused);
    int playCallsBefore = bridge->playCallCount;

    coordinator.startScrubbing();
    coordinator.scrubTo(110.0);
    coordinator.endScrubbing(110.0);
    assert(coordinator.getSnapshot().isScrubbing == false);
    assert(bridge->playCallCount == playCallsBefore); // Did NOT resume, respected paused state!

    // Scenario C: Clamping bounds [-50, 99999]
    coordinator.startScrubbing();
    coordinator.scrubTo(-50.0);
    assert(coordinator.getSnapshot().currentTime == 0.0); // Clamped to 0
    coordinator.scrubTo(5000.0);
    assert(coordinator.getSnapshot().currentTime == 200.0); // Clamped to duration
    coordinator.endScrubbing(200.0);

    std::cout << "  ✓ 3-Phase scrub and state preservation verified." << std::endl;
}

static void testObserverAutoPruning() {
    std::cout << "[Test 4] Observer Bus Auto-Pruning (Zero Dangling Pointers)..." << std::endl;
    PlayerStateCoordinator coordinator;

    auto obs1 = std::make_shared<MockObserver>();
    // addObserver sends initial state snapshot (count = 1)
    coordinator.addObserver(obs1);
    assert(obs1->stateChangeCount == 1);

    {
        auto obs2 = std::make_shared<MockObserver>();
        coordinator.addObserver(obs2);
        assert(obs2->stateChangeCount == 1);

        coordinator.notifyEngineState(PlaybackState::Loading);
        assert(obs1->stateChangeCount == 2);
        assert(obs2->stateChangeCount == 2);
        // obs2 goes out of scope and is deallocated here
    }

    // Next notification should auto-prune obs2 safely without crashing or leaking memory
    coordinator.notifyEngineState(PlaybackState::Ready);
    assert(obs1->stateChangeCount == 3);
    assert(obs1->lastNewState == PlaybackState::Ready);
    std::cout << "  ✓ Dead observers automatically pruned from weak_ptr bus." << std::endl;
}

static void testConcurrencyThreadSafety() {
    std::cout << "[Test 5] Concurrency & Mutex Thread Safety..." << std::endl;
    PlayerStateCoordinator coordinator;
    coordinator.notifyEngineDuration(1000.0);

    const int threadCount = 8;
    const int iterationsPerThread = 500;
    std::vector<std::thread> threads;

    for (int i = 0; i < threadCount; ++i) {
        threads.emplace_back([&coordinator, i, iterationsPerThread]() {
            for (int j = 0; j < iterationsPerThread; ++j) {
                if (i % 2 == 0) {
                    coordinator.notifyEngineTime(static_cast<double>(j));
                    coordinator.getSnapshot();
                } else {
                    coordinator.requestSeek(static_cast<double>(j % 100));
                    coordinator.getSnapshot();
                }
            }
        });
    }

    for (auto& t : threads) {
        t.join();
    }
    std::cout << "  ✓ 8 concurrent threads executed safely under mutex locking." << std::endl;
}

static void testPausedSeekVolumeClampingAndLoopGuard() {
    std::cout << "[Test 6] Paused Seek Time Notification, Volume Clamping & Loop Guard..." << std::endl;
    PlayerStateCoordinator coordinator;
    auto bridge = std::make_shared<MockEngineBridge>();
    auto obs = std::make_shared<MockObserver>();
    coordinator.setEngineBridge(bridge);
    coordinator.addObserver(obs);

    coordinator.notifyEngineState(PlaybackState::Loading);
    coordinator.notifyEngineDuration(120.0);
    coordinator.notifyEngineState(PlaybackState::Ready);
    coordinator.notifyEngineState(PlaybackState::Paused);

    int timeCountBeforeSeek = obs->timeUpdateCount;
    coordinator.requestSeek(45.0);
    assert(obs->timeUpdateCount > timeCountBeforeSeek);
    assert(std::fabs(obs->lastCurrentTime - 45.0) < 0.001);
    assert(std::fabs(bridge->lastSeekSeconds - 45.0) < 0.001);

    coordinator.requestVolume(1.75f);
    assert(std::fabs(coordinator.getSnapshot().volume - 1.0f) < 0.001f);
    assert(std::fabs(bridge->lastVolume - 1.0f) < 0.001f);
    coordinator.requestVolume(-0.25f);
    assert(std::fabs(coordinator.getSnapshot().volume - 0.0f) < 0.001f);

    coordinator.requestLoop(true);
    assert(coordinator.getSnapshot().isLooping == true);
    coordinator.notifyEngineState(PlaybackState::Playing);
    coordinator.notifyEngineTime(119.8);
    assert(coordinator.getSnapshot().state != PlaybackState::Ended);

    coordinator.requestLoop(false);
    coordinator.notifyEngineTime(119.8);
    assert(coordinator.getSnapshot().state == PlaybackState::Ended);
    std::cout << "  ✓ Paused seek updates, volume bounds, and loop end guard verified." << std::endl;
}

int main() {
    std::cout << "==================================================" << std::endl;
    std::cout << "Running PlayerStateCoordinator C++ ASan Test Suite" << std::endl;
    std::cout << "==================================================" << std::endl;

    testInitialStateAndTransitions();
    testEngineBridgeCommands();
    testThreePhaseScrubbingLifecycle();
    testObserverAutoPruning();
    testConcurrencyThreadSafety();
    testPausedSeekVolumeClampingAndLoopGuard();

    std::cout << "==================================================" << std::endl;
    std::cout << "ALL C++ TESTS PASSED CLEANLY (0 ASan/TSan Violations)" << std::endl;
    std::cout << "==================================================" << std::endl;
    return 0;
}
