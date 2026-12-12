# Quick Reference & Documentation Map (`quick-ref.md`)

## 1. Documentation Sitemap

This repository maintains living architectural documentation. Every document has a distinct scope and purpose:

| Document | Purpose & Scope | Key Topics Covered |
| :--- | :--- | :--- |
| [VERSION_1.0_RELEASE.md](file:///Users/ashokammineni/video-player/new_2/Player/VERSION_1.0_RELEASE.md) | **Version 1.0 Release Audit** | • Formal v1.0.0 scope, acceptance criteria, completed components & roadmap |
| [TASK_STATUS.md](file:///Users/ashokammineni/video-player/new_2/Player/TASK_STATUS.md) | **Live Implementation Tracker** | • Active task spotlight & currently running work<br>• Full component milestone status matrix<br>• Mandatory agent update workflow & protocol |
| [AGENTS.md](file:///Users/ashokammineni/video-player/new_2/Player/AGENTS.md) | **Governance & Rules** | • Strict User Approval Policy (Permission required before mutating code)<br>• 12 Core Architectural & Engineering Principles (including Rule 12: Mandatory Test-Driven Parity & Regression Prevention)<br>• Living documentation and task tracking mandate |
| [ARCHITECTURE.md](file:///Users/ashokammineni/video-player/new_2/Player/ARCHITECTURE.md) | **Master System Architecture** | • High-level system architecture & Mermaid diagrams<br>• Dual-lane data & event flow (High-frequency native vs Low-frequency JS)<br>• Pre-built native templates & configuration props<br>• Layer-by-layer technical breakdown<br>• Enterprise features (TV, A11y, Voice, Audio Focus, PiP)<br>• System-wide implementation status |
| [USAGE_GUIDE.md](file:///Users/ashokammineni/video-player/new_2/Player/USAGE_GUIDE.md) | **React Native Usage & API Reference** | • Props reference table (`videoUrl`, `title`, `play`, `seekTo`, etc.)<br>• Event callbacks (`onScriptLoaded`, `onError`, `onPlay`, etc.)<br>• Practical code recipes (16:9 aspect ratio, controlled buttons, playlists)<br>• TypeScript interfaces (`VideoPlayerProps`) |
| [network_auth_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/network_auth_arch.md) | **Networking, Auth & Hardware DRM** | • Custom HTTP headers injection (`AVURLAssetHTTPHeaderFieldsKey` & `DefaultHttpDataSource`)<br>• Apple FairPlay Streaming (`AVContentKeySession`, SPC <-> CKC)<br>• Google Widevine Modular (`DefaultDrmSessionManager` L1/L3)<br>• Native interceptors & thread-safe token refresh<br>• Unified error propagation into C++ coordinator |
| [analytics_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/analytics_arch.md) | **Analytics & Plugin Architecture** | • Vendor-agnostic plugin architecture (`VideoPlayerAnalyticsPlugin`, `BaseAnalyticsPlugin`)<br>• Standardized QoE, QoS, watch-time & heartbeat schemas<br>• Session management & defensive error isolation in `AnalyticsCoordinator`<br>• Built-in `ConsoleAnalyticsPlugin` & `HttpBeaconPlugin` |
| [core_player_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/core_player_arch.md) | **Headless Core Player** | • Zero-UI separation principle<br>• Formal 8-state deterministic playback state machine<br>• Inbound Commands API (`ICorePlayer`) & Outbound Observer Bus (`IPlayerObserver`)<br>• Platform engine adapters (`AVPlayerAdapter` & `ExoPlayerAdapter`) |
| [pluggable_codecs_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/pluggable_codecs_arch.md) | **Optional Pluggable Codecs (Planned)** | • Consumer build-time opt-in vs lean OS-native default<br>• Android Media3 `DefaultRenderersFactory` extensions (`av1`, `vp9`, `ffmpeg`)<br>• iOS `IPlaybackEngineBridge` fallback engine (`dav1d` / XCFramework)<br>• Runtime `decoderMode` policy, DRM & license constraints |
| [state_manager_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/state_manager_arch.md) | **Headless State Coordinator** | • Pure C++17 thread-safe state machine & scrub math (`PlayerStateCoordinator`)<br>• Memory safety: `std::weak_ptr` observer pattern with auto-pruning<br>• Outbound Engine Bridge (`IPlaybackEngineBridge`) & Observer Bus (`IPlayerStateObserver`)<br>• Cross-platform `cpp/` directory structure |
| [base_layout_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/base_layout_arch.md) | **Master Overlay Container** | • `BaseControlLayer` / `ControlLayer` specification<br>• Full-bleed z-index layering over native video surface<br>• Smart auto-hide lifecycle (5s countdown, pause immunity, scrub immunity)<br>• State fan-out from engine to child sections |
| [sections_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/sections_arch.md) | **Control Zones & Unified AOT Spec** | • Retired `TopSection`/`CenterSection`/`BottomSection` classes<br>• Unified zone mapping in [default-player-layout.json](file:///Users/ashokammineni/video-player/new_2/Player/src/default-player-layout.json) (`top_bar`, `center_controls`, `bottom_bar`)<br>• Apple TV & Android TV 2D remote focus navigation grid |
| [layout_builder_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/layout_builder_arch.md) | **Custom Layout Builder** | • 2-Pillar architecture (Turnkey vs Declarative Custom Builder)<br>• Layout schema specification (`LayoutNode`, element types, style map)<br>• Dual execution modes: Runtime Inflater (SDUI) vs Build-Time AOT (CLI)<br>• Zero-cost fast-path routing for turnkey player<br>• Primitive catalog & C++ state coordinator binding |
| [CUSTOM_LAYOUT_SDUI_ARCHITECTURE.md](file:///Users/ashokammineni/video-player/new_2/Player/CUSTOM_LAYOUT_SDUI_ARCHITECTURE.md) | **Custom Layout & SDUI Engine Master Guide** | • Master architecture & invariance rules (`AGENTS.md`)<br>• Superseded `src/dynamic/` reference vs active Native AOT engine on `feat/unified-aot-control-layer` |
| [sdui_layout_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/sdui_layout_arch.md) | **Server-Driven UI (SDUI) Engine** | • Universal `LayoutNode` & `SDUISchema` AST<br>• High-speed safe Expression Evaluator (`visibleIf`, `${tokens}`)<br>• Unified `ActionDispatcher` (`player:*` and `custom:*`)<br>• Recursive `LayoutParser` and extensible component registry |
| [video_player_context_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/video_player_context_arch.md) | **Headless Context & State Bus** | • `VideoPlayerContext` state snapshot and action dispatch contracts<br>• Headless hooks: `useVideoControls`, `useVideoTimeline`, `useVideoAudio`, `useVideoFullscreen`, `useVideoOverlay` |
| [dynamic_primitives_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/dynamic_primitives_arch.md) | **Dynamic Compound UI Primitives** | • High-performance primitives: `Buttons`, `Scrubber`, `TimeDisplay`, `Containers`<br>• Dual-track timeline with scrub immunity and 60fps binding<br>• Accessibility compliance ($\ge 44\text{pt}$ / $\ge 48\text{dp}$, VoiceOver, TalkBack) |
| [button_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/button_arch.md) | **Button Spec (Consolidated)** | • Historical `CommonButton` specification — consolidated into `NativeButton` across iOS & Android (`MenuOverlayView`) |
| [native_base_control_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/native_base_control_arch.md) | **Unified Native Base Control System** | • `NativeBaseControl` & `NativeThemeSystem` (iOS & Android)<br>• Universal hit-box expansion ($\ge 44\text{pt}$ / $\ge 48\text{dp}$)<br>• 0.92x spring micro-press & 1.15x TV D-pad focus glow<br>• Centralized theme token resolution & auto-hide interaction hook |
| [native_buttons_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/native_buttons_arch.md) | **Universal Native Button Architecture** | • `NativeButton` extending `NativeBaseControl` (`actionIdentifier` + `controlIdentifier`)<br>• Size presets (Small 36pt, Medium 48pt, Large 72pt, Custom)<br>• Style presets (TranslucentCircle, Clear, Solid)<br>• Multi-source icon resolution, badge overlay, built-in `player:*` & custom `onCustomAction` dispatch |
| [native_scrubber_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/native_scrubber_arch.md) | **Universal Native Scrubber Architecture** | • `NativeScrubber` extending `NativeBaseControl` (iOS & Android)<br>• Dual-track progress bar (played + secondary buffer)<br>• Auto-hide scrub immunity mode (`NativeImmunityModeWhileActive`)<br>• 60/120 FPS jitter-free 3-phase scrub engine bindings<br>• Dynamic theme tokens (`accentColor`, `bufferColor`, `trackColor`) |
| [native_time_label_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/native_time_label_arch.md) | **Universal Native Time Label Architecture** | • `NativeTimeLabel` extending `NativeBaseControl` (iOS & Android)<br>• Zero width-jitter via tabular monospaced figures (`tnum`)<br>• 5 display modes: Elapsed, Duration, Remaining, Combined, Live<br>• Interactive tap-to-toggle with universal touch target expansion ($\ge 44\text{pt}$ / $\ge 48\text{dp}$)<br>• High compression resistance, anti-clipping dynamic remeasurement, and natural language A11y |
| [native_containers_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/native_containers_arch.md) | **Universal Native Containers Architecture** | • `NativeRow`, `NativeColumn`, `NativeCenterCluster`, `NativeSpacer` (iOS & Android)<br>• Touch pass-through protection (`pointerEvents = "box-none"` via `hitTest:withEvent:` override)<br>• Spacing, padding, alignment, and pill/card container styling (`backgroundColor`, `cornerRadius`, border) |
| [native_layout_engine_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/native_layout_engine_arch.md) | **Universal Native Layout Engine Architecture** | • `NativeLayoutResult` (`controlsById`, `buttonsByAction`), `scripts/build-layout.js`, and test-only `NativeLayoutInflater`<br>• Full `"root"` & partial `"sections"` overrides from `player-layout.json` / `default-player-layout.json`<br>• Dynamic `"title"` vs static `"text"` labels (`isDynamicTitle`), `player:toggleMute`, and `onCustomAction` |
| [TESTING_ARCHITECTURE.md](file:///Users/ashokammineni/video-player/new_2/Player/TESTING_ARCHITECTURE.md) | **Testing Architecture & Enterprise Benchmarks** | • Multi-tier testing pyramid (C++ ASan, Android Robolectric, Fabric Jest, Maestro E2E, Visual Alignment)<br>• Automated scripts: `scripts/test-cpp-asan.sh`, `scripts/test-visual-alignment.sh`, `scripts/test-all-scenarios.sh`<br>• Enterprise stress, memory leak, 12h soak, and chaos testing<br>• Production benchmarks (TTFF, 60fps scrub, rebuffer ratio, memory delta) |
| [metadata_subtitles_thumbnail_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/metadata_subtitles_thumbnail_arch.md) | **Metadata, Subtitles & Thumbnail Subsystems** | • Isolated `MediaMetadataResolver` for MP4/ID3/ICY/URL slug titles<br>• Dedicated `SubtitleManager` for text track query and language selection<br>• Asynchronous `ThumbnailProvider` with frame extraction at 1.0s and memory caching |
| [quick-ref.md](file:///Users/ashokammineni/video-player/new_2/Player/quick-ref.md) | **Index & Update Guide** | • This document: fast lookup index, code mapping, and update triggers |

---

## 2. "When to Update What" (Update Guide for Developers & Agents)

Whenever a change is made in the codebase, use this matrix to identify which documentation files must be updated:

```mermaid
graph TD
    Change[Code or Design Change] --> CheckType{What Changed?}

    CheckType -->|Task Started or Completed| UpdateTaskStatus["Update TASK_STATUS.md (Spotlight & Matrix)"]
    CheckType -->|Button styling, sizing, touch targets, A11y| UpdateButton["Update button_arch.md"]
    CheckType -->|Section layouts, button groupings, delegates| UpdateSections["Update sections_arch.md"]
    CheckType -->|Overlay container, auto-hide timing, gesture handling| UpdateBase["Update base_layout_arch.md"]
    CheckType -->|C++ state machine, React Native API, new roadmap milestones| UpdateArch["Update ARCHITECTURE.md"]
    CheckType -->|Core rules, workflow policies, new platform requirements| UpdateAgents["Update AGENTS.md"]

    UpdateTaskStatus --> SyncSummary["Sync ARCHITECTURE.md & quick-ref.md"]
    UpdateButton --> SyncSummary
    UpdateSections --> SyncSummary
    UpdateBase --> SyncSummary
    UpdateArch --> SyncSummary
    UpdateAgents --> SyncSummary
```

### Detailed Update Triggers:

0. **When Starting or Finishing ANY Task**:
   - **Update**: [TASK_STATUS.md](file:///Users/ashokammineni/video-player/new_2/Player/TASK_STATUS.md) (Set to `[IN PROGRESS]` at start, and `[COMPLETED]` with milestone updates upon completion).

1. **If you modify Button logic / styling**:
   - **Files**: `NativeButton.h`, `NativeButton.mm`, `NativeButton.kt`
   - **Update**: [native_buttons_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/native_buttons_arch.md) (or historical [button_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/button_arch.md)).

2. **If you add/modify Control Overlay Zones (`top_bar`, `center_controls`, `bottom_bar`)**:
   - **Files**: [src/default-player-layout.json](file:///Users/ashokammineni/video-player/new_2/Player/src/default-player-layout.json), `scripts/build-layout.js`, `ControlLayer.*`, `Native*` primitives
   - **Update**: [sections_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/sections_arch.md) (Update Section 3 roles, Section 4 delegates, and Section 8 status checklist).

3. **If you modify the Master Overlay (`ControlLayer`) or Auto-Hide rules**:
   - **Files**: `ControlLayer.h`, `ControlLayer.mm`, `ControlLayer.kt`
   - **Update**: [base_layout_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/base_layout_arch.md) (Update Section 4 lifecycle states or Section 6 mapping).

4. **If you modify Headless Playback Core logic (State machine, Commands, Observers)**:
   - **Files**: `PlayerStateCoordinator.*`, `AVPlayerAdapter.*`, `BasePlayer.*`
   - **Update**: [core_player_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/core_player_arch.md) & [state_manager_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/state_manager_arch.md).

5. **If you make System-Level Architectural or Roadmap changes**:
   - **Files**: C++ core, Fabric specs, platform engine bridges, or new milestones.
   - **Update**: [ARCHITECTURE.md](file:///Users/ashokammineni/video-player/new_2/Player/ARCHITECTURE.md) (Update Section 2 diagrams, Section 4 specs, or Section 6 implementation inventory) & [TASK_STATUS.md](file:///Users/ashokammineni/video-player/new_2/Player/TASK_STATUS.md).

6. **If you modify Analytics, Metrics, or Plugins**:
   - **Files**: `src/analytics/*`, `AnalyticsCoordinator.ts`, or telemetry plugins
   - **Update**: [analytics_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/analytics_arch.md).

7. **If you modify Operational or Engineering Rules**:
   - **Update**: [AGENTS.md](file:///Users/ashokammineni/video-player/new_2/Player/AGENTS.md) (Update policies or principles).

8. **If you modify Custom Layout Compiler, Schemas, or Layout Results**:
   - **Files**: [scripts/build-layout.js](file:///Users/ashokammineni/video-player/new_2/Player/scripts/build-layout.js), `player-layout.json`, `NativeLayoutResult.*`, test-only `NativeLayoutInflater.*`
   - **Update**: [native_layout_engine_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/native_layout_engine_arch.md) & [layout_builder_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/layout_builder_arch.md).

9. **If you modify Testing Infrastructure, Soak Scripts, or Performance Benchmarks**:
   - **Files**: `scripts/test-*`, `__tests__/*`, `tests/`, benchmark thresholds
   - **Update**: [TESTING_ARCHITECTURE.md](file:///Users/ashokammineni/video-player/new_2/Player/TESTING_ARCHITECTURE.md).

10. **If you modify Supported Codecs, Decoder Extensions, or Engine Factories**:
   - **Files**: `android/app/build.gradle`, `BasePlayer.kt`, `AVPlayerAdapter.*`, `RCTVideoPlayer.*`, `specs/VideoPlayerNativeComponent.ts`
   - **Update**: [pluggable_codecs_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/pluggable_codecs_arch.md), [USAGE_GUIDE.md](file:///Users/ashokammineni/video-player/new_2/Player/USAGE_GUIDE.md), & [ARCHITECTURE.md](file:///Users/ashokammineni/video-player/new_2/Player/ARCHITECTURE.md).

---

## 3. Active Code Inventory (Version 1.0 Release)

### Shared C++ Headless Core (v1.0 Active)
- **Type Definitions**: [PlayerTypes.hpp](file:///Users/ashokammineni/video-player/new_2/Player/cpp/PlayerTypes.hpp)
- **Observer Interface**: [IPlayerStateObserver.hpp](file:///Users/ashokammineni/video-player/new_2/Player/cpp/IPlayerStateObserver.hpp)
- **Engine Bridge Contract**: [IPlaybackEngineBridge.hpp](file:///Users/ashokammineni/video-player/new_2/Player/cpp/IPlaybackEngineBridge.hpp)
- **State Coordinator**: [PlayerStateCoordinator.hpp](file:///Users/ashokammineni/video-player/new_2/Player/cpp/PlayerStateCoordinator.hpp) & [PlayerStateCoordinator.cpp](file:///Users/ashokammineni/video-player/new_2/Player/cpp/PlayerStateCoordinator.cpp)

### iOS / tvOS Components (v1.0 Active)
- **Playback Engine Adapter**: [AVPlayerAdapter.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Core/AVPlayerAdapter.h) & [AVPlayerAdapter.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Core/AVPlayerAdapter.mm)
- **Network & DRM Manager**: [NetworkAuthManager.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Network/NetworkAuthManager.h) & [NetworkAuthManager.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Network/NetworkAuthManager.mm)
- **Unified AOT Layout Primitives (`Native*`)**: [NativeButton.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Controls/NativeButton.mm) (also backs `MenuOverlayView`), [NativeScrubber.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Controls/NativeScrubber.mm), [NativeTimeLabel.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Controls/NativeTimeLabel.mm), [NativeTextLabel.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Controls/NativeTextLabel.mm), [NativeContainers.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Controls/NativeContainers.mm), [NativeLayoutResult.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Controls/NativeLayoutResult.mm) (runtime) & [NativeLayoutInflater.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/PlayerTests/NativeLayoutInflater.mm) (`PlayerTests` only)
- **AOT Generated Layout Builder**: `GeneratedPlayerLayout.h` / `.mm` (via [scripts/build-layout.js](file:///Users/ashokammineni/video-player/new_2/Player/scripts/build-layout.js))
- **Menu Overlay View**: [MenuOverlayView.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Common/Menu/MenuOverlayView.h) & [MenuOverlayView.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Common/Menu/MenuOverlayView.mm)
- **Master Overlay Container & Binders**: [ControlLayer.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/ControlLayer.h) & [ControlLayer.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/ControlLayer.mm), [ControlLayerState](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/ControlLayerState.h), [PlaybackControlsBinder](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/PlaybackControlsBinder.h), [ChromeControlsBinder](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/ChromeControlsBinder.h), [TimelineBinder](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/TimelineBinder.h), [SettingsMenuCoordinator](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/SettingsMenuCoordinator.h)
- **Orientation & Fullscreen**: [OrientationManager.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/OrientationManager.h)
- **Root Native View**: [RCTVideoPlayer.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/RCTVideoPlayer.mm)

### Android / Android TV Components (v1.0 Active)
- **C++ JNI Bridge**: [PlayerStateCoordinatorJni.cpp](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/jni/PlayerStateCoordinatorJni.cpp) & [CMakeLists.txt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/jni/CMakeLists.txt)
- **Coordinator Facade**: [PlayerStateCoordinator.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/core/PlayerStateCoordinator.kt), [PlaybackState.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/core/PlaybackState.kt), & [PlaybackEventTracker.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/core/PlaybackEventTracker.kt)
- **Network & DRM Manager**: [NetworkAuthManager.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/network/NetworkAuthManager.kt) & [DrmConfig.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/network/DrmConfig.kt)
- **Unified AOT Layout Primitives (`Native*`)**: [NativeButton.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/controls/NativeButton.kt) (also backs `MenuOverlayView`), [NativeScrubber.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/controls/NativeScrubber.kt), [NativeTimeLabel.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/controls/NativeTimeLabel.kt), [NativeTextLabel.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/controls/NativeTextLabel.kt), [NativeContainers.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/controls/NativeContainers.kt), [NativeLayoutResult.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/layout/NativeLayoutResult.kt) (runtime) & [NativeLayoutInflater.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/test/java/com/player/ui/layout/NativeLayoutInflater.kt) (`test` source set only)
- **AOT Generated Layout Builder**: `GeneratedPlayerLayout.kt` (via [scripts/build-layout.js](file:///Users/ashokammineni/video-player/new_2/Player/scripts/build-layout.js))
- **Menu Overlay & Item**: [MenuItem.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/common/menu/MenuItem.kt) & [MenuOverlayView.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/common/menu/MenuOverlayView.kt)
- **Master Overlay Container & Binders**: [ControlLayer.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/ControlLayer.kt), [ControlLayerState.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/layers/ControlLayerState.kt), [PlaybackControlsBinder.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/layers/PlaybackControlsBinder.kt), [ChromeControlsBinder.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/layers/ChromeControlsBinder.kt), [TimelineBinder.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/layers/TimelineBinder.kt), [SettingsMenuCoordinator.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/layers/SettingsMenuCoordinator.kt)
- **ExoPlayer Wrapper & Surface Host**: [BasePlayer.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/videoplayer/BasePlayer.kt) & [VideoSurfaceContainer.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/videoplayer/VideoSurfaceContainer.kt)
- **Root View & Manager**: [ReactVideoPlayer.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ReactVideoPlayer.kt) & [ReactVideoPlayerManager.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ReactVideoPlayerManager.kt)

### React Native Fabric Components & Exports (v1.0 Active)
- **Component Root**: [src/index.tsx](file:///Users/ashokammineni/video-player/new_2/Player/src/index.tsx) (`<VideoPlayer />`)
- **Fabric Component Spec**: [VideoPlayerNativeComponent.ts](file:///Users/ashokammineni/video-player/new_2/Player/specs/VideoPlayerNativeComponent.ts)
- **Sample Application**: [App.tsx](file:///Users/ashokammineni/video-player/new_2/Player/App.tsx)

---

## 4. Post-v1.0 Roadmap Architecture Specifications (Planned for v2.0+)

The following subsystem specifications are designed and scheduled for upcoming releases:

- **Analytics & Telemetry Subsystem**: [analytics_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/analytics_arch.md) (QoE metrics, `AnalyticsCoordinator`, plugins)
- **Custom Layout Builder Subsystem**: [native_layout_engine_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/native_layout_engine_arch.md) (Active AOT compiler + `enableCustomLayout`), [layout_builder_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/layout_builder_arch.md) & [sdui_layout_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/sdui_layout_arch.md) (v2.0 runtime OTA extensions)
- **Optional Pluggable Codecs & Decoders**: [pluggable_codecs_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/pluggable_codecs_arch.md) (Build-time consumer opt-in, Android Media3 extensions, iOS fallback engine adapter, runtime `decoderMode`)
