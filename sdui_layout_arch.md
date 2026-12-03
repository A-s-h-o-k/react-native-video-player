# Server-Driven UI (SDUI) Engine Architecture (`sdui_layout_arch.md`)

## 1. Overview & Purpose

The **Server-Driven UI (SDUI) Engine** (`src/dynamic/sdui/`) is a data-driven UI layout pipeline that renders fully functional, interactive video player overlays from declarative JSON schemas.

It enables media streaming applications, OTT platforms, and social video apps to:
- Dynamically alter video player layouts over-the-air (OTA) via remote CDN/API.
- Run multi-variant A/B tests on control positioning and CTA buttons without releasing App Store updates.
- Support multi-tenant B2B white-labeling with custom brand themes, button rails, and ad banners.

---

## 2. SDUI Engine Pipeline

```
┌─────────────────────────────────┐
│ Remote JSON Schema / Local File │
└────────────────┬────────────────┘
                 │
                 ▼
┌─────────────────────────────────┐
│ SchemaValidator & Version Check │
└────────────────┬────────────────┘
                 │
                 ▼
┌─────────────────────────────────┐
│ Expression Evaluator (visibleIf)│
└────────────────┬────────────────┘
                 │
                 ▼
┌─────────────────────────────────┐
│ Component Registry Lookup       │
└────────────────┬────────────────┘
                 │
                 ▼
┌─────────────────────────────────┐
│ ActionDispatcher (player/custom)│
└────────────────┬────────────────┘
                 │
                 ▼
┌─────────────────────────────────┐
│ Native 60 FPS Compound Controls │
└─────────────────────────────────┘
```

---

## 3. SDUI AST Schema Specification (`src/dynamic/sdui/types.ts`)

```typescript
export type ElementType =
  // Containers
  | 'PlayerOverlay'
  | 'Row'
  | 'Column'
  | 'Center'
  | 'Spacer'
  | 'Slot'
  // Action Primitives
  | 'PlayPauseButton'
  | 'RewindButton'
  | 'ForwardButton'
  | 'FullscreenButton'
  | 'BackButton'
  | 'CustomButton'
  // Telemetry & Display
  | 'Title'
  | 'CurrentTime'
  | 'Duration'
  | 'RemainingTime'
  | 'Scrubber'
  | 'LiveBadge';

export interface LayoutNode {
  type: ElementType | string;
  id?: string;
  visibleIf?: string; // Expression: e.g. "player.isPlaying == false"
  style?: NodeStyle;
  props?: Record<string, any>;
  action?: NodeAction;
  children?: LayoutNode[];
}

export interface NodeAction {
  type: 'player:play' | 'player:pause' | 'player:togglePlay' | 'player:seek' | 'player:fullscreen' | 'custom:event';
  payload?: Record<string, any>;
}
```

---

## 4. Expression Evaluator (`src/dynamic/sdui/ExpressionEvaluator.ts`)

To guarantee strict security and prevent code injection risks on iOS and Android:
- **Zero `eval()` or `Function()`**: Uses a lightweight, deterministic token matching engine.
- **Conditional Visibility (`visibleIf`)**:
  - Evaluates comparisons: `==`, `!=`, `>`, `<`, `>=`, `<=`, `&&`, `||`.
  - Context keys: `playback.isPlaying`, `playback.isBuffering`, `playback.isLive`, `controls.isVisible`.
- **String Interpolation**:
  - Replaces `${playback.currentTimeFormatted}` and `${playback.durationFormatted}` in text props dynamically.

---

## 5. Action Dispatcher (`src/dynamic/sdui/ActionDispatcher.ts`)

Maps declared actions to runtime executions:
1. **Player Commands**: Dispatches directly to `VideoPlayerContextActions` (`play`, `pause`, `seekTo`, `toggleFullscreen`).
2. **Custom Events**: Dispatches to `onAction(actionId, payload)` prop passed to `<VideoPlayer />` in JSX.

---

## 6. Extensible Component Registry (`src/dynamic/registry.ts`)

Developers can register custom React Native components into the SDUI engine:

```typescript
import { registerCustomComponent } from './registry';
import { CustomPollWidget } from './widgets/CustomPollWidget';

// Registers 'PollWidget' for use in SDUI JSON schemas
registerCustomComponent('PollWidget', CustomPollWidget);
```
