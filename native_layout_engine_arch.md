# Universal Native Layout Engine Architecture (`native_layout_engine_arch.md`)

## 1. Overview & 2-Pillar Strategy

The **Universal Native Layout Engine** combines build-time AOT compilation (`scripts/build-layout.js`) with a lightweight runtime result container (`NativeLayoutResult`) to render both the **Default Template** and optional **Custom Template** as 100% native view hierarchies on iOS (UIKit / AutoLayout) and Android (View / LinearLayout). Test-only declarative JSON inflation (`NativeLayoutInflater`) is isolated to `ios/PlayerTests/` and `android/app/src/test/` so production binaries ship zero runtime JSON layout-parser code.

### Dual-Mode AOT Template & Inflater Architecture:

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                       UNIFIED AOT TEMPLATE & LAYOUT ENGINE                             │
│                                                                                        │
│   [ DEFAULT TEMPLATE (`enableCustomLayout=false`) ]   [ CUSTOM (`enableCustomLayout=true`) ] │
│   • Bundled `src/default-player-layout.json`          • Optional root `player-layout.json`   │
│   • 0ms JSON parse overhead                           • Falls back to Default Template if absent │
│   • Standard Top / Center / Bottom UX                 • Full custom structure & styles         │
│                     │                                             │                    │
│                     └──────────────────────┬──────────────────────┘                    │
│                                            ▼                                           │
│                 ┌──────────────────────────────────────────────────────┐               │
│                 │   GeneratedPlayerLayout (AOT) -> NativeLayoutResult    │               │
│                 │   • Emits buildDefaultLayout & buildCustomLayout   │               │
│                 └──────────────────────────┬───────────────────────────┘               │
│                                            ▼                                           │
│                 ┌──────────────────────────────────────────────────────┐               │
│                 │         100% Pure Native Control Hierarchy           │               │
│                 │  • NativeRow       • NativeColumn    • NativeSpacer  │               │
│                 │  • NativeButton    • NativeScrubber  • NativeTextLabel│              │
│                 │  • NativeTimeLabel • NativeCenterCluster             │               │
│                 └──────────────────────────────────────────────────────┘               │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

1. **Default Template (Build-Time AOT Pillar)**:
   - Ships with bundled [default-player-layout.json](file:///Users/ashokammineni/video-player/new_2/Player/src/default-player-layout.json) compiled AOT into `buildDefaultLayout*` inside `GeneratedPlayerLayout.mm` and `GeneratedPlayerLayout.kt`.
   - 0ms startup JSON parse overhead and 100% turnkey UIKit / Material view hierarchy when `enableCustomLayout={false}` (default).
2. **Custom Template (Build-Time AOT Override) & Runtime Inflater**:
   - When an optional root `player-layout.json` is present, `scripts/build-layout.js` compiles it into `buildCustomLayout*` (`HAS_CUSTOM_LAYOUT_OVERRIDE = true`); otherwise `buildCustomLayout*` falls back cleanly to the Default Template.
   - Custom `player-layout.json` supports **both** full-screen `"root"` replacement **and** partial `"sections"` overrides (e.g., replacing `"bottom_bar"` or setting `"center_controls": null` to omit a zone while preserving the rest of `default-player-layout.json`).
   - Toggling `enableCustomLayout` in `ControlLayer` swaps cleanly between `defaultLayoutResult` and `customLayoutResult` while re-applying active `PlayerThemeGenerated`, `ControlLayerState`, and Fabric runtime props.
   - `NativeLayoutInflater` (kept in test targets: `ios/PlayerTests/NativeLayoutInflater.*` and `android/app/src/test/.../NativeLayoutInflater.kt`) validates dynamic `NSDictionary` / `JSONObject` / JSON string inflation and theme isolation without shipping parser code in Release builds.

---

## 2. Declarative Schema Specification

A layout schema is structured as a tree of `LayoutNode` objects (see [default-player-layout.json](file:///Users/ashokammineni/video-player/new_2/Player/src/default-player-layout.json) for the canonical Default Template schema):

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
    "cornerRadius": 8.0,
    "pressScale": 0.92,
    "focusScale": 1.15
  },
  "root": {
    "type": "column",
    "id": "root_column",
    "style": { "padding": [8, 16, 8, 16], "spacing": 8 },
    "children": [
      {
        "type": "row",
        "id": "top_bar",
        "style": { "spacing": 12, "alignment": "center" },
        "children": [
          { "type": "button", "id": "btn_back", "action": "player:back", "icon": "chevron.backward", "fallbackRes": "ic_arrow_back", "size": "small", "style": "translucent_circle" },
          { "type": "title", "id": "video_title", "fontSize": 15, "maxLines": 1 },
          { "type": "button", "id": "btn_captions", "action": "player:captions", "icon": "captions.bubble", "fallbackRes": "ic_menu_info_details", "size": "small", "style": "translucent_circle" },
          { "type": "button", "id": "btn_settings", "action": "player:settings", "icon": "gearshape", "fallbackRes": "ic_settings", "size": "small", "style": "translucent_circle" }
        ]
      },
      { "type": "spacer", "id": "center_spacer_top" },
      {
        "type": "center_cluster",
        "id": "center_controls",
        "style": { "spacing": 32, "alignment": "center" },
        "children": [
          { "type": "button", "id": "btn_rewind", "action": "player:rewind15", "icon": "gobackward.15", "fallbackRes": "ic_media_rew", "size": "medium", "style": "translucent_circle" },
          { "type": "button", "id": "btn_play_pause", "action": "player:togglePlay", "icon": "play.fill", "fallbackRes": "ic_media_play", "size": "large", "style": "translucent_circle" },
          { "type": "button", "id": "btn_forward", "action": "player:forward15", "icon": "goforward.15", "fallbackRes": "ic_media_ff", "size": "medium", "style": "translucent_circle" }
        ]
      },
      { "type": "spacer", "id": "center_spacer_bottom" },
      {
        "type": "row",
        "id": "bottom_bar",
        "style": { "spacing": 12, "alignment": "center" },
        "children": [
          { "type": "time_label", "id": "label_current_time", "mode": "elapsed", "tapToToggle": true },
          { "type": "scrubber", "id": "timeline_scrubber" },
          { "type": "time_label", "id": "label_duration", "mode": "duration" },
          { "type": "button", "id": "btn_fullscreen", "action": "player:fullscreen", "icon": "arrow.up.left.and.arrow.down.right", "fallbackRes": "ic_aspect_ratio", "size": "small", "style": "translucent_circle" }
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
| `time_label` | `NativeTimeLabel` | `NativeTimeLabel` | Tabular monospaced numerals (`tnum`), 0px jitter, tap-to-toggle, configurable `fontSize` |
| `title` / `text` | `NativeTextLabel` | `NativeTextLabel` | `title` sets `isDynamicTitle = true` (tracks dynamic video title); `text` stays static and wraps compactly for pills/badges |

---

## 4. Layout Context & State Fan-Out

When `GeneratedPlayerLayout` or `NativeLayoutInflater` builds a tree, it returns a `NativeLayoutResult` containing:
1. `rootView`: The top-level `UIView` / `View` ready to attach to `ControlLayer`.
2. `controlsById`: Fast $O(1)$ dictionary mapping `id` $\to$ native control instance (`controlForId` / `getControl`).
3. `buttons`: List of all `NativeButton` instances (carrying `controlIdentifier` and `actionIdentifier`).
4. `buttonsByAction`: Fast $O(1)$ dictionary mapping `actionIdentifier` $\to$ matching `NativeButton` list (`buttonsForAction`).
5. `scrubbers`: List of all `NativeScrubber` instances (for 60fps playhead, buffer, and track/thumb theming updates).
6. `timeLabels`: List of all `NativeTimeLabel` instances (for elapsed and duration updates).
7. `textLabels`: List of all `NativeTextLabel` instances (`isDynamicTitle` separates dynamic title slots from static `"text"` badges).

Supported schema properties across both AOT compilation ([scripts/build-layout.js](file:///Users/ashokammineni/video-player/new_2/Player/scripts/build-layout.js)) and runtime inflation (`NativeLayoutInflater`) include `title`/`text` (`fontSize`, `maxLines`), container `style.{alignment, padding, spacing, backgroundColor, cornerRadius, borderColor, borderWidth}`, button `style` (`"translucent_circle"`, `"clear"`, `"solid"`), `size` / `customDimension`, `iconSize` (iOS), `badge`, `accessibility.{label, hint}`, `fallbackRes` (Android drawable lookup) / `fallbackIcon` (iOS), `trackHeight`, `thumbDiameter`, `time_label.{mode, tapToToggle, fontSize}`, `"player:toggleMute"`, and non-built-in `"custom:*"` actions (`onCustomAction`). Color strings use `#RGB`, `#RRGGBB`, `#RRGGBBAA` (8-digit CSS RGBA, e.g. `#00000099`), `rgb()`, or `rgba()`. In `player-layout.json`, `resolveCustomLayout` in `scripts/build-layout.js` also supports partial `"sections"` overrides (and `null` zone omission).

---

## 5. Cross-Platform Parity Contract

| Capability | iOS (`NativeLayoutResult.{h,mm}` / Test `NativeLayoutInflater`) | Android (`NativeLayoutResult.kt` / Test `NativeLayoutInflater`) |
| :--- | :--- | :--- |
| **Input Source** | Build-time AOT `GeneratedPlayerLayout` (`NSDictionary`/JSON in tests) | Build-time AOT `GeneratedPlayerLayout` (`JSONObject`/JSON in tests) |
| **Result Type** | `NativeLayoutResult` object | `NativeLayoutResult` data class |
| **Theme Application**| Ingests `"theme"` dictionary via `NativeThemeSystem` | Ingests `"theme"` via `NativeThemeSystem` |
| **Action Bus** | Dispatches to block `(NSString *action, NSDictionary *params)` | Dispatches to lambda `(String, Map<String, Any>?) -> Unit` |
| **Lookup Performance**| $O(1)$ `NSMutableDictionary<NSString *, UIView *>` | $O(1)$ `HashMap<String, View>` |
