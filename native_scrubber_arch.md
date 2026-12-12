# Universal Native Scrubber Architecture (`native_scrubber_arch.md`)

## 1. Overview & Core Philosophy

`NativeScrubber` is the universal, high-performance timeline progress bar and scrubbing control for the React Native video player on iOS (UIKit / CoreAnimation / AutoLayout) and Android (View / Animator / Material).

By subclassing `NativeBaseControl`, **`NativeScrubber` inherits 100% of the foundational touch expansion, theme token observation, and auto-hide bus interaction hooks with zero duplicated code**.

### Key Capabilities:
1. **Universal Hit-Target Expansion ($\ge 44\text{pt}$ Apple / $\ge 48\text{dp}$ Android)**:
   - Even when the visual timeline track is thin ($3.0\text{pt/dp}$), the interactive hit target automatically expands symmetrically to $\ge 44\text{pt}$ (iOS) and $\ge 48\text{dp}$ (Android) via `pointInside:withEvent:` and `TouchDelegate`, preventing missed taps and frustrating drag slips.
2. **Auto-Hide Scrub Immunity (`NativeImmunityModeWhileActive`)**:
   - Declares `immunityMode = NativeImmunityModeWhileActive`.
   - When the user touches down or drags the scrubber, it notifies the auto-hide bus to **freeze the 5-second countdown**.
   - When the user releases the thumb, the 5-second countdown restarts cleanly.
3. **Dual-Track Buffer & Playback Visualization**:
   - **Primary Progress Track**: Visualizes current elapsed playback position ($0.0 \dots 1.0$), tinted with `theme.accentColor` or white.
   - **Secondary Buffer Track**: Visualizes network preloaded chunks ($0.0 \dots 1.0$), tinted with `theme.bufferColor`.
   - **Background Track**: Unplayed duration, tinted with `theme.trackColor`.
4. **60/120 FPS Jitter-Free 3-Phase Scrub Engine**:
   - Fires discrete callbacks: `onScrubStart`, `onScrubUpdate(timeSeconds)`, and `onScrubEnd(timeSeconds)`.
   - Directly bridges to C++ `PlayerStateCoordinator` without JS bridge latency or React state thrashing.
5. **Dynamic Thumb Notch & Custom Asset Sizing**:
   - Supports circular thumb notch with customizable diameter (default $12\text{pt/dp}$), or custom image source (`sliderThumb`).
6. **Full Accessibility (A11y)**:
   - VoiceOver / TalkBack `Adjustable` trait (`accessibilityTraits = UIAccessibilityTraitAdjustable`).
   - Supports swipe up/down or volume keys to seek in discrete steps (e.g. 10s intervals).

---

## 2. Architecture & Class Hierarchy

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                        SHARED NATIVE BASE CONTROL (NativeBaseControl)                  │
│                                                                                        │
│  • iOS: Subclass of UIControl (Supports native target/action, tracking, & tvOS focus)  │
│  • Android: Subclass of FrameLayout (Supports click listeners, ripples, & TV focus)    │
│                                                                                        │
│  ┌────────────────────────┐  ┌────────────────────────┐  ┌────────────────────────┐    │
│  │ Hit-Target Expansion   │  │ Theme Token Injection  │  │ Auto-Hide Bus Hook     │    │
│  │ (Apple 44pt / Android) │  │ (applyThemeTokens:)    │  │ (ImmunityWhileActive)  │    │
│  └────────────────────────┘  └────────────────────────┘  └────────────────────────┘    │
└───────────────────────────────────────────┬────────────────────────────────────────────┘
                                            │
                                            │ Extends (Inherits touch expansion & auto-hide)
                                            ▼
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                              NativeScrubber (NativeScrubber)                           │
│                                                                                        │
│  ┌──────────────────────────────────────────────────────────────────────────────────┐  │
│  │ 1. Dual-Track Visualization: Primary Played Track + Secondary Buffer Track       │  │
│  │ 2. 60/120 FPS Scrub Engine: onScrubStart, onScrubUpdate, onScrubEnd              │  │
│  │ 3. Immunity Control: Freezes ControlLayer timer during active scrub gesture       │  │
│  │ 4. Thumb Styling: 12pt circular notch or custom asset with accent tint           │  │
│  │ 5. Monospaced Time Formatting: Computes exact seconds from progress * duration   │  │
│  │ 6. Full A11y: UIAccessibilityTraitAdjustable with increment/decrement hooks      │  │
│  └──────────────────────────────────────────────────────────────────────────────────┘  │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 3. Detailed Specifications

### A. Touch Handling & Auto-Hide Immunity Lifecycle

```
[User Touch Down on Scrubber Track]
                │
                ▼
1. NativeScrubber detects touch begin
2. Sets `isScrubbing = YES`
3. Invokes `[self notifyInteractionOccurred]` (Signals auto-hide bus)
4. Fires `onScrubStart(self)` -> C++ coordinator begins scrub phase
5. ControlLayer detects `immunityMode == NativeImmunityModeWhileActive` -> **Frezes 5s timer**
                │
                ▼ (Continuous 60/120 FPS Drag)
6. Scrubber updates thumb & progress bar in real-time
7. Fires `onScrubUpdate(self, timeSeconds)` -> C++ coordinator updates playhead
                │
                ▼ [User Releases Touch / Cancel]
8. Sets `isScrubbing = NO`
9. Fires `onScrubEnd(self, timeSeconds)` -> C++ coordinator executes exact seek & resumes
10. ControlLayer unfreezes timer and starts fresh 5000ms countdown
```

### B. Track Layering & Geometry

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                              Interactive Bounds (Height: 32pt)                         │
│                                                                                        │
│  ┌──────────────────────────────────────────────────────────────────────────────────┐  │
│  │ Background Track (Height: 3pt, Color: theme.trackColor rgba(255,255,255,0.25))   │  │
│  └──────────────────────────────────────────────────────────────────────────────────┘  │
│  ┌────────────────────────────────────────────────────────┐                            │
│  │ Secondary Buffer Track (Height: 3pt, Color: theme.bufferColor rgba(255,255,255,0.45))│
│  └────────────────────────────────────────────────────────┘                            │
│  ┌─────────────────────────┐                                                           │
│  │ Primary Played Track    │ (Height: 3pt, Color: theme.accentColor #E50914)           │
│  └─────────────────────────┘                                                           │
│                            (●) Thumb Notch (Diameter: 12pt, Color: #FFFFFF)            │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 4. Cross-Platform Parity Contract

| Capability | iOS (`NativeScrubber.mm`) | Android (`NativeScrubber.kt`) |
| :--- | :--- | :--- |
| **Superclass** | `NativeBaseControl` (`UIControl`) | `NativeBaseControl` (`FrameLayout`) |
| **Micro-Press** | Disabled (`enablePressPhysics = NO`) | Disabled (`enablePressPhysics = false`) |
| **Immunity Mode**| `NativeImmunityModeWhileActive` | `NativeImmunityMode.WHILE_ACTIVE` |
| **Touch Target** | Inherited from `NativeBaseControl` ($\ge 44\text{pt}$) | Inherited from `NativeBaseControl` ($\ge 48\text{dp}$) |
| **Progress View**| `NativeTrackSlider` (`UISlider` subclass scaling `trackRectForBounds:` to `trackHeight`, continuous, minimumTrackTintColor) on iOS; `UIProgressView` fallback on tvOS | `SeekBar` with dynamic `LayerDrawable` (`trackHeightDp`), oval `GradientDrawable` thumb (`thumbDiameterDp`), and max 1000 |
| **Buffer Track** | `UIProgressView` layered behind slider | `SeekBar.secondaryProgressTintList` |
| **Scrub Events** | `onScrubStart`, `onScrubUpdate`, `onScrubEnd` | `onScrubStart`, `onScrubUpdate`, `onScrubEnd` |
| **Accessibility**| `UIAccessibilityTraitAdjustable` (10s step) | `AccessibilityNodeInfoCompat.ACTION_SCROLL_FORWARD/BACKWARD` |
| **Theme Hook** | Binds `accentColor`, `bufferColor`, `trackColor` | Binds `accentColor`, `bufferColor`, `trackColor` |
