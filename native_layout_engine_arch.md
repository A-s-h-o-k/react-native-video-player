# Universal Native Layout Engine Architecture (`native_layout_engine_arch.md`)

## 1. Overview & 2-Pillar Strategy

The **Universal Native Layout Engine** (`NativeLayoutInflater`) is the declarative layout inflation system that bridges JSON layout schemas into 100% native view hierarchies on iOS (UIKit / AutoLayout) and Android (View / LinearLayout).

### The 2-Pillar Execution Model:

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                                 THE 2-PILLAR STRATEGY                                  │
│                                                                                        │
│   [ PILLAR 1: Build-Time Base Pillar ]        [ PILLAR 2: Runtime SDUI & Caching ]     │
│   • Local bundled `player-layout.json`        • Remote fetch from CDN / CMS endpoint   │
│   • 0ms network latency                       • Local disk cache (LRU / ETag)          │
│   • Machine-checked schema integrity          • Dynamic OTA layout experiment updates  │
│                     │                                             │                    │
│                     └──────────────────────┬──────────────────────┘                    │
│                                            ▼                                           │
│                       ┌────────────────────────────────────────┐                       │
│                       │   NativeLayoutInflater (iOS & Android) │                       │
│                       └────────────────────┬───────────────────┘                       │
│                                            ▼                                           │
│                       ┌────────────────────────────────────────┐                       │
│                       │   100% Pure Native Control Hierarchy   │                       │
│                       │  • NativeRow       • NativeColumn      │                       │
│                       │  • NativeButton    • NativeScrubber    │                       │
│                       │  • NativeTimeLabel • NativeSpacer      │                       │
│                       └────────────────────────────────────────┘                       │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

1. **Pillar 1 (Build-Time Base Pillar)**:
   - Ships with bundled `default-player-layout.json`.
   - 0ms startup overhead, zero remote dependency.
   - Inflates directly into native view instances on initial view instantiation.
2. **Pillar 2 (Runtime SDUI & Caching)**:
   - When a remote `layoutUrl` is provided, the engine fetches the remote JSON, persists it to disk cache with ETag/hash invalidation, and seamlessly re-inflates the native overlay without restarting player playback.

---

## 2. Declarative Schema Specification

A layout schema is structured as a tree of `LayoutNode` objects:

```json
{
  "version": "1.0",
  "name": "DefaultNativePlayerLayout",
  "theme": {
    "accentColor": "#E50914",
    "trackColor": "rgba(255, 255, 255, 0.25)",
    "bufferColor": "rgba(255, 255, 255, 0.45)",
    "controlBackgroundColor": "rgba(0, 0, 0, 0.55)",
    "textColor": "#FFFFFF",
    "cornerRadius": 8.0
  },
  "root": {
    "type": "column",
    "id": "root_column",
    "style": { "padding": [16, 16, 16, 16], "spacing": 8 },
    "children": [
      {
        "type": "row",
        "children": [
          { "type": "button", "id": "back", "action": "player:back", "icon": "chevron.backward", "size": "small" },
          { "type": "spacer" },
          { "type": "button", "id": "settings", "action": "player:settings", "icon": "gearshape", "size": "small" }
        ]
      },
      { "type": "spacer" },
      {
        "type": "center_cluster",
        "children": [
          { "type": "button", "id": "rewind", "action": "player:rewind15", "icon": "gobackward.15", "size": "medium" },
          { "type": "button", "id": "play", "action": "player:togglePlay", "icon": "play.fill", "size": "large" },
          { "type": "button", "id": "forward", "action": "player:forward15", "icon": "goforward.15", "size": "medium" }
        ]
      },
      { "type": "spacer" },
      {
        "type": "row",
        "children": [
          { "type": "time_label", "id": "current", "mode": "elapsed", "tapToToggle": true },
          { "type": "scrubber", "id": "timeline" },
          { "type": "time_label", "id": "duration", "mode": "duration" },
          { "type": "button", "id": "fullscreen", "action": "player:fullscreen", "icon": "arrow.up.left.and.arrow.down.right", "size": "small" }
        ]
      }
    ]
  }
}
```

---

## 3. Node Type Ingestion Mapping

| Node `type` | Ingested iOS Native View | Ingested Android Native View | Description |
| :--- | :--- | :--- | :--- |
| `row` | `NativeRow` | `NativeRow` | Horizontal stack with touch pass-through |
| `column` | `NativeColumn` | `NativeColumn` | Vertical stack with touch pass-through |
| `center_cluster` | `NativeCenterCluster` | `NativeCenterCluster` | Symmetrical centered stack ($24\text{pt}$ / $24\text{dp}$ spacing) |
| `spacer` | `NativeSpacer` | `NativeSpacer` | Flexible expanding spacer view |
| `button` | `NativeButton` | `NativeButton` | Sizing presets (Small, Med, Large, Custom), styles, icon pipeline |
| `scrubber` | `NativeScrubber` | `NativeScrubber` | Dual-track progress, 60fps scrub engine, scrub immunity |
| `time_label` | `NativeTimeLabel` | `NativeTimeLabel` | Tabular monospaced numerals (`tnum`), 0px jitter, tap-to-toggle |

---

## 4. Layout Context & State Fan-Out

When `NativeLayoutInflater` inflates a tree, it returns a `NativeLayoutResult` containing:
1. `rootView`: The top-level `UIView` / `View` ready to attach to `ControlLayer`.
2. `controlsById`: Fast $O(1)$ dictionary mapping `id` $\to$ native control instance.
3. `buttons`: List of all `NativeButton` instances (for play/pause state syncing, replay states).
4. `scrubbers`: List of all `NativeScrubber` instances (for 60fps playhead and buffer updates).
5. `timeLabels`: List of all `NativeTimeLabel` instances (for elapsed and duration updates).

---

## 5. Cross-Platform Parity Contract

| Capability | iOS (`NativeLayoutInflater.mm`) | Android (`NativeLayoutInflater.kt`) |
| :--- | :--- | :--- |
| **Input Source** | `NSDictionary`, JSON string, or bundled file | `JSONObject`, JSON string, or raw asset |
| **Result Type** | `NativeLayoutResult` object | `NativeLayoutResult` data class |
| **Theme Application**| Ingests `"theme"` dictionary via `NativeThemeSystem` | Ingests `"theme"` via `NativeThemeSystem` |
| **Action Bus** | Dispatches to block `(NSString *action, NSDictionary *params)` | Dispatches to lambda `(String, Map<String, Any>?) -> Unit` |
| **Lookup Performance**| $O(1)$ `NSMutableDictionary<NSString *, UIView *>` | $O(1)$ `HashMap<String, View>` |
