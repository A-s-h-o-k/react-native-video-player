# Universal Native Button Architecture (`native_buttons_arch.md`)

## 1. Overview & Core Philosophy

`NativeButton` is the universal, high-performance button component for the native video player on iOS (UIKit / CoreAnimation / AutoLayout) and Android (View / Animator / Material).

Instead of reimplementing touch targets, micro-press spring animations, TV D-pad focus scaling, theme tokens, or auto-hide interaction hooks in every button, **`NativeButton` inherits 100% of these capabilities directly from `NativeBaseControl` with zero duplicated styling code**.

`NativeButton` adds rich button-specific capabilities:
1. **Size Presets**: Small ($36\times 36\text{pt}$), Medium ($48\times 48\text{pt}$), Large ($72\times 72\text{pt}$ for play/pause), and Custom auto-sizing.
2. **Style Presets**: `TranslucentCircle` (semi-transparent blurred/tinted container), `Clear` (ghost / icon only), and `Solid` (opaque dark).
3. **Universal Icon Resolution**:
   - iOS: SF Symbols (with configurable point size and font weight).
   - Android: Vector drawables and drawable resource IDs.
   - Cross-Platform: Local filesystem images (`file://` or `/...`), remote network images (`http://`, `https://` with async streaming & caching), and bundle asset identifiers.
   - Graceful system fallback when custom assets are missing.
4. **Badge / Text Overlay**: Optional centered or overlaid text label for playback speed (`1.25x`), seek delta (`15`), or audio track badge.
5. **C++ Action Dispatch & Custom Action Forwarding**: Stores both `actionIdentifier` and `controlIdentifier` so `NativeLayoutResult` (`buttonsByAction` $O(1)$ lookup) and `ControlLayer` binders can synchronize state across playback/UI controls (`player:togglePlay`, `player:rewind15`, `player:forward15`, `player:toggleMute`, `player:fullscreen`, `player:back`, `player:captions`, `player:settings`) and forward custom actions (`custom:*` / non-built-in strings) with `{ action, controlId }` to React Native (`onCustomAction`).
6. **Full Accessibility (A11y)**: Configures VoiceOver / TalkBack button traits, labels, and state descriptions.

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
│  │ Hit-Target Expansion   │  │ Micro-Press Physics    │  │ TV Focus Engine        │    │
│  │ (Apple 44pt / Android) │  │ (0.92x Spring Physics) │  │ (1.15x Scale + Glow)   │    │
│  └────────────────────────┘  └────────────────────────┘  └────────────────────────┘    │
│  ┌────────────────────────┐  ┌────────────────────────┐                                │
│  │ Auto-Hide Bus Hook     │  │ Theme Token Injection  │                                │
│  │ (notifyInteraction)    │  │ (applyThemeTokens:)    │                                │
│  └────────────────────────┘  └────────────────────────┘                                │
└───────────────────────────────────────────┬────────────────────────────────────────────┘
                                            │
                                            │ Extends (0 lines of touch/theme repeated!)
                                            ▼
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                               NativeButton (NativeButton)                              │
│                                                                                        │
│  ┌──────────────────────────────────────────────────────────────────────────────────┐  │
│  │ 1. Size Presets: Small (36pt), Medium (48pt), Large (72pt), Custom              │  │
│  │ 2. Style Presets: TranslucentCircle, Clear, Solid                                │  │
│  │ 3. Multi-Source Icon Pipeline: SF Symbols, Drawables, Local File, HTTP/S URL    │  │
│  │ 4. Optional Badge / Text Label: Tabular monospaced figures, dynamic layout       │  │
│  │ 5. Declarative Action Binding: actionIdentifier + controlIdentifier -> O(1) Map   │  │
│  │ 6. AutoLayout & Intrinsic Sizing: 1:1 aspect ratio or flex text expansion        │  │
│  └──────────────────────────────────────────────────────────────────────────────────┘  │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 3. Detailed Specifications

### A. Sizing & Geometry Presets

| Preset | Target Dimension | Apple Hit Target Margin | Android Hit Target Margin | Primary Usage |
| :--- | :--- | :--- | :--- | :--- |
| `Small` | $36\times 36\text{pt}$ | $+4\text{pt}$ per side ($\to 44\times 44$) | $+6\text{dp}$ per side ($\to 48\times 48$) | Top bar controls (back, captions, settings) |
| `Medium` | $48\times 48\text{pt}$ | Natural hit target | Natural hit target | Center skip (rewind 15s, forward 15s), fullscreen toggle |
| `Large` | $72\times 72\text{pt}$ | Exceeds minimum | Exceeds minimum | Center hero play / pause toggle |
| `Custom` | Configurable | Dynamic margin expansion if $< 44\text{pt} / 48\text{dp}$ | Dynamic touch delegate expansion | Dynamic SDUI layout nodes |

### B. Visual Styles & Theme Injection

When theme tokens update via `applyThemeTokens:`, `NativeButton` reacts automatically:
- **`TranslucentCircle`**:
  - Background: `theme.controlBackgroundColor` (`rgba(0, 0, 0, 0.55)`).
  - Corner Radius: $\frac{\text{resolvedDimension}}{2}$ (smooth circular border).
  - Foreground Tint: `theme.textColor` (`#FFFFFF`).
- **`Clear`**:
  - Background: `UIColor.clearColor` / `Color.TRANSPARENT`.
  - Corner Radius: $0$.
  - Foreground Tint: `theme.textColor` or `theme.accentColor`.
- **`Solid`**:
  - Background: `rgba(38, 38, 38, 1.0)` / `#262626`.
  - Corner Radius: $\frac{\text{resolvedDimension}}{2}$ or `theme.cornerRadius`.
  - Foreground Tint: `theme.textColor`.

### C. Multi-Source Icon Resolution Pipeline

```
              ┌───────────────────────────────┐
              │      iconSource: String       │
              └───────────────┬───────────────┘
                              │
         ┌────────────────────┼────────────────────┐
         │                    │                    │
         ▼                    ▼                    ▼
  [ "http://" or       [ "file://" or        [ Plain Name /
    "https://" ]         leading "/" ]         Identifier ]
         │                    │                    │
         ▼                    ▼                    ▼
  Async Download        Direct File Read     1. App Asset Bundle
  (NSURLSession /       (BitmapFactory /     2. SF Symbol (iOS) /
   HTTP Stream)          UIImage file)          Drawable (Android)
         │                    │                    │
         └────────────────────┼────────────────────┘
                              │
                    Success? ─┴─ No ──► Fallback System Icon / ResId
                              │
                              ▼
                   Set to Native ImageView
```

---

## 4. Cross-Platform Parity Contract

| Capability | iOS (`NativeButton.mm`) | Android (`NativeButton.kt`) |
| :--- | :--- | :--- |
| **Superclass** | `NativeBaseControl` (`UIControl`) | `NativeBaseControl` (`FrameLayout`) |
| **Touch Expansion** | Inherited from `NativeBaseControl` | Inherited from `NativeBaseControl` |
| **Spring Micro-Press**| Inherited from `NativeBaseControl` | Inherited from `NativeBaseControl` |
| **TV Remote Focus** | Inherited from `NativeBaseControl` | Inherited from `NativeBaseControl` |
| **Auto-Hide Hook** | Inherited from `NativeBaseControl` | Inherited from `NativeBaseControl` |
| **Size Presets** | `NativeButtonSize` enum (36, 48, 72, Custom) | `NativeButtonSize` enum (36, 48, 72, Custom) |
| **Style Presets** | `NativeButtonStyle` (Translucent, Clear, Solid) | `NativeButtonStyle` (Translucent, Clear, Solid) |
| **SF Symbols** | `UIImage systemImageNamed:withConfiguration:` | N/A (uses Material Vector Drawables) |
| **Android Vectors** | N/A | `setImageResource(resId)` |
| **Remote Async URL**| `NSURLSession` async task with main-thread set | Background `thread` with stream decode & `post` |
| **Badge / Text** | `UILabel` with monospaced/semibold font | `TextView` with monospaced/bold typeface |
| **Action Identifier**| `NSString *actionIdentifier` | `var actionIdentifier: String?` |
| **Control Identifier**| `NSString *controlIdentifier` (`node.id`) | `var controlIdentifier: String?` (`node.id`) |
| **O(1) Action Indexing**| `NativeLayoutResult.buttonsByAction` (`buttonsForAction:`) | `NativeLayoutResult.buttonsByAction` (`buttonsForAction(...)`) |
| **Built-In Actions** | `togglePlay`, `rewind15`, `forward15`, `toggleMute`, `fullscreen`, `back`, `captions`, `settings` | Identical canonical `player:*` action identifiers |
| **Custom Action Event**| `onCustomActionRequested(action, controlId)` $\to$ Fabric `onCustomAction` | `onCustomActionRequested(action, controlId)` $\to$ Fabric `onCustomAction` |
| **Accessibility** | `accessibilityLabel`, `accessibilityHint`, `.button` trait | `contentDescription`, `stateDescription` |
