# Universal Native Time Label Architecture (`native_time_label_arch.md`)

## 1. Overview & Core Philosophy

`NativeTimeLabel` is the universal, zero-jitter timecode display component for the React Native video player on iOS (UIKit / CoreAnimation / AutoLayout) and Android (View / Animator / Material).

By extending `NativeBaseControl`, **`NativeTimeLabel` inherits universal hit-target expansion ($\ge 44\text{pt}$ Apple / $\ge 48\text{dp}$ Android), theme token resolution, and auto-hide bus interaction hooks with zero code duplication**.

### Key Architectural Pillars:

1. **Zero Width-Jitter via Tabular Monospaced Figures (`tnum`)**:
   - In proportional fonts, the numeral `1` is significantly narrower than `0` or `8`. As seconds tick (`00:11` $\to$ `00:12`), the label continuously changes width, causing adjacent flex views (such as the scrub bar) to violently jitter and shake every second.
   - **`NativeTimeLabel`** enforces tabular monospaced digits:
     - **iOS**: `[UIFont monospacedDigitSystemFontOfSize:weight:]`
     - **Android**: `Typeface.MONOSPACE` with `paint.fontFeatureSettings = "tnum"`
   - Result: Every digit `0` through `9` has an identical advance width, guaranteeing **$0\text{px}$ width variance**.

2. **5 Declarative Time Display Modes**:
   - **`Elapsed`**: Current playhead position (`01:23` or `1:02:15`).
   - **`Duration`**: Total video length (`12:45` or `--:--` for live streams).
   - **`Remaining`**: Countdown time prefixed with a minus sign (`-04:15`).
   - **`Combined`**: Compact single-label format (`01:23 / 12:45`).
   - **`Live`**: Live stream indicator (`● LIVE` or `● LIVE -00:14`).

3. **Interactive Tap-to-Toggle (Ergonomic UX)**:
   - When `tapToToggle = YES/true`, tapping the label toggles between **`Elapsed`** and **`Remaining`** modes.
   - `NativeTimeLabel` leverages `NativeBaseControl`'s hit-box expansion: even though the visual text may be small ($12\text{pt}$ font), its touch area expands to $\ge 44\times 44\text{pt}$ on Apple and $\ge 48\times 48\text{dp}$ on Android, ensuring effortless tapping.
   - Tap events trigger `notifyInteractionOccurred()`, resetting the 5-second auto-hide timer.

4. **Dynamic Remeasurement & Anti-Clipping**:
   - Content compression resistance and content hugging are pinned to `UILayoutPriorityRequired` horizontally on iOS.
   - When a video crosses 1 hour (`59:59` $\to$ `1:00:00`), starts with $\ge 1\text{ hr}$ duration (`00:00` / `--:--` $\to$ `0:11:15` / `1:01:05`), or toggles to `Remaining`/`Combined`/`Live`, the label invalidates its intrinsic size (`invalidateIntrinsicContentSize` on iOS) or requests parent layout (`requestLayout()` on Android).
   - Because React Native Android's `ReactViewGroup.requestLayout()` is a no-op, both `ReactVideoPlayer` (inline) and `ControlLayer` override `requestLayout()` with a coalesced `measure` + `layout` pass so `bottom_bar` (`NativeRow`) re-measures expanded time labels and shrinks `NativeScrubber` instead of clipping trailing seconds digits.

5. **High-Performance In-Place Integer Formatting**:
   - Updates occur multiple times per second. `NativeTimeLabel` avoids heavy date formatter or regex allocations, using direct integer division:
     $$\text{hours} = \lfloor\frac{s}{3600}\rfloor, \quad \text{mins} = \lfloor\frac{s \pmod{3600}}{60}\rfloor, \quad \text{secs} = \lfloor s \pmod{60}\rfloor$$
   - A string cache compares the newly formatted string against the currently rendered string and skips UI updates if identical.

6. **Natural Language Accessibility (A11y)**:
   - Screen readers announce descriptive spoken words (e.g. *"1 minute 23 seconds elapsed"*, *"4 minutes remaining"*) instead of reading literal punctuation ("zero one colon two three").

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
│  │ (Apple 44pt / Android) │  │ (applyThemeTokens:)    │  │ (notifyInteraction)    │    │
│  └────────────────────────┘  └────────────────────────┘  └────────────────────────┘    │
└───────────────────────────────────────────┬────────────────────────────────────────────┘
                                            │
                                            │ Extends (Inherits touch expansion & theme)
                                            ▼
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                             NativeTimeLabel (NativeTimeLabel)                          │
│                                                                                        │
│  ┌──────────────────────────────────────────────────────────────────────────────────┐  │
│  │ 1. Tabular Monospaced Digit Font (0px Width Jitter)                              │  │
│  │ 2. 5 Modes: Elapsed, Duration, Remaining, Combined, Live                         │  │
│  │ 3. Interactive Tap-to-Toggle (Elapsed <-> Remaining)                             │  │
│  │ 4. Fast In-Place Integer Timecode Formatter with String Caching                  │  │
│  │ 5. Auto-Sizing with UILayoutPriorityRequired Compression Resistance              │  │
│  │ 6. Spoken Natural Language Accessibility Values (VoiceOver / TalkBack)           │  │
│  └──────────────────────────────────────────────────────────────────────────────────┘  │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 3. Formatting Rules Matrix

| Mode | Duration $< 1\text{ hr}$ | Duration $\ge 1\text{ hr}$ | Live Stream | Spoken A11y Format |
| :--- | :--- | :--- | :--- | :--- |
| **`Elapsed`** | `04:15` | `1:04:15` | `04:15` | `X minutes Y seconds elapsed` |
| **`Duration`** | `12:45` | `1:12:45` | `--:--` | `Total duration X minutes Y seconds` |
| **`Remaining`** | `-08:30` | `-1:08:30` | `--:--` | `X minutes Y seconds remaining` |
| **`Combined`** | `04:15 / 12:45` | `1:04:15 / 1:12:45` | `04:15 / Live` | `X minutes of Y minutes` |
| **`Live`** | `● LIVE` | `● LIVE` | `● LIVE -00:15` | `Live broadcast, 15 seconds behind live edge` |

---

## 4. Cross-Platform Parity Contract

| Capability | iOS (`NativeTimeLabel.mm`) | Android (`NativeTimeLabel.kt`) |
| :--- | :--- | :--- |
| **Superclass** | `NativeBaseControl` (`UIControl`) | `NativeBaseControl` (`FrameLayout`) |
| **Monospaced Numeral** | `[UIFont monospacedDigitSystemFontOfSize:weight:]` | `Typeface.MONOSPACE` + `fontFeatureSettings = "tnum"` |
| **Modes** | `NativeTimeLabelMode` (5 enum states) | `NativeTimeLabelMode` (5 enum states) |
| **Tap to Toggle** | `tapToToggle` property toggles Elapsed/Remaining | `tapToToggle` property toggles Elapsed/Remaining |
| **Hit-Box Expansion** | Inherited from `NativeBaseControl` ($\ge 44\text{pt}$) | Inherited from `NativeBaseControl` ($\ge 48\text{dp}$) |
| **Auto-Hide Hook** | Calls `notifyInteractionOccurred()` on tap | Calls `notifyInteractionOccurred()` on tap |
| **Compression Resist** | `setContentCompressionResistancePriority:UILayoutPriorityRequired` | `maxLines = 1, isSingleLine = true, requestLayout()` + coalesced relayout in `ControlLayer` / `ReactVideoPlayer` |
| **Theme Hook** | Binds `theme.textColor` and muted opacity | Binds `theme.textColor` and muted alpha |
| **Accessibility** | `accessibilityValue` spoken sentence | `stateDescription` spoken sentence |
