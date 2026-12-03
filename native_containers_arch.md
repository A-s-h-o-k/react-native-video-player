# Universal Native Containers Architecture (`native_containers_arch.md`)

## 1. Overview & Core Philosophy

The **Universal Native Containers** (`NativeRow`, `NativeColumn`, `NativeCenterCluster`, and `NativeSpacer`) provide the structural layout building blocks for custom declarative and server-driven player overlays on iOS (UIKit / AutoLayout) and Android (ViewGroup / LinearLayout).

These containers allow assembling native buttons, scrubbers, and time labels into arbitrary top bars, bottom bars, floating cards, vertical reels, and centered hero clusters with zero styling duplication.

---

## 2. Inviolable Touch Pass-Through Principle (`box-none`)

A critical challenge with container views in video player overlays is **ghost-tap swallowing**:
* In full-bleed video overlays, containers (e.g. `NativeRow` or `NativeColumn`) often span the full width or height of the screen.
* If a container intercepts touches on its transparent areas, taps intended to toggle overlay visibility or double-taps to seek never reach the video surface!

### Our Solution:
1. **iOS (`hitTest:withEvent:`)**:
   `NativeRow`, `NativeColumn`, and `NativeCenterCluster` override `hitTest:withEvent:`. If the touch hits the container itself rather than one of its interactive children (`NativeButton`, `NativeScrubber`, etc.), the container returns `nil`, allowing the touch event to fall through cleanly to the video player gesture layer:
   ```objc
   - (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
     UIView *hitView = [super hitTest:point withEvent:event];
     return (hitView == self) ? nil : hitView;
   }
   ```
2. **Android (`dispatchTouchEvent` & non-clickable background)**:
   Containers enforce `isClickable = false` and `isFocusable = false`. If no child view handles the touch event, `onTouchEvent` returns `false`, ensuring transparent container regions are 100% click-through.

---

## 3. Container Catalog & Capabilities

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                              NATIVE CONTAINERS CATALOG                                 │
│                                                                                        │
│  ┌────────────────────────┐  ┌────────────────────────┐  ┌────────────────────────┐    │
│  │ 1. NativeRow           │  │ 2. NativeColumn        │  │ 3. NativeCenterCluster │    │
│  │ • Horizontal stack     │  │ • Vertical stack       │  │ • Center hero playback │    │
│  │ • Spacing, padding     │  │ • Spacing, padding     │  │ • Symmetrical spacing  │    │
│  │ • Touch pass-through   │  │ • Touch pass-through   │  │ • Touch pass-through   │    │
│  └────────────────────────┘  └────────────────────────┘  └────────────────────────┘    │
│  ┌────────────────────────┐                                                            │
│  │ 4. NativeSpacer        │                                                            │
│  │ • Expanding flex space │                                                            │
│  │ • Low hugging priority │                                                            │
│  │ • Pushes groups apart  │                                                            │
│  └────────────────────────┘                                                            │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

### A. `NativeRow`
- **iOS**: Subclass of `UIStackView` with `axis = UILayoutConstraintAxisHorizontal`.
- **Android**: Subclass of `LinearLayout` with `orientation = LinearLayout.HORIZONTAL`.
- **Properties**:
  - `spacing`: Inter-item spacing in pt/dp (default: `12.0`).
  - `alignment`: Center, Top, Bottom, Fill.
  - `padding`: Custom edge insets (`layoutMargins` on iOS, `setPadding` on Android).
  - `touchPassThrough`: When `YES`/`true` (default), empty areas do not intercept touches.

### B. `NativeColumn`
- **iOS**: Subclass of `UIStackView` with `axis = UILayoutConstraintAxisVertical`.
- **Android**: Subclass of `LinearLayout` with `orientation = LinearLayout.VERTICAL`.
- **Properties**:
  - `spacing`: Inter-item spacing in pt/dp (default: `8.0`).
  - `alignment`: Center, Leading, Trailing, Fill.
  - `padding`: Custom edge insets.
  - `touchPassThrough`: Defaults to `YES`/`true`.

### C. `NativeCenterCluster`
- Specially tuned horizontal container for hero center controls (Rewind 15s, Hero Play/Pause 72pt, Forward 15s).
- Subclasses `NativeRow` with default alignment centered and generous spacing ($24\text{pt}$ / $24\text{dp}$).
- Overrides `hitTest` to pass through clicks anywhere outside the actual circular buttons.

### D. `NativeSpacer`
- Expanding placeholder that pushes adjacent items apart (e.g. pushes title label to the left and captions/settings buttons to the right).
- **iOS**: `UIView` with `userInteractionEnabled = NO`, transparent background, and `UILayoutPriorityDefaultLow` horizontal and vertical content hugging and compression resistance.
- **Android**: `View` with `isClickable = false` and `LinearLayout.LayoutParams(0, 0, 1.0f)`.

---

## 4. Cross-Platform Parity Contract

| Capability | iOS (`NativeContainers.mm`) | Android (`NativeContainers.kt`) |
| :--- | :--- | :--- |
| **`NativeRow` Base** | `UIStackView` (`axis = Horizontal`) | `LinearLayout` (`orientation = HORIZONTAL`) |
| **`NativeColumn` Base** | `UIStackView` (`axis = Vertical`) | `LinearLayout` (`orientation = VERTICAL`) |
| **Touch Pass-Through** | `hitTest:withEvent:` returns `nil` on `self` | `isClickable = false`, pass through unhandled |
| **`NativeSpacer`** | `UIView` with low hugging priority | `View` with `layout_weight = 1.0f` |
| **Padding** | `layoutMargins` + `layoutMarginsRelativeArrangement` | `setPadding(left, top, right, bottom)` |
| **Alignment** | `UIStackViewAlignmentCenter / Leading / Fill` | `Gravity.CENTER / START / FILL` |
| **Center Cluster** | Specialized centered stack ($24\text{pt}$ spacing) | Specialized centered linear layout ($24\text{dp}$ spacing) |
