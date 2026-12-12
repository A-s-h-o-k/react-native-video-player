# Enterprise Cross-Platform React Native Video Player: Architecture Specification

> **Quick Navigation**: See [quick-ref.md](file:///Users/ashokammineni/video-player/new_2/Player/quick-ref.md) for the documentation sitemap, code inventory, and the change-to-document update guide.

## 1. Executive Summary & Vision

This project is an enterprise-grade, high-performance, cross-platform video player for React Native (Fabric / New Architecture). It solves the performance, memory, and UX bottlenecks of conventional video libraries by providing:

1. **Pre-Built, High-Performance Native Templates**: Rather than fragmenting playback controls across uncoordinated JSX views or exposing complex styling overhead to developers, the player offers production-ready, beautifully designed native templates (e.g. Cinema / VOD, Minimal / Reel, Live Stream, TV Leanback) with extensive customization props (`accentColor`, `skipInterval`, `autoHideTimeout`, `title`, `template`).
2. **Zero-Latency Direct Native Controls**: All button interactions, touch ripples, scrubbing thumbs, and timeline updates run **100% inside native view hierarchies** at 60/120 FPS with 0ms JavaScript bridge delay.
3. **Shared C++ State Coordinator Core**: A single, robust, memory-safe playback state machine and scrub engine implemented in pure C++ (`PlayerStateCoordinator`). It uses an auto-pruning `std::weak_ptr` observer bus to guarantee zero dangling pointers, thread safety, and identical state behaviors across iOS, Android, and TV.
4. **True Cross-Platform (Mobile & TV First)**: Native support for iOS, Android, Apple TV (tvOS), and Android TV / Fire TV, including remote control / D-pad focus management and leanback ergonomics.
5. **Full System Integration**: Native OS Media Sessions (lock screen, control center, headset buttons), Voice Control (Siri & Google Assistant), Accessibility (VoiceOver & TalkBack), Audio Focus / Interruption Handling, and Picture-in-Picture (PiP).

---

## 2. High-Level Architecture Diagram

```mermaid
graph TD
    subgraph React_Native_Layer ["1. React Native Application Layer (JavaScript / TypeScript)"]
        JSX["<VideoPlayer videoUrl={...} play={...} template='cinema' accentColor='#E50914' />"]
        RN_State["App State / Business Logic / Telemetry Listeners"]
    end

    subgraph Fabric_Bridge ["Fabric Native Interface"]
        Props["Props & Imperative Handle (play, pause, seekTo, setTemplate)"]
        LowFreqEvents["Low-Frequency Telemetry (onProgress, onScriptLoaded, onError)"]
    end

    subgraph Native_UI_Overlay ["2. Native Control Overlay (ControlLayer - Unified AOT Engine)"]
        DefaultLayout["Default Template (src/default-player-layout.json -> top_bar, center_controls, bottom_bar)"]
        CustomLayout["Custom Template (player-layout.json when enableCustomLayout={true})"]
        Primitives["Native Primitives (NativeButton, NativeScrubber, NativeTimeLabel, NativeTextLabel, NativeContainers)"]
        AutoHide["Smart 5s Auto-Hide Controller (Pause, Scrub & Menu Immunity)"]
    end

    subgraph Shared_Core ["3. Shared Cross-Platform C++ Core (PlayerStateCoordinator)"]
        StateMachine["Deterministic State Machine (Idle, Loading, Ready, Playing, Paused, Buffering, Ended, Error)"]
        ScrubEngine["3-Phase Scrub Engine (startScrubbing, scrubTo, endScrubbing)"]
        WeakBus["Thread-Safe Observer Bus (std::weak_ptr<IPlayerStateObserver>)"]
    end

    subgraph Platform_Engines ["4. Platform Native Engines & OS Integrations"]
        subgraph iOS_tvOS ["Apple (iOS & tvOS)"]
            AVAdapter["AVPlayerAdapter (IPlaybackEngineBridge)"]
            AVPlayer["AVPlayer & AVPlayerLayer"]
            MPMedia["MPRemoteCommandCenter & MPNowPlayingInfoCenter"]
            A11y_iOS["UIAccessibility & VoiceOver"]
            Focus_tvOS["tvOS UIFocusEngine (D-pad)"]
        end

        subgraph Android_TV ["Android & Android TV"]
            BasePlayer["BasePlayer (Media3 ExoPlayer & VideoSurfaceContainer)"]
            MediaSession["MediaSessionCompat & AudioFocus"]
            A11y_Android["AccessibilityDelegateCompat & TalkBack"]
            Focus_AndroidTV["Android TV D-pad Focus (Leanback)"]
        end
    end

    %% Wiring
    JSX --> Props
    Props --> Native_UI_Overlay
    Props --> Shared_Core

    %% Direct High-Frequency Native Loop
    Native_UI_Overlay <-->|std::weak_ptr Observer & Direct Method Calls| Shared_Core
    Shared_Core <-->|IPlaybackEngineBridge| AVAdapter
    AVAdapter <-->|KVO & Periodic Time Observer| AVPlayer
    Shared_Core <-->|JNI / Direct Bridge| BasePlayer

    %% System Integrations
    Shared_Core <--> MPMedia
    Shared_Core <--> MediaSession
    Native_UI_Overlay --- A11y_iOS
    Native_UI_Overlay --- A11y_Android
    Native_UI_Overlay --- Focus_tvOS
    Native_UI_Overlay --- Focus_AndroidTV

    %% Low-Frequency Telemetry
    Shared_Core -->>|Throttled Events| LowFreqEvents
    LowFreqEvents -->> RN_State
```

---

## 3. The Dual-Lane Data & Event Flow

The player operates on two independent communication lanes to completely decouple 60/120 FPS user touch interactions from JavaScript thread performance:

```mermaid
sequenceDiagram
    autonumber
    participant User as User (Touch / Remote / D-pad)
    participant Overlay as Native ControlLayer (Top/Center/Bottom)
    participant Core as Shared C++ Core (PlayerStateCoordinator)
    participant Engine as Native AVPlayer / ExoPlayer
    participant JS as React Native (JS Thread)

    Note over User, Engine: LANE 1: HIGH-FREQUENCY LANE (100% Native, 60/120 FPS, 0ms Delay)
    User->>Overlay: Taps Play/Pause or Drags Scrubber Thumb
    Overlay->>Core: requestPlay() / scrubTo(time) [Direct C++ Call]
    Core->>Engine: executePlay() / executeSeek(time) [Immediate Bridge Call]
    Engine-->>Core: notifyEnginePlaybackState() / notifyEngineTimeUpdate()
    Core-->>Overlay: onPlaybackStateChanged() / onTimeUpdated() [std::weak_ptr Observer, 0ms delay]
    Overlay->>Overlay: Updates Play/Pause Icon, Slider Thumb, and Time Labels

    Note over Core, JS: LANE 2: LOW-FREQUENCY LANE (Async Telemetry & Business Logic)
    Core-->>JS: onLoad / onBuffer / onEnd / onProgress({ currentTime, duration, playableDuration }) [~250ms cadence]
    JS->>JS: Update Watch History / Analytics Database
    JS->>Core: playerRef.current.pause() [Imperative Command]
    Core->>Engine: executePause()
```

---

## 4. Layer-by-Layer Technical Specification

### Layer 1: React Native Template-Driven API
Developers consume a single unified, highly performant component with clean configuration props:

```tsx
import React, { useRef } from 'react';
import { StyleSheet, View } from 'react-native';
import { VideoPlayer } from './src';

export default function App() {
  const playerRef = useRef(null);

  return (
    <View style={styles.container}>
      <VideoPlayer
        ref={playerRef}
        videoUrl="https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4"
        play={true}
        template="cinema"              // "cinema" | "minimal" | "live" | "leanback"
        accentColor="#E50914"          // Brand color for scrub bar and highlights
        skipInterval={15}              // Skip interval in seconds
        autoHideTimeout={5000}         // Auto-hide controls after 5 seconds of inactivity
        onScriptLoaded={({ nativeEvent }) => {
          console.log('Player loaded:', nativeEvent.result);
        }}
        style={styles.player}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: '#000' },
  player: { width: '100%', height: '100%' },
});
```

### Layer 2: Headless Core Player & State Coordinator
The headless core playback engine ([core_player_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/core_player_arch.md)) and shared C++ state coordinator ([state_manager_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/state_manager_arch.md)) contain zero UI and act as the single source of truth across iOS and Android:
- **Zero-UI Separation**: Decoupled from views, buttons, and layouts; purely manages media, timing, tracks, and state.
- **Pure C++ Coordinator (`PlayerStateCoordinator`)**: Symmetrical bridge between inbound caller requests, engine hardware notifications, and outbound observers.
- **Deterministic State Machine**: Validates transitions across `IDLE`, `LOADING`, `READY`, `PLAYING`, `PAUSED`, `BUFFERING`, `ENDED`, and `ERROR`.
- **Scrubbing Engine**: Handles 3-phase scrub lifecycle (`startScrubbing`, `scrubTo`, `endScrubbing`), seek throttling, time clamping, and pre-scrub state restoration.
- **Auto-Pruning Observer Pattern (`IPlayerStateObserver`)**: Thread-safe dispatch of state and time snapshots via `std::weak_ptr` subscriptions with `getActiveObserversLocked()`. This guarantees zero dangling pointers and zero memory corruption even during rapid unmounts or view recycling.

### Layer 3: Unified Native Overlay & AOT Layout Templates
The native control overlay is rendered through a unified AOT-compiled native view hierarchy inside `ControlLayer` rather than duplicate imperative section classes:
- **Master Overlay Container (`ControlLayer`)**:
  - Full-bleed overlay aligned 1:1 with the native video render surface (`AVPlayerLayer` / `VideoSurfaceContainer`), with top and bottom gradient contrast scrims.
  - Smart 5-second auto-hide lifecycle with pause immunity, scrub immunity, menu immunity, and automatic inactivity timer reset (`onInteractionOccurred`) on any button tap or scrub.
  - Background tap-to-toggle visibility gesture.
  - Modularized around `ControlLayerState` and four focused binders (`PlaybackControlsBinder`, `ChromeControlsBinder`, `TimelineBinder`, `SettingsMenuCoordinator`) using `buttonsByAction` $O(1)$ lookup on `NativeLayoutResult` across iOS and Android.
  - Implements `IPlayerStateObserver` to react instantly to playback events and synchronizes live time, buffer progress, play/pause/replay state, mute state (`player:toggleMute`), `onCustomAction` forwarding, and runtime Fabric props (`accentColor`, `trackColor`, `bufferColor`, `icons`, `show*Button`, `skipInterval`, `title`, `captions`, `fullscreen`, `muted`) across template switches.
- **Unified AOT Templates (`GeneratedPlayerLayout`)**:
  - **Default Template (`enableCustomLayout={false}`)**: Compiled AOT from [default-player-layout.json](file:///Users/ashokammineni/video-player/new_2/Player/src/default-player-layout.json) providing the standard top bar (`btn_back`, `video_title`, `btn_captions`, `btn_settings`), center cluster (`btn_rewind`, `btn_play_pause`, `btn_forward`), and bottom timeline (`label_current_time`, `timeline_scrubber`, `label_duration`, `btn_fullscreen`).
  - **Custom Template (`enableCustomLayout={true}`)**: Compiled AOT from optional project-root `player-layout.json` supporting full `"root"` trees, partial `"sections"` overrides (`"top_bar"`, `"center_controls"`, `"bottom_bar"`, or `null` to omit), card/pill container `style`, static `"text"` pills vs dynamic `"title"` labels, and custom actions (falling back identically to the Default Template when omitted).
- **Native Control Primitives**:
  - Built from shared cross-platform native primitives (`NativeButton`, `NativeScrubber`, `NativeTimeLabel`, `NativeTextLabel`, and `NativeContainers` — `NativeRow`, `NativeColumn`, `NativeCenterCluster`, `NativeSpacer`), extending `NativeBaseControl` (44×44pt iOS / 48×48dp `CompositeTouchDelegate` Android hit targets) and `NativeThemeSystem`.
- **Menu Overlay Subsystem (`MenuOverlayView` & `MenuItem`)**:
  - Reusable, data-driven modal overlay for secondary player options (dark frosted glass on iOS, dark Material card on Android) using [NativeButton](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Controls/NativeButton.h).
  - Multi-level hierarchical navigation stack with back/title/close header controls.
  - Wired directly to the settings action (`player:settings` / `btn_settings`):
    - **Playback Speed**: 0.5x, 0.75x, 1.0x (Normal), 1.25x, 1.5x, 2.0x, directly invoking C++ coordinator `requestPlaybackRate()` and updating Media Sessions.
    - **Video Options**: Contain (Letterbox), Cover (Zoom/Crop), Stretch (Fill Screen).
  - Auto-hide timer paused while menu is active; D-pad remote focus traversal and VoiceOver/TalkBack support.

### Layer 4: Platform Playback Engines
- **iOS & tvOS**: `AVPlayer` + `AVPlayerLayer` via `AVPlayerAdapter` (implements `IPlaybackEngineBridge`, Metal hardware rendering, FairPlay DRM, HLS adaptive bitrates).
- **Android & Android TV**: `androidx.media3.exoplayer.ExoPlayer` + [VideoSurfaceContainer](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/videoplayer/VideoSurfaceContainer.kt) via `BasePlayer` (Widevine DRM, opt-in DASH/HLS, scoped `ExtractorsFactory`, `SurfaceView` hardware rendering, `onCues` closed-caption overlay, without `media3-ui`).

---

## 5. Enterprise Feature Integrations

### A. Mobile & TV (tvOS & Android TV)
- **Leanback Ergonomics**: Tap targets and buttons scale appropriately for 10-foot viewing distances.
- **D-pad Navigation**: Focus engine navigation using tvOS `UIFocusGuide` / `canBecomeFocused` and Android `isFocusable = true` with customized focus rings and animations.
- **Hardware Remote Keys**: Native interception of Play/Pause, Fast Forward, Rewind, and Select keys from Apple TV Siri Remote and Android TV remotes.

### B. Accessibility (A11y) & Screen Readers
- **VoiceOver (iOS) & TalkBack (Android)**:
  - All native buttons have semantic accessibility labels, traits (`button`), and hints (e.g. "Rewind 15 seconds").
  - Slider implements accessible traits (`adjustable`), allowing users to swipe up/down to scrub in 5% increments.
- **Live Announcements**: Automatic announcements on state changes (e.g., announcing "Video Paused" or "Buffering").

### C. Voice Control, Siri, Google Assistant & OS Media Sessions
- **iOS / tvOS**: Integrated with `MPNowPlayingInfoCenter` (metadata, artwork, playback rate, elapsed time) and `MPRemoteCommandCenter` (handling Play, Pause, Skip, and "Hey Siri, skip 30 seconds").
- **Android**: Integrated with `MediaSessionCompat` and `PlaybackStateCompat` to support Google Assistant, Bluetooth headphones, and Android notification controls.

### D. Interruption & Audio Focus Management
- **Audio Becoming Noisy**: Automatically pause playback when headphones are unplugged or Bluetooth disconnects.
- **Interruption Handlers**: Gracefully pause on incoming phone calls or alarms and resume when appropriate.

### E. Picture-in-Picture (PiP) & Background Audio
- Native layers are architected with `AVPictureInPictureController` (iOS) and Android 8.0+ `enterPictureInPictureMode()` to seamlessly detach the video surface into floating windows without crashing overlay components.

---

## 6. Implementation Status & Roadmap

> **Version 1.0 Release Specification**: See [VERSION_1.0_RELEASE.md](file:///Users/ashokammineni/video-player/new_2/Player/VERSION_1.0_RELEASE.md) for the formal v1.0.0 completion audit, acceptance criteria, and subsystem test results.
> **Live Implementation Tracking**: See [TASK_STATUS.md](file:///Users/ashokammineni/video-player/new_2/Player/TASK_STATUS.md) for the active task spotlight, granular component matrix, and agent update protocol.

### Currently Implemented (Active in Codebase):
- **Shared C++ Headless State Coordinator Core (`cpp/`)**:
  - [PlayerTypes.hpp](file:///Users/ashokammineni/video-player/new_2/Player/cpp/PlayerTypes.hpp): Enums (`PlaybackState`) and atomic `PlayerSnapshot` data struct.
  - [IPlayerStateObserver.hpp](file:///Users/ashokammineni/video-player/new_2/Player/cpp/IPlayerStateObserver.hpp): Observer contract for UI overlays, OS Media Sessions, and RN events.
  - [IPlaybackEngineBridge.hpp](file:///Users/ashokammineni/video-player/new_2/Player/cpp/IPlaybackEngineBridge.hpp): Outbound contract for platform playback engines (`executePlay`, `executePause`, `executeSeek`).
  - [PlayerStateCoordinator.hpp](file:///Users/ashokammineni/video-player/new_2/Player/cpp/PlayerStateCoordinator.hpp) & [PlayerStateCoordinator.cpp](file:///Users/ashokammineni/video-player/new_2/Player/cpp/PlayerStateCoordinator.cpp): Thread-safe state machine, mutex-guarded 3-phase scrub engine, auto-pruning `std::weak_ptr` observer bus.
  - Architecture Spec: [state_manager_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/state_manager_arch.md).
- **iOS Native Engine Adapter & Root Wiring**:
  - [AVPlayerAdapter.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Core/AVPlayerAdapter.h) & [AVPlayerAdapter.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Core/AVPlayerAdapter.mm): Implements `IPlaybackEngineBridge` via in-place `AVPlayerAdapterBridge`, wires `NetworkAuthManagerDelegate` for DRM error propagation, binds `AVPlayer` KVO (`timeControlStatus`, `duration`) and periodic time observer to notify `PlayerStateCoordinator`. Includes playhead-aware buffer range lookup, 0.5s throttling, dynamic forward buffering (AVPlayer default), live-only low-latency edge (`configuredTimeOffsetFromLive = 2.0` guarded by `CMTIME_IS_INDEFINITE`), network RTT/ping telemetry via `AVPlayerItemAccessLog`, and in-stream timed metadata parsing via `AVPlayerItemMetadataOutput`.
  - [RCTVideoPlayer.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/RCTVideoPlayer.mm): Instantiates `PlayerStateCoordinator` and `AVPlayerAdapter`, registers observers, wires `ControlLayer`, manages `AVPictureInPictureController` (`canStartPictureInPictureAutomaticallyFromInline`, `UIBackgroundModes: audio` background parity), poster/thumbnail fallback, all 15 Fabric events (including `onScriptLoading`, `onScriptLoaded`, `onScriptError`, `onPlay`, `onPause`, `onError`), and Fabric view recycling (`prepareForRecycle`).
  - Architecture Spec: [core_player_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/core_player_arch.md).
- **Base & Unified Native Control Primitives**:
  - iOS / tvOS: [NativeBaseControl](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Base/NativeBaseControl.h), [NativeButton](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Controls/NativeButton.h), [NativeScrubber](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Controls/NativeScrubber.h), [NativeTimeLabel](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Controls/NativeTimeLabel.h), [NativeTextLabel](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Controls/NativeTextLabel.h), [NativeContainers](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Controls/NativeContainers.h), [NativeLayoutResult](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Controls/NativeLayoutResult.h).
  - Android / Android TV: [NativeBaseControl.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/base/NativeBaseControl.kt), [NativeButton.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/controls/NativeButton.kt), [NativeScrubber.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/controls/NativeScrubber.kt), [NativeTimeLabel.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/controls/NativeTimeLabel.kt), [NativeTextLabel.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/controls/NativeTextLabel.kt), [NativeContainers.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/controls/NativeContainers.kt), [NativeLayoutResult.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/layout/NativeLayoutResult.kt).
  - Architecture Specs: [native_buttons_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/native_buttons_arch.md), [native_layout_engine_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/native_layout_engine_arch.md), [native_containers_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/native_containers_arch.md), [button_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/button_arch.md) (historical `CommonButton` consolidation note).
- **AOT Layout Compiler & Default Template (Replaces Retired `TopSection` / `CenterSection` / `BottomSection`)**:
  - Schema & Compiler: [default-player-layout.json](file:///Users/ashokammineni/video-player/new_2/Player/src/default-player-layout.json) & [scripts/build-layout.js](file:///Users/ashokammineni/video-player/new_2/Player/scripts/build-layout.js), compiling both Default and optional Custom (`player-layout.json`) native hierarchies (`GeneratedPlayerLayout.mm` / `GeneratedPlayerLayout.kt`).
  - Architecture Spec: [sections_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/sections_arch.md).
- **Master Overlay Container (`ControlLayer`)**:
  - iOS / tvOS: [ControlLayer.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/ControlLayer.h) & [ControlLayer.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/ControlLayer.mm), decomposed with [ControlLayerState.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/ControlLayerState.h), [PlaybackControlsBinder.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/PlaybackControlsBinder.h), [ChromeControlsBinder.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/ChromeControlsBinder.h), [TimelineBinder.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/TimelineBinder.h), and [SettingsMenuCoordinator.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/SettingsMenuCoordinator.h) (Full-bleed unified overlay, safe-area layout guide pinning, gradient contrast scrims, background tap toggle, smart 5-second auto-hide with pause/scrub/menu immunity & interaction reset, runtime theme/prop & mute application, `onCustomActionRequested`, and `PlayerStateCoordinator` observer via `std::weak_ptr`).
  - Android / Android TV: [ControlLayer.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/ControlLayer.kt), decomposed with [ControlLayerState.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/layers/ControlLayerState.kt), [PlaybackControlsBinder.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/layers/PlaybackControlsBinder.kt), [ChromeControlsBinder.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/layers/ChromeControlsBinder.kt), [TimelineBinder.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/layers/TimelineBinder.kt), and [SettingsMenuCoordinator.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/layers/SettingsMenuCoordinator.kt) (Full-bleed FrameLayout unified overlay, gradient contrast scrims, `CompositeTouchDelegate` hit-target expansion, coalesced `requestLayout()` relayout fallback, background tap toggle, smart 5-second auto-hide with pause/scrub/menu immunity & interaction reset, live time/buffer/mute sync, `onCustomActionRequested`, mounted in `ReactVideoPlayer.kt`).
  - Architecture Spec: [base_layout_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/base_layout_arch.md).
- **Android C++ JNI Bridge & Root Wiring**:
  - [PlayerStateCoordinatorJni.cpp](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/jni/PlayerStateCoordinatorJni.cpp): Bridges C++ `PlayerStateCoordinator` to JVM with `AndroidPlaybackEngineBridge` and `AndroidStateObserverBridge` (including `nativeRequestVolume`, `nativeRequestLoop`, and `nativeNotifyEngineNetworkMetrics`).
  - [PlayerStateCoordinator.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/core/PlayerStateCoordinator.kt): Kotlin facade exposing the full 3-phase scrub, volume/mute/loop, and deterministic state machine API.
  - [ReactVideoPlayer.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ReactVideoPlayer.kt) & [MainActivity.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/MainActivity.kt): Instantiates coordinator, connects ExoPlayer engine bridge (`onPlayerError`, `onPositionDiscontinuity`, `onNetworkMetrics`), pipes state and scrub events directly to `ControlLayer.kt`, handles Android 8+/12+ `PictureInPictureParams` PiP lifecycle (`supportsPictureInPicture`, `setAutoEnterEnabled`, control hiding, non-pause-in-PiP), preserves audio focus volume/mute, emits all 15 Fabric events, and runs the coalesced `requestLayout()` re-measure/re-layout trampoline.
- **Dedicated Networking, Authorization & Hardware DRM Subsystem**:
  - iOS / tvOS: [NetworkAuthManager.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Network/NetworkAuthManager.h) & [NetworkAuthManager.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Network/NetworkAuthManager.mm) (`AVContentKeySessionDelegate`, Apple FairPlay Streaming SPC <-> CKC exchange, `AVURLAssetHTTPHeaderFieldsKey` injection).
  - Android / Android TV: [NetworkAuthManager.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/network/NetworkAuthManager.kt) and [DrmConfig.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/network/DrmConfig.kt) (`DefaultHttpDataSource.Factory`, Google Widevine Modular L1/L3 via `DefaultDrmSessionManager` with non-HTTPS guard, low-latency live streaming via `MediaItem.LiveConfiguration`, `DefaultLoadControl` 1s preroll / 3s rebuffer with time-over-size RAM prioritization).
  - Architecture Spec: [network_auth_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/network_auth_arch.md).
- **Pure Fabric Native Component & Demo App**:
  - [specs/VideoPlayerNativeComponent.ts](file:///Users/ashokammineni/video-player/new_2/Player/specs/VideoPlayerNativeComponent.ts): Codegen native component specification with `headers?: string`, `drm?: string`, and `onCustomAction` (`{ action: string; controlId: string }`).
  - [src/index.tsx](file:///Users/ashokammineni/video-player/new_2/Player/src/index.tsx): Exports typed Fabric `<VideoPlayer />` component with `DrmOptions`, `CustomActionEvent`, `PlayerIcons` (including `mute` / `unmute`), `VideoPlayerRef` imperative handle (`play()`, `pause()`, `seekTo()`, `setVolume()`, `setMuted()`, `toggleFullscreen()`), and essential playback props (`muted`, `volume`, `loop`, `poster`, `onCustomAction`).
  - iOS Root: [RCTVideoPlayer.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/RCTVideoPlayer.h) & [RCTVideoPlayer.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/RCTVideoPlayer.mm) (Pure Fabric `RCTViewComponentView` subclass with typed C++ `Props`, poster view, audio volume/mute handling, and loop playback).
  - Android Root: [ReactVideoPlayerManager.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ReactVideoPlayerManager.kt) & [ReactVideoPlayer.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ReactVideoPlayer.kt): Exposes Fabric view manager supporting `muted`, `volume`, `loop`, `poster`, and default `seekTo = -1` guard to prevent codegen default-0 seek resets during state updates.
  - [App.tsx](file:///Users/ashokammineni/video-player/new_2/Player/App.tsx): Clean demo screen rendering `<VideoPlayer />`.
- **Testing Architecture & Enterprise Benchmarks**:
  - Architecture Spec: [TESTING_ARCHITECTURE.md](file:///Users/ashokammineni/video-player/new_2/Player/TESTING_ARCHITECTURE.md) (Multi-tier testing pyramid from C++ GoogleTest/ASan to Maestro E2E, 100-cycle memory soak, 12h soak, chaos network injection, and industry production benchmarks table).
- **Metadata, Subtitles & Thumbnail Subsystems**:
  - `MediaMetadataResolver`: Cross-platform 3-tier resolver checking explicit prop overrides, embedded container tags (MP4 `©nam`, ID3 `TIT2`, ICY stream title), and clean URL slug sanitization.
  - `SubtitleManager`: Queries legible text tracks (`C.TRACK_TYPE_TEXT` on Android, `AVMediaCharacteristicLegible` on iOS), manages language selection, and wires dynamically to `ControlLayer`'s captions action (`btn_captions` / `player:captions`).
  - `ThumbnailProvider`: Asynchronous 1.0s video frame capture (`MediaMetadataRetriever` / `AVAssetImageGenerator`) with embedded `covr` art decoding and in-memory LRU caching.
  - Android HLS Parity: Added `androidx.media3:media3-exoplayer-hls` for full cross-platform adaptive streaming parity.
  - Architecture Spec: [metadata_subtitles_thumbnail_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/metadata_subtitles_thumbnail_arch.md).

---

### Next Roadmap Milestones:
1. **Analytics & Pluggable Telemetry Subsystem**:
   - Vendor-agnostic plugin architecture (`VideoPlayerAnalyticsPlugin`, `BaseAnalyticsPlugin`).
   - `AnalyticsCoordinator` tracking TTFF, rebuffer ratio, seek latency, and quartile milestones.
   - Built-in `ConsoleAnalyticsPlugin` & `HttpBeaconPlugin`.
   - Architecture Spec: [analytics_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/analytics_arch.md).
2. **Declarative Custom Layout Builder (Schema / Mini-Markup)**:
   - 2-Pillar system: Turnkey Native (fast-path zero overhead) vs. Declarative Custom Layout Builder.
   - Universal schema specification (`LayoutNode`) supporting both JSON and XML layouts.
   - Dual execution modes: **Runtime Inflater (SDUI)** for remote OTA layout updates and **Build-Time AOT Compiler (CLI)** for 0ms parse time and compile-time type safety.
   - Architecture Spec: [layout_builder_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/layout_builder_arch.md).
3. **OS Media Session & TV Remote Focus**:
   - `MPRemoteCommandCenter` & `MPNowPlayingInfoCenter` (iOS/tvOS).
   - `MediaSessionCompat` (Android).
   - D-pad 2D navigation grid focus engine scaling.
- **Picture-in-Picture (PiP) & Background Audio**: `[COMPLETED]`
  - `AVPictureInPictureController` (iOS, auto-inline PiP + `UIBackgroundModes: audio` + non-PiP background pause) & `PictureInPictureParams` (Android 8+/12+ `enterPictureInPictureMode()`, `MainActivity` PiP forwarding, control hiding, non-pause-in-PiP).
5. **Optional Pluggable Codecs & Fallback Decoder Engines**:
   - Preserve lean OS-native defaults (`AVPlayer` & `Media3 ExoPlayer`) with zero forced binary bloat.
   - Android: opt-in Gradle flags enabling Media3 `DefaultRenderersFactory` extension renderers (`media3-decoder-av1`, `media3-decoder-vp9`, `media3-decoder-ffmpeg`) in `BasePlayer.kt`.
   - iOS / tvOS: optional registered `EngineFactory` / fallback engine adapter via `IPlaybackEngineBridge` (e.g. `dav1d` XCFramework or BSD/LGPL decoder engine) invoked before `onUnsupportedVideo`, preserving Rule 4 & 5 renderer alignment and FairPlay/PiP boundaries.
   - Runtime `decoderMode` (`'auto' | 'hardware' | 'software'`) configuration option.
   - Architecture Spec: [pluggable_codecs_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/pluggable_codecs_arch.md).
