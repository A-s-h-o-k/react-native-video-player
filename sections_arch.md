# Section Layout Architecture Specification (`sections_arch.md`)

## 1. Overview & Purpose

The **Section Layout Architecture** defines the structure, hierarchy, and communication contracts of the custom video player controls overlay. 

Instead of building a single, monolithic control overlay file, the controls are decomposed into **three modular, pluggable sections** managed by a master container (`ControlLayer`):

1. **Top Zone (`top_bar` — previously `TopSection`)**: Header area for navigation, metadata, and secondary actions.
2. **Center Zone (`center_controls` — previously `CenterSection`)**: Primary playback interaction zone (Rewind, Play/Pause, Fast Forward).
3. **Bottom Zone (`bottom_bar` — previously `BottomSection`)**: Timeline zone for time tracking, progress scrubbing, and fullscreen toggles.

---

## 2. Structural Hierarchy Diagram

```mermaid
graph TD
    subgraph Master_Container ["ControlLayer (Master Overlay View)"]
        GestureRecognizer["Tap Gesture Recognizer (Toggle Visibility)"]
        AutoHideTimer["Auto-Hide Inactivity Timer (5.0s)"]
        MasterStack["Vertical UIStackView / LinearLayout"]

        subgraph Section_1 ["1. top_bar (Default AOT Zone)"]
            BackBtn["Back Button"]
            TitleLabel["Title / Episode Label"]
            ActionBtns["Settings / Audio / CC Buttons"]
        end

        subgraph Section_2 ["2. center_controls (Default AOT Zone)"]
            RewindBtn["Rewind Button (15s)"]
            PlayPauseBtn["Play / Pause Button (Large)"]
            ForwardBtn["Forward Button (15s)"]
        end

        subgraph Section_3 ["3. bottom_bar (Default AOT Zone)"]
            CurrentTime["Current Time Label (00:00)"]
            ScrubberBar["60fps Scrubber (UISlider / SeekBar)"]
            DurationTime["Duration Label (45:10)"]
            FullscreenBtn["Fullscreen Toggle Button"]
        end
    end

    %% Containment
    GestureRecognizer --> MasterStack
    AutoHideTimer --> MasterStack
    MasterStack --> Section_1
    MasterStack --> Section_2
    MasterStack --> Section_3

    %% Section elements
    Section_1 --> BackBtn
    Section_1 --> TitleLabel
    Section_1 --> ActionBtns

    Section_2 --> RewindBtn
    Section_2 --> PlayPauseBtn
    Section_2 --> ForwardBtn

    Section_3 --> CurrentTime
    Section_3 --> ScrubberBar
    Section_3 --> DurationTime
    Section_3 --> FullscreenBtn
```

---

## 3. Section Roles & Responsibilities

| Section | Layout Type | Primary Contents | User Interaction & Events |
| :--- | :--- | :--- | :--- |
| **`top_bar` (retired `TopSection`)** | Horizontal Stack (`NativeRow`) | • Back / Dismiss `NativeButton` (`btn_back`)<br>• Video title (`video_title` via `NativeTextLabel`)<br>• Captions (`btn_captions`) & Settings (`btn_settings`) | Tap back to exit, tap settings to open menu overlay |
| **`center_controls` (retired `CenterSection`)** | Horizontal Centered Cluster (`NativeCenterCluster`) | • Rewind `NativeButton` (`btn_rewind`)<br>• Play/Pause `NativeButton` (`btn_play_pause`, Large)<br>• Forward `NativeButton` (`btn_forward`) | Immediate playback toggling and fixed-step seeking |
| **`bottom_bar` (retired `BottomSection`)** | Horizontal Stack (`NativeRow`) | • Current elapsed `NativeTimeLabel` (`label_current_time`)<br>• High-precision `NativeScrubber` (`timeline_scrubber`)<br>• Duration `NativeTimeLabel` (`label_duration`)<br>• Fullscreen toggle `NativeButton` (`btn_fullscreen`, hidden until `showFullscreenButton`) | Real-time continuous scrub seeking, fullscreen toggle, and `onFullscreenChange` native events |

---

## 4. Decoupled Communication Architecture (Delegate / Listener)

To prevent circular dependencies, tight coupling, and compiler errors, **sections never import their parent container or the playback engine directly**. They communicate purely through protocols/interfaces:

```mermaid
sequenceDiagram
    autonumber
    participant Button as NativeButton ("player:togglePlay")
    participant Layer as ControlLayer (Action Bus & Lifecycle)
    participant Binder as PlaybackControlsBinder
    participant Coordinator as PlayerStateCoordinator (C++)

    Note over Button, Coordinator: User Taps Play/Pause Button
    Button->>Layer: onTap -> handleAction("player:togglePlay", controlIdentifier)
    Layer->>Layer: Reset Auto-Hide Inactivity Timer (5.0s)
    Layer->>Binder: handleAction / triggerTogglePlayPause(...)
    Binder->>Coordinator: requestTogglePlayPause()
    Coordinator-->>Layer: IPlayerStateObserver::onStateChanged(...)
    Layer->>Binder: syncPlayState(state, activeLayoutResult)
    Binder->>Binder: O(1) lookup via layout.buttonsForAction("player:togglePlay")
    Binder-->>Button: Update icon & A11y label/hint
```

### Modular Binder & Action Bus Architecture (Option B)

Previously, iOS (`CenterSectionDelegate`, `TopSectionDelegate`, `BottomSectionDelegate`) and Android (`CenterSectionListener`, `TopSectionListener`, `BottomSectionListener`) dispatched events separately per section. In the modularized Unified AOT architecture, `ControlLayer` holds shared overlay state in `ControlLayerState` and delegates view binding/syncing via `buttonsByAction` $O(1)$ lookup across 4 focused components:

1. **`PlaybackControlsBinder`**: Binds and syncs `"player:togglePlay"` (Play/Pause/Replay), `"player:rewind15"`, `"player:forward15"`, `"player:toggleMute"` (`requestMute` + `onMuteChanged`), `skipInterval`, and `showRewind`/`Forward`/`PlayPauseButton`.
2. **`ChromeControlsBinder`**: Binds and syncs dynamic `"title"` slots (`NativeTextLabel` where `isDynamicTitle == true`, leaving `"text"` pills untouched), `"player:back"`, `"player:captions"`, `"player:settings"`, and `showSettingsButton`.
3. **`TimelineBinder`**: Binds and syncs `timeLabels`, `scrubbers` (3-phase scrubbing), high-frequency `updateTime` / `updateBuffer`, `"player:fullscreen"`, `showFullscreenButton`, theme tokens (`accentColor`, `trackColor`, `bufferColor`), and custom `sliderThumb` graphics.
4. **`SettingsMenuCoordinator`**: Owns the `MenuItem` hierarchy (playback speed + resize mode) and `MenuOverlayView` presentation.

Any button whose `actionIdentifier` is not one of the 8 built-in `player:*` actions is forwarded out of `ControlLayer` via `onCustomActionRequested(action, controlId)` to the React Native **`onCustomAction`** callback (`{ action, controlId }`).

---

## 5. Master Container Responsibilities (`ControlLayer`)

The `ControlLayer` is the coordinating surface that sits on top of the native video render layer (`AVPlayerLayer` or `PlayerView`), implementing the base overlay architecture detailed in [base_layout_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/base_layout_arch.md):

1. **Auto-Hide Inactivity Timer**:
   - When the user taps the screen, controls animate to `alpha = 1.0`.
   - A 5.0-second timer is scheduled.
   - If no interaction occurs and video is playing, controls smoothly fade out to `alpha = 0.0`.
   - Any touch or button click cancels and reschedules the timer.
2. **Gesture Management**:
   - Handles background taps to toggle controls visibility.
   - Passes touches through to section buttons without delay.
3. **Layout Distribution**:
   - Manages top, center, and bottom vertical distribution using Auto Layout constraints.

---

## 6. TV Remote & D-pad Focus Flow (Apple TV & Android TV)

For 10-foot viewing experiences, the sections form a natural 2D navigation grid:

> **Architectural Unification Note**: Standalone `TopSection`, `CenterSection`, and `BottomSection` classes have been **retired and unified** into the AOT layout template engine (`src/default-player-layout.json` $\to$ `GeneratedPlayerLayout.*` $\to$ `ControlLayer.*` + focused binders). All 8 built-in actions (`player:back`, `player:captions`, `player:settings`, `player:rewind15`, `player:togglePlay`, `player:forward15`, `player:toggleMute`, `player:fullscreen`), custom actions (`custom:*` $\to$ `onCustomAction`), and 3-phase scrub callbacks route through `NativeLayoutResult` (`buttonsByAction`) inside `ControlLayer` and its binders rather than section delegate/listener interfaces.

```
        ┌────────────────────────────────────────────────────────┐
        │ [Back]                      [Title]     [CC] [Settings] │  top_bar
        └───────────────────────────▲────────────────────────────┘
                                    │ (D-pad Up / Down)
        ┌───────────────────────────▼────────────────────────────┐
        │         [Rewind]         [Play/Pause]       [Forward]  │  center_controls
        │                            (Default)                   │
        └───────────────────────────▲────────────────────────────┘
                                    │ (D-pad Up / Down)
        ┌───────────────────────────▼────────────────────────────┐
        │ [00:00]        [══════════●══════════] [01:30]  [FS]   │  bottom_bar
        └────────────────────────────────────────────────────────┘
```

1. **Default Focus**: When controls appear, focus defaults to the **Center Play/Pause button**.
2. **Vertical Navigation**: Pressing D-pad Up moves focus from Center to Top; pressing D-pad Down moves focus to the Bottom timeline.
3. **Horizontal Navigation**: Moving Left/Right stays within the active row/cluster.

---

## 7. Cross-Platform Class Mapping (Unified AOT Engine & Binders)

| Component / Role | iOS / tvOS Implementation | Android / Android TV Implementation |
| :--- | :--- | :--- |
| **Master Container** | [ControlLayer.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/ControlLayer.h) / [ControlLayer.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/ControlLayer.mm) | [ControlLayer.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/ControlLayer.kt) |
| **Shared State Snapshot** | [ControlLayerState.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/ControlLayerState.h) / [ControlLayerState.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/ControlLayerState.mm) | [ControlLayerState.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/layers/ControlLayerState.kt) |
| **Playback & Mute Binder** | [PlaybackControlsBinder.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/PlaybackControlsBinder.h) / `.mm` | [PlaybackControlsBinder.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/layers/PlaybackControlsBinder.kt) |
| **Chrome & Title Binder** | [ChromeControlsBinder.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/ChromeControlsBinder.h) / `.mm` | [ChromeControlsBinder.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/layers/ChromeControlsBinder.kt) |
| **Timeline & Theme Binder** | [TimelineBinder.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/TimelineBinder.h) / `.mm` | [TimelineBinder.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/layers/TimelineBinder.kt) |
| **Settings Menu Coordinator** | [SettingsMenuCoordinator.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/SettingsMenuCoordinator.h) / `.mm` | [SettingsMenuCoordinator.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/layers/SettingsMenuCoordinator.kt) |
| **Default / Custom Schema** | [src/default-player-layout.json](file:///Users/ashokammineni/video-player/new_2/Player/src/default-player-layout.json) $\to$ `GeneratedPlayerLayout.mm` | [src/default-player-layout.json](file:///Users/ashokammineni/video-player/new_2/Player/src/default-player-layout.json) $\to$ `GeneratedPlayerLayout.kt` |
| **Layout Engine & Indexer** | [NativeLayoutInflater.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Controls/NativeLayoutInflater.h) / `.mm` | [NativeLayoutInflater.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/layout/NativeLayoutInflater.kt) |
| **Native Primitives** | `NativeButton`, `NativeScrubber`, `NativeTimeLabel`, `NativeTextLabel`, `NativeContainers` | `NativeButton`, `NativeScrubber`, `NativeTimeLabel`, `NativeTextLabel`, `NativeContainers` |
| **Menu Button Primitive** | [CommonButton.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Common/CommonButton.h) / [CommonButton.m](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Common/CommonButton.m) | [CommonButton.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/common/CommonButton.kt) |

---

## 8. Current Implementation Status

- [x] **Standalone Sections Retired (`TopSection`, `CenterSection`, `BottomSection`)**: Replaced duplicated imperative layout code with unified AOT layout templates compiled via [scripts/build-layout.js](file:///Users/ashokammineni/video-player/new_2/Player/scripts/build-layout.js).
- [x] **Default Template (`enableCustomLayout={false}`)**: [default-player-layout.json](file:///Users/ashokammineni/video-player/new_2/Player/src/default-player-layout.json) defines `top_bar` (`btn_back`, `video_title`, `btn_captions`, `btn_settings`), `center_controls` (`btn_rewind`, `btn_play_pause` with Ended Replay state, `btn_forward`), and `bottom_bar` (`label_current_time`, `timeline_scrubber`, `label_duration`, `btn_fullscreen`).
- [x] **Modular Master ControlLayer & Binders (iOS / tvOS)**: [ControlLayer.h](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/ControlLayer.h) & [ControlLayer.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Layers/ControlLayer/ControlLayer.mm) — manages `defaultLayoutResult` & `customLayoutResult`, delegates playback/mute, chrome/title, timeline, and settings menu binding across focused binders using `buttonsByAction` $O(1)$ lookups, forwards `onCustomActionRequested`, pins inside `safeAreaLayoutGuide`, preserves gradient contrast scrims, and enforces 5s auto-hide with pause/scrub/menu immunity + interaction timer reset.
- [x] **Modular Master ControlLayer & Binders (Android / Android TV)**: [ControlLayer.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ui/ControlLayer.kt) — manages `defaultLayoutResult` & `customLayoutResult`, delegates to Kotlin binders under `com.player.ui.layers`, syncs `"player:toggleMute"` via `PlayerStateCoordinator.requestMute` JNI, forwards `onCustomActionRequested`, preserves gradient contrast scrims and `CompositeTouchDelegate` 48dp hit targets, and enforces 5s auto-hide + live playback/time/mute sync.
- [x] **Partial `"sections"` Overrides, Pill Containers & Custom Actions**: Project-root `player-layout.json` supports overriding individual zone IDs (`"top_bar"`, `"center_controls"`, `"bottom_bar"`) or setting zones to `null` to omit them, pill/card `style` (`backgroundColor`, `cornerRadius`, `borderColor`, `borderWidth`) on containers, static `"text"` vs. dynamic `"title"` labels (`isDynamicTitle`), built-in `"player:toggleMute"`, and Fabric `onCustomAction`.
- [x] **Controlled & Native Immersive Fullscreen**: Full bidirectional synchronization between consumer React Native props (`fullscreen`, `onFullscreenChange`) and native layers (`setFullscreen:` in `ControlLayer`, `RCTVideoPlayer`, and `ReactVideoPlayer`). Toggles native landscape orientation (`UIWindowSceneGeometryPreferencesIOS` / `SCREEN_ORIENTATION_SENSOR_LANDSCAPE`) and immersive system bar visibility (`WindowInsetsControllerCompat`).

---

## 9. Relationship to Template Architecture

The unified AOT engine bridges turnkey and custom UI seamlessly:
1. **Turnkey Native Integration**: `ControlLayer` mounts `defaultLayoutResult` (`enableCustomLayout={false}`) by default with zero runtime JSON parsing overhead and identical safe-area positioning and gradient scrims.
2. **Template Customization (`"root"` or `"sections"`)**: Setting `enableCustomLayout={true}` switches `ControlLayer` to `customLayoutResult` (compiled from root `player-layout.json`, or falling back cleanly to the Default Template if absent), preserving all active playback/mute state, theme tokens, and runtime Fabric props. In `"sections"` mode, `resolveCustomLayout` merges custom `"theme"` tokens and replaces/removes matched zone IDs (`"top_bar"`, `"center_controls"`, `"bottom_bar"`) inside `default-player-layout.json` without rewriting unaffected zones.

---

## 10. Customizable Control Props & Theming Integration (v1.0.0)

`ControlLayer` and its binders propagate declarative styling tokens and runtime props across whichever AOT template (`defaultLayoutResult` or `customLayoutResult`) is active:

- **Timeline & Bottom Controls**:
  - `sliderThumb`: Custom graphic replacing default slider thumb notch (`UISlider.setThumbImage:forState:` on iOS, `SeekBar.thumb = drawable` on Android).
  - `accentColor`: Sets thumb tint and active progress track tint (`tintColor` / `thumbTintList`, `progressTintList`).
  - `trackColor`: Sets inactive track background tint.
  - `bufferColor`: Sets buffered chunk bar tint.
  - `fullscreenEnter` & `fullscreenExit`: Custom replaceable icons.
- **Center Playback & Audio Controls**:
  - `play`, `pause`, `replay`, `rewind`, `forward`, `mute`, `unmute`: Custom replaceable button icons (`icons` map).
  - `muted`: Synchronizes audio mute state and any `"player:toggleMute"` UI buttons (`ic_volume_off` / `ic_volume_up` fallback).
  - `skipInterval`: Configurable rewind/forward jump step in seconds (default: 15).
  - `showRewindButton`, `showForwardButton`, `showPlayPauseButton`: Individual button visibility toggles.
- **Top Bar & Custom Controls**:
  - `title`: Populates dynamic `NativeTextLabel` instances (`"type": "title"`, `isDynamicTitle = true`), leaving static `"type": "text"` badge/pill labels intact.
  - `showSettingsButton`: Toggle visibility of settings gear button (default: `true`).
  - `settings`, `back`, `captions`: Custom replaceable icons in the `icons` map.
  - `onCustomAction`: Receives `{ action, controlId }` from any custom button (`"action": "custom:*"` or non-built-in action).
- **`ControlLayer` Behavior**:
  - `autoHideTimeout`: Dynamic inactivity auto-hide duration in milliseconds (default: 5000, 0 = always visible).
  - `controls`: Complete native overlay visibility toggle (set `false` for headless mode).
  - `enableCustomLayout`: Switches between bundled Default Template (`false`) and AOT Custom Template (`true`).
  - `readFromJson`: Auto-loads bundled `default-player-config.json` via Metro at build time.

---

## 11. Reusable Data-Driven Menu Overlay (`MenuOverlayView`)

The **Menu Overlay** subsystem provides an extensible, reusable modal sheet/card designed for overlaying settings, audio track pickers, and playback options without touching core player playback loops:

### Architecture & Components
- **Data Model (`MenuItem`)**: Pure data-driven model containing `id`, `title`, `subtitle`, `icon`, `isSelected` checkmark state, optional nested `subItems` (for hierarchical drill-down menus), and an `onSelect` callback block/closure.
- **Presentation & Navigation**:
  - **Header Bar**: Displays current title, back button (when navigated into submenus), and close button.
  - **Navigation Stack**: Pushing a menu item with `subItems` pushes a new page onto the stack with smooth cross-dissolve animation; tapping the back button pops the stack.
  - **Auto-Hide Immunity**: While any menu is presented, the master `ControlLayer` invalidates the auto-hide timer, ensuring the menu remains visible while the user deliberates.
- **tvOS & Android TV Focus**:
  - Full D-pad traversal across menu rows.
  - Visual focus scaling (1.03x with bright accent / white background highlight).
  - Remote BACK key pops submenu or dismisses overlay.
- **Settings Wireup (`player:settings`)**:
  - **Playback Speed**: 0.5x, 0.75x, 1.0x (Normal), 1.25x, 1.5x, 2.0x. Selecting an option immediately invokes `requestPlaybackRate(rate)` on the C++ `PlayerStateCoordinator` and notifies `MediaSessionManager`.
  - **Video Options**: Fit (Contain), Zoom/Fill (Cover), Stretch (Fill Screen), dynamically updating video layer gravity / resize mode.




