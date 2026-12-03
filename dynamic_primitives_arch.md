# Dynamic Compound Primitives Architecture (`dynamic_primitives_arch.md`)

## 1. Overview & Purpose

The **Dynamic Primitives Catalog** (`src/dynamic/primitives/`) is a collection of modular, production-ready React Native UI primitives designed to build custom video player layouts (Tier 2) and serve as target elements for the SDUI engine (Tier 3).

Every primitive enforces:
- Minimum accessibility hit targets ($\ge 44\times 44\text{pt}$ Apple, $\ge 48\times 48\text{dp}$ Android).
- Spring micro-interaction animations.
- TV remote D-pad focus highlight.
- VoiceOver and TalkBack screen-reader compliance.

---

## 2. Primitives Catalog

### A. Action Buttons (`src/dynamic/primitives/Buttons.tsx`)
* **`<PlayPauseButton />`**:
  * Automatically switches between Play, Pause, and Replay states based on `playbackState`.
  * Supports custom sizes, color tints, and custom icons.
* **`<RewindButton interval={15} />`**:
  * Seeks backwards by a configurable number of seconds (default: 15s).
  * Accessible label: "Rewind 15 seconds".
* **`<ForwardButton interval={15} />`**:
  * Seeks forward by a configurable number of seconds (default: 15s).
  * Accessible label: "Forward 15 seconds".
* **`<FullscreenButton />`**:
  * Toggles native immersive fullscreen and orientation.
* **`<BackButton />`**:
  * Triggers back navigation or dispatches dismiss actions.
* **`<CustomButton icon="..." label="..." action="..." />`**:
  * Dispatches custom events via `ActionDispatcher`.

### B. Timeline & Scrubber (`src/dynamic/primitives/Scrubber.tsx`)
* **`<Scrubber />`**:
  * **Dual-Track Progress**: Displays active playhead progress and secondary buffer visualization.
  * **3-Phase Scrub Immunity**: Dragging the scrubber thumb suspends auto-hide timers until release.
  * **Configurable Colors**: `accentColor` (notch and active track), `trackColor` (background), `bufferColor` (cached chunks).
  * **Scrub Preview**: Dispatches continuous scrub percentages during touch movement.

### C. Timecode Labels (`src/dynamic/primitives/TimeDisplay.tsx`)
* **`<CurrentTime />`**: Formatted elapsed time (`00:00` or `00:00:00`) in tabular monospaced numbers.
* **`<Duration />`**: Formatted total video duration.
* **`<RemainingTime />`**: Formatted countdown remaining time (`-04:20`).
* **`<TimeDisplay mode="..." />`**: Versatile combined label with custom formatting.

### D. Structural Containers (`src/dynamic/primitives/Containers.tsx`)
* **`<PlayerOverlay />`**:
  * Full-bleed overlay container matching exact video surface bounds.
  * Encapsulates smart 5-second auto-hide with pause and scrub immunity.
  * Hosts top and bottom dynamic contrast gradient scrims.
  * Background tap-to-toggle visibility gesture interceptor.
* **`<Row />`**: Flexbox horizontal layout container with `gap`, `alignItems`, and `justifyContent`.
* **`<Column />`**: Flexbox vertical layout container.
* **`<Center />`**: Centered cluster container for primary controls.
* **`<Spacer />`**: Elastic flex spacer expanding to fill remaining row/column space.
* **`<Slot name="..." />`**: Named injection slot for modular UI plugins.

---

## 3. Styling & Token Specifications

Primitives support either standard React Native `StyleProp<ViewStyle>` / `StyleProp<TextStyle>` or declarative layout style tokens from SDUI:

```typescript
export interface PrimitiveBaseProps {
  id?: string;
  style?: StyleProp<ViewStyle>;
  testID?: string;
  accessible?: boolean;
  accessibilityLabel?: string;
}
```
