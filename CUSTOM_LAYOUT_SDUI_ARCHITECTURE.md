# Declarative Custom Layout Builder & Server-Driven UI (SDUI) Architecture (`CUSTOM_LAYOUT_SDUI_ARCHITECTURE.md`)

> **Active Implementation Status (`feat/unified-aot-control-layer`)**: On this branch, the custom layout pipeline has been **unified into the 100% Native AOT Layout Engine** ([native_layout_engine_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/native_layout_engine_arch.md), [scripts/build-layout.js](file:///Users/ashokammineni/video-player/new_2/Player/scripts/build-layout.js), `enableCustomLayout`, Option B partial `"sections"` overrides, pill containers, `"player:toggleMute"`, `onCustomAction`, lightweight production `NativeLayoutResult`, and test-only `NativeLayoutInflater`). The historical JSX `src/dynamic/` design below is preserved for v2.0 runtime OTA SDUI reference; `src/dynamic/` is not active in `src/`.
> **Original Design Branch**: `feat/declarative-sdui-layout`  
> **Target Subsystem (Active)**: `scripts/build-layout.js`, `src/default-player-layout.json`, `NativeLayoutResult.*` (runtime) / test-only `NativeLayoutInflater.*`, `ControlLayer.*` + modular binders (`ControlLayerState`, `PlaybackControlsBinder`, `ChromeControlsBinder`, `TimelineBinder`, `SettingsMenuCoordinator`)

---

## 1. What Is Planned (Executive Scope & Architecture)

The goal of this initiative is to deliver **maximum customization** for the React Native Video Player without compromising native 60/120 FPS playback performance, memory safety, or cross-platform parity (iOS, Android, tvOS, Android TV).

### The 3-Tier Execution Model

```
==================================================================================================
                                    DEVELOPER ENTRYPOINTS
==================================================================================================
      [ Tier 1: Turnkey ]            [ Tier 2: Compound JSX ]           [ Tier 3: SDUI Engine ]
  <VideoPlayer videoUrl="..." />    <VideoPlayer.Root>                 <VideoPlayer
                                      <VideoPlayer.Surface />            videoUrl="..."
                                      <VideoPlayer.Overlay>              layout={schema} // or layoutUrl
                                        <TopBar>...</TopBar>           />
                                      </VideoPlayer.Overlay>
                                    </VideoPlayer.Root>
               │                              │                                    │
               ▼                              ▼                                    ▼
┌──────────────────────────────┐ ┌──────────────────────────────┐ ┌──────────────────────────────┐
│ Default Native ControlLayer  │ │ Compound Primitives Tree     │ │ SDUI Dynamic Layout Inflater │
│ (0ms Parse, Zero JS Jitter)  │ │ (Code-First Custom UI)       │ │ (Schema-First Remote UI)     │
└──────────────┬───────────────┘ └──────────────┬───────────────┘ └──────────────┬───────────────┘
               │                                │                                │
               └────────────────────────────────┼────────────────────────────────┘
                                                ▼
┌────────────────────────────────────────────────────────────────────────────────────────────────┐
│                             VideoPlayerContext & Headless Hooks                                │
│       (`useVideoControls`, `useVideoTimeline`, `useVideoAudio`, `useVideoFullscreen`)          │
└───────────────────────────────────────────────┬────────────────────────────────────────────────┘
                                                ▼
┌────────────────────────────────────────────────────────────────────────────────────────────────┐
│                          Shared Cross-Platform C++ Core (cpp/)                                 │
│             • PlayerStateCoordinator.cpp   • 3-Phase Jitter-Free Scrub Engine                  │
│             • Deterministic State Machine  • Thread-Safe Observer Bus (std::weak_ptr)          │
└────────────────────────────────────────────────────────────────────────────────────────────────┘
```

1. **Tier 1: Turnkey Native (Default)**:
   * 0ms parse overhead, 0KB extra schema bundle footprint.
   * Directly activates the native `ControlLayer` (`ControlLayer.mm` / `ControlLayer.kt`).
2. **Tier 2: Compound Headless Components (Code-First)**:
   * Modular JSX primitives: `<VideoPlayer.Root>`, `<VideoPlayer.Surface>`, `<VideoPlayer.Overlay>`, `<VideoPlayer.Row>`, `<VideoPlayer.Column>`, `<VideoPlayer.Center>`, `<VideoPlayer.PlayPauseButton>`, `<VideoPlayer.Scrubber>`, `<VideoPlayer.TimeDisplay>`, etc.
   * High-performance headless hooks (`useVideoTimeline`, `useVideoControls`, `useVideoAudio`).
3. **Tier 3: Server-Driven UI (SDUI) Engine (Data-First)**:
   * Universal `LayoutNode` Abstract Syntax Tree (AST) supporting remote over-the-air (OTA) layouts.
   * Safe, zero-allocation **Expression Engine** evaluating dynamic tokens (`${playback.currentTimeFormatted}`) and conditional rendering (`visibleIf: "player.isLive == true"`).
   * **Action Dispatcher** coordinating native playback actions (`player:seek`, `player:togglePlay`) and host app actions (`custom:like`, `custom:open_comments`).
   * Extensible **Component Registry** allowing developers to register and render custom UI widgets.

---

## 2. Mandatory Rules & Architectural Principles

All code and documents in this branch must strictly adhere to the project rules defined in [AGENTS.md](file:///Users/ashokammineni/video-player/new_2/Player/AGENTS.md):

### A. Strict Invariance Rules
* **Rule 4 (Section Layout & Positioning Invariance)**: Never alter, adjust, refactor, or displace the layout, coordinate positioning, constraints, margins, paddings, anchors, or safe-area insets of any existing native controls (`top_bar`, `center_controls`, `bottom_bar` — previously `TopSection`, `CenterSection`, `BottomSection` — `ControlLayer`, Menu overlays) without explicit prior confirmation and approval.
* **Rule 5 (ControlLayer & Video Renderer Alignment Invariance)**: The `ControlLayer` and the native video renderer surface (`AVPlayerLayer` on iOS, `VideoSurfaceContainer` / `SurfaceView` on Android) must always attach at the exact same origin point and share identical coordinate bounds.

### B. Core Engineering Principles
1. **Cross-Platform (Mobile & TV First)**: Full support for iOS, Android, tvOS, and Android TV / Fire TV, including remote D-pad focus traversal and minimum hit targets ($\ge 44\times 44\text{pt}$ Apple, $\ge 48\times 48\text{dp}$ Android).
2. **Dual-Lane Performance Loop (60/120 FPS Zero Jitter)**:
   * **Lane 1 (High-Frequency Native/Worklet Loop)**: Scrubbing, thumb dragging, and timecode progress bind directly to native shared values / C++ coordinator.
   * **Lane 2 (Low-Frequency React State)**: React re-renders and SDUI evaluations occur only on discrete lifecycle transitions (play/pause, buffering, track changes, overlay toggle).
3. **DRY & Zero Primitive Duplication**: Both Tier 2 compound components and Tier 3 SDUI inflate the exact same underlying primitives.
4. **Accessibility (A11y)**: Proper accessibility labels, roles, traits, dynamic state announcements ("Playing", "Paused", "Seeking to 1 minute 30 seconds"), and high contrast scrims.
5. **Living Architecture Documentation**: Every new component or subsystem **must have a dedicated `.md` architecture file** created and maintained alongside the code.

---

## 3. Required Directory Structure & Conventions

All new components, hooks, schemas, and parsers must follow this directory structure:

```
src/dynamic/
├── context/
│   ├── VideoPlayerContext.tsx        # React Context bridging native C++ events & ref commands
│   └── useVideoPlayer.ts             # Headless hooks (useVideoTimeline, useVideoControls, etc.)
├── primitives/
│   ├── Buttons.tsx                   # PlayPauseButton, RewindButton, ForwardButton, FullscreenButton, CustomButton
│   ├── Scrubber.tsx                  # Dual-track scrubber bar, scrub preview, buffer visualization
│   ├── TimeDisplay.tsx               # Monospaced CurrentTime, Duration, RemainingTime, TimeDisplay
│   └── Containers.tsx                # PlayerOverlay, Row, Column, Center, Spacer, Slot
├── sdui/
│   ├── types.ts                      # LayoutNode, ElementType, NodeStyle, NodeAction, SDUISchema
│   ├── ExpressionEvaluator.ts        # Zero-alloc safe evaluator for `visibleIf` and token strings
│   ├── ActionDispatcher.ts           # Unified action bus (player:* and custom:* triggers)
│   └── LayoutParser.tsx              # Recursive AST inflater with ErrorBoundary and fallback
├── registry.ts                       # Component registry & extensible registerCustomComponent API
└── index.ts                          # Public module exports
```

---

## 4. Live Work Progress & Task Status Tracker

### Milestone Matrix

| Phase | Description | Target Files | Status | Completion Date |
| :---: | :--- | :--- | :---: | :---: |
| **Phase 1** | **Headless Context & State Bus** | `src/dynamic/context/*`, `video_player_context_arch.md` | `[COMPLETED]` | 2026-11-21 |
| **Phase 2** | **Compound UI Primitives Catalog** | `src/dynamic/primitives/*`, `dynamic_primitives_arch.md` | `[COMPLETED]` | 2026-11-21 |
| **Phase 3** | **SDUI Core Engine & Inflater** | `src/dynamic/sdui/*`, `src/dynamic/registry.tsx`, `sdui_layout_arch.md` | `[COMPLETED]` | 2026-11-21 |
| **Phase 4** | **Fast-Path Bridge & Prop Integration** | `src/index.tsx`, `src/dynamic/index.ts` | `[COMPLETED]` | 2026-11-21 |
| **Phase 5** | **Documentation, Sync & Verification** | `TASK_STATUS.md`, `USAGE_GUIDE.md`, `quick-ref.md`, Jest & TS compile | `[COMPLETED]` | 2026-11-21 |
| **Phase 6** | **AOT Build-Time Native Layout & enableCustomLayout** | `scripts/build-layout.js`, `GeneratedPlayerLayout.*`, `ControlLayer.*`, `specs/VideoPlayerNativeComponent.ts` | `[COMPLETED]` | 2026-11-28 |

### Detailed Implementation Checklist

- [x] Create feature branch: `feat/declarative-sdui-layout`.
- [x] Initialize master architecture & rules document: `CUSTOM_LAYOUT_SDUI_ARCHITECTURE.md`.
- [x] Create dedicated component specification documents:
  - [x] `video_player_context_arch.md`
  - [x] `dynamic_primitives_arch.md`
  - [x] `sdui_layout_arch.md`
- [x] Implement `src/dynamic/context/VideoPlayerContext.tsx` and `src/dynamic/context/useVideoPlayer.ts`.
- [x] Implement `src/dynamic/primitives/Buttons.tsx`.
- [x] Implement `src/dynamic/primitives/Scrubber.tsx`.
- [x] Implement `src/dynamic/primitives/TimeDisplay.tsx`.
- [x] Implement `src/dynamic/primitives/Containers.tsx`.
- [x] Implement `src/dynamic/sdui/types.ts`.
- [x] Implement `src/dynamic/sdui/ExpressionEvaluator.ts`.
- [x] Implement `src/dynamic/sdui/ActionDispatcher.ts`.
- [x] Implement `src/dynamic/sdui/LayoutParser.tsx`.
- [x] Implement `src/dynamic/registry.tsx`.
- [x] Implement `src/dynamic/index.ts`.
- [x] Update `src/index.tsx` to support `layout`, `layoutUrl`, `onAction`, and compound JSX children.
- [x] Add automated unit test suite: `__tests__/sduiLayout.test.tsx` (5 test suites, 28 tests passing).
- [x] Implement AOT Build-Time Native Layout Generator `scripts/build-layout.js` compiling JSON layout schemas into 100% native Kotlin (`GeneratedPlayerLayout.kt`) and Objective-C++ (`GeneratedPlayerLayout.mm`).
- [x] Expose `enableCustomLayout?: boolean` on Fabric component spec and `<VideoPlayer />` TypeScript wrapper.
- [x] Wire `enableCustomLayout` into native `ControlLayer` across Android and iOS with full C++ coordinator action routing, 3-phase scrub engine integration, periodic time updates, and reactive play/pause icons.
- [x] Verify build, type-check, and unit test suites across TypeScript, Jest, Android Robolectric, and C++ ASan.
- [x] Update `TASK_STATUS.md`, `USAGE_GUIDE.md`, and `quick-ref.md`.

---

## 5. Component Document Map

In strict compliance with the project rule (**"if you are creating a new component i want a clear .md file"**), each subsystem has its own dedicated specification:

1. **[video_player_context_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/video_player_context_arch.md)**: Specifications for `VideoPlayerContext`, state snapshot contracts, and headless hooks (`useVideoControls`, `useVideoTimeline`, `useVideoAudio`, `useVideoFullscreen`, `useVideoOverlay`).
2. **[dynamic_primitives_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/dynamic_primitives_arch.md)**: Specifications for all compound visual and control primitives (`Buttons`, `Scrubber`, `TimeDisplay`, `Containers`).
3. **[sdui_layout_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/sdui_layout_arch.md)**: Specifications for the Server-Driven UI AST schema, Expression Evaluator, Action Dispatcher, Component Registry, and `LayoutParser`.
4. **[native_layout_engine_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/native_layout_engine_arch.md)**: Specifications for the pure native layout engine, AOT compiler (`scripts/build-layout.js`), `GeneratedPlayerLayout`, and `enableCustomLayout` switching.

---

*Last Updated: 2026-11-28 (Wired AOT Generated Custom Layout and enableCustomLayout prop across iOS and Android with 100% test parity)*
