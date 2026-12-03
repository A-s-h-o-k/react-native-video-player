# Unified Native Base Component System Specification (`native_base_control_arch.md`)

## 1. Overview & Core Philosophy

The **Unified Native Base Component System** (`NativeBaseControl` & `NativeThemeSystem`) is the foundational class hierarchy for all custom video player controls on iOS (UIKit / CoreAnimation / AutoLayout) and Android (View / Animator / Material).

Instead of duplicating styling logic, hit-box expansion formulas, micro-press physics, TV focus scaling, theme token lookups, and auto-hide hooks across multiple components, **all shared behaviors are implemented once in `NativeBaseControl`**. 

Child components (`NativeButton`, `NativeScrubber`, `NativeTimeLabel`, `NativeContainerBox`) simply extend `NativeBaseControl` and inherit its full suite of capabilities.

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
│  │ 1. Theme & Design      │  │ 2. Universal Hit-Target│  │ 3. Micro-Interaction   │    │
│  │    Tokens Resolver     │  │    Expansion Engine    │  │    & TV Focus Physics  │    │
│  │ (Accent, Track, Radii) │  │ (Apple 44pt / Android) │  │ (Spring 0.92x, 1.15x)  │    │
│  └────────────────────────┘  └────────────────────────┘  └────────────────────────┘    │
│  ┌────────────────────────┐  ┌────────────────────────┐  ┌────────────────────────┐    │
│  │ 4. Auto-Hide Bus       │  │ 5. C++ Coordinator     │  │ 6. A11y Semantic       │    │
│  │    Observer Hook       │  │    State Observer Bus  │  │    Announcement Engine │    │
│  └────────────────────────┘  └────────────────────────┘  └────────────────────────┘    │
└───────────────────────────────────────────┬────────────────────────────────────────────┘
                                            │
                                            │ Extends / Inherits (0 lines repeated!)
                                            ▼
      ┌─────────────────────────────────────┼─────────────────────────────────────┐
      ▼                                     ▼                                     ▼
┌───────────────────────────┐ ┌───────────────────────────┐ ┌───────────────────────────┐
│ NativeButton              │ │ NativeScrubber            │ │ NativeTimeLabel           │
│ • Reuses Hit-Box          │ │ • Reuses Hit-Box          │ │ • Reuses Theme Tokens     │
│ • Reuses Spring Physics   │ │ • Reuses Theme Tokens     │ │ • Reuses Coordinator Bus  │
│ • Reuses TV Focus Glow    │ │ • Reuses Auto-Hide Hook   │ │ • Adds Tabular Numerals   │
│ • Reuses Auto-Hide Hook   │ │ • Adds 60fps Scrub Drag   │ │ • Adds Zero Width-Jitter  │
│ • Adds Icon / Badge       │ │ • Adds Dual-Track Fill    │ │                           │
└───────────────────────────┘ └───────────────────────────┘ └───────────────────────────┘
```

---

## 3. Centralized Capabilities Implemented in the Base

### A. Universal Hit-Target Expansion ($\ge 44\text{pt}$ Apple / $\ge 48\text{dp}$ Android)
* **Mathematical Inset Expansion**:
  When a visual icon is compact (e.g. $24\times 24\text{dp}$ in a vertical reel), the touch boundary automatically expands without displacing adjacent UI layout:
  $$\Delta x = \max(0, \frac{\text{minWidth} - \text{width}}{2}), \quad \Delta y = \max(0, \frac{\text{minHeight} - \text{height}}{2})$$
  $$\text{HitRect} = \text{BoundsInset}(-\Delta x, -\Delta y)$$
* Implemented once in iOS `- (BOOL)pointInside:withEvent:` and Android `onTouchEvent`.

### B. Micro-Press Spring Physics ($0.92\times$)
* When touch begins (`touchDown` / `ACTION_DOWN`), the view smoothly scales to $0.92\times$ scale with a duration of $100\text{ms}$.
* When touch ends (`touchUpInside` / `ACTION_UP` / cancel), the view springs back to $1.0\times$ scale with a damping ratio of $0.6$ and velocity $0.5$.

### C. Apple TV & Android TV Focus Engine ($1.15\times$ Scale + Border Glow)
* When focused via Apple TV remote or Android TV D-pad:
  * View scales to $1.15\times$.
  * Adds an ambient glow shadow / focus stroke using the active `accentColor`.
* When focus leaves:
  * Smoothly animates back to $1.0\times$ and clears the glow.

### D. Centralized Theme System (`NativeThemeSystem`)
* Singleton token container holding:
  * `accentColor`: Brand highlight (default `#E50914`).
  * `trackColor`: Timeline background (default `rgba(255, 255, 255, 0.25)`).
  * `bufferColor`: Cached network chunks (default `rgba(255, 255, 255, 0.45)`).
  * `controlBackgroundColor`: Button background (default `rgba(0, 0, 0, 0.55)`).
  * `textColor`: Primary text (default `#FFFFFF`).
  * `cornerRadius`: Base border radius (default $8.0\text{pt}$).
  * `minimumTouchTarget`: Apple $44\text{pt}$, Android $48\text{dp}$.
* Propagates changes to all registered controls automatically via `applyThemeTokens:`.

### E. Auto-Hide Interaction Hook
* On touch down, `NativeBaseControl` dispatches `onInteractionOccurred(control)` to reset the master `ControlLayer` 5-second auto-hide timer.
* Components declare an `immunityMode`:
  * `ImmunityNone`: standard button tap resets timer.
  * `ImmunityWhileActive`: scrubber drag suspends timer until touch release.
  * `ImmunityIndefinite`: modal menu stays open until user dismisses.

---

## 4. Cross-Platform Parity Contract

| Feature | iOS UIKit (`NativeBaseControl.mm`) | Android View (`NativeBaseControl.kt`) |
| :--- | :--- | :--- |
| **Base Class** | `UIControl` | `FrameLayout` |
| **Touch Expansion** | `pointInside:withEvent:` | `onTouchEvent` hit-box expansion |
| **Press Scale** | `UIViewPropertyAnimator` (0.92x spring) | `animate().scaleX(0.92f)` spring |
| **TV Focus** | `UIFocusEngine` + 1.15x scale + shadow | `onFocusChangeListener` + 1.15x scale + outline |
| **Theme Hook** | `- (void)applyThemeTokens:(NativeThemeSystem *)theme` | `fun applyThemeTokens(theme: NativeThemeSystem)` |
| **Interaction Hook**| `void (^onInteractionOccurred)(NativeBaseControl *)` | `var onInteractionOccurred: ((NativeBaseControl) -> Unit)?` |
