# React Native Video Player: Usage Guide & API Reference (`USAGE_GUIDE.md`)

This guide provides comprehensive instructions on how to consume `<VideoPlayer />` in your React Native application, including all available props, options, event handlers, and practical code recipes.

---

## 1. Quick Start

### Basic Import & Usage

```tsx
import React, { useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { VideoPlayer } from './src';

export default function App() {
  const [isPlaying, setIsPlaying] = useState(true);

  return (
    <View style={styles.container}>
      <VideoPlayer
        videoUrl="https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4"
        title="Big Buck Bunny (720p)"
        play={isPlaying}
        style={styles.player}
        onScriptLoaded={() => console.log('Video ready to play')}
        onError={({ nativeEvent }) => console.error('Playback error:', nativeEvent.result)}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: '#000000',
    justifyContent: 'center',
  },
  player: {
    width: '100%',
    height: 260, // Or aspect ratio 16 / 9
  },
});
```

---

## 2. Props Reference Table

All props are passed directly to `<VideoPlayer />` in JSX:

<!-- AUTO-GENERATED-PROPS-START -->

| Prop | Type | Default | Category | Description |
| :--- | :--- | :--- | :--- | :--- |
| `videoUrl` **(required)** | `string` | `—` | `media` | Media URL (HLS .m3u8, MP4, DASH .mpd, or local file) |
| `title` | `string` | `—` | `media` | Video title displayed in the top navigation overlay |
| `play` | `boolean` | `false` | `playback` | Declarative playback state (true = playing, false = paused) |
| `muted` | `boolean` | `false` | `playback` | Whether the audio is muted |
| `volume` | `number` | `1.0` | `playback` | Audio playback volume from 0.0 (silent) to 1.0 (full) |
| `loop` | `boolean` | `false` | `playback` | Whether the video loops continuously when reaching the end |
| `poster` | `string` | `—` | `media` | Custom poster / cover image URL displayed before playback starts |
| `resizeMode` | `'contain' \| 'cover' \| 'stretch'` | `—` | `layout` | Scaling mode for the video surface ('contain', 'cover', 'stretch') |
| `aspectRatio` | `number \| string` | `—` | `layout` | Target aspect ratio override (e.g. 16/9, '16:9', or 1.777) |
| `seekTo` | `number` | `—` | `playback` | Seek playhead to specific second timestamp |
| `iconSize` | `number` | `—` | `layout` | Icon dimension base size in points/dp |
| `headers` | `Record<string, string>` | `—` | `media` | Custom HTTP request headers for playlist manifest and segment chunk fetching |
| `drm` | `DrmOptions` | `—` | `media` | Hardware DRM configuration (FairPlay / Widevine) |
| `fullscreen` | `boolean` | `false` | `other` | Controlled native fullscreen toggle |
| `showFullscreenButton` | `boolean` | `false` | `visibility` | Whether to render the fullscreen toggle button in BottomSection |
| `autoAdjustSafeArea` | `boolean` | `true` | `layout` | Smart safe area cutout clearance |
| `readFromJson` | `boolean` | `false` | `theming` | Whether to auto-load configuration from the bundled default-player-config.json |
| `config` | `PlayerConfig` | `—` | `theming` | Declarative JSON design tokens / theme configuration object |
| `icons` | `PlayerIcons` | `—` | `theming` | Complete icon replacement map (local assets, SF Symbols, drawables, or remote URLs) |
| `accentColor` | `string` | `—` | `theming` | Brand accent color for scrubber notch (thumb) and active progress track |
| `trackColor` | `string` | `—` | `theming` | Background timeline track color |
| `bufferColor` | `string` | `—` | `theming` | Buffered chunks progress bar color |
| `skipInterval` | `number` | `15` | `other` | Seek step interval in seconds for rewind and forward buttons |
| `showRewindButton` | `boolean` | `true` | `visibility` | Whether to display the rewind button in CenterSection |
| `showForwardButton` | `boolean` | `true` | `visibility` | Whether to display the fast forward button in CenterSection |
| `showPlayPauseButton` | `boolean` | `true` | `visibility` | Whether to display the center play/pause button |
| `showSettingsButton` | `boolean` | `true` | `visibility` | Whether to display the settings gear button in TopSection |
| `autoHideTimeout` | `number` | `5000, 0 = always visible` | `other` | Controls overlay auto-hide inactivity timeout in milliseconds |
| `controls` | `boolean` | `true` | `visibility` | Whether to display the native control overlay . Set false for headless/custom JSX overlays. |
| `enableCustomLayout` | `boolean` | `false` | `other` | Whether to enable the AOT-compiled custom native layout instead of the default turnkey sections |
| `onFullscreenChange` | `(event: { nativeEvent: { isFullscreen: boolean } }) => void` | `—` | `events` | Fired when native fullscreen state changes |
| `onScriptLoaded` | `(event: { nativeEvent: { result: 'success' \| 'error' } }) => void` | `—` | `events` | Fired when media metadata is parsed and first frame decodes |
| `onScriptLoading` | `(event: { nativeEvent: { result: 'success' \| 'error' } }) => void` | `—` | `events` | Fired during initial buffer load |
| `onScriptError` | `(event: { nativeEvent: { result: 'success' \| 'error' } }) => void` | `—` | `events` | Fired if component fails to instantiate |
| `onError` | `(event: { nativeEvent: { result: 'success' \| 'error' } }) => void` | `—` | `events` | Fired on playback error (network stall, decoding failure, DRM rejection) |
| `onPlay` | `(event: { nativeEvent: { result: 'success' \| 'error' } }) => void` | `—` | `events` | Fired when playback transitions to Playing |
| `onPause` | `(event: { nativeEvent: { result: 'success' \| 'error' } }) => void` | `—` | `events` | Fired when playback transitions to Paused |
| `onProgress` | `(event: { nativeEvent: VideoProgressEvent }) => void` | `—` | `events` | Fired periodically during playback with timing and buffer stats |
| `onLoad` | `(event: { nativeEvent: VideoLoadEvent }) => void` | `—` | `events` | Fired when media is loaded with duration and natural video dimensions |
| `onVideoError` | `(event: { nativeEvent: VideoErrorEvent }) => void` | `—` | `events` | Fired on video playback error |
| `onBuffer` | `(event: { nativeEvent: VideoBufferEvent }) => void` | `—` | `events` | Fired when buffering state changes |
| `onEnd` | `(event: { nativeEvent: null }) => void` | `—` | `events` | Fired when video reaches the end |
| `onPlaybackRateChange` | `(event: { nativeEvent: VideoPlaybackRateChangeEvent }) => void` | `—` | `events` | Fired when playback rate is changed |
| `onUnsupportedVideo` | `(event: { nativeEvent: UnsupportedVideoEvent }) => void` | `—` | `events` | Fired when video format/codec is not supported by the OS (audio-only fallback) |

<!-- AUTO-GENERATED-PROPS-END -->

---

## 3. Event Callbacks Reference Table

Each event delivers a typed `nativeEvent` payload via React Native Fabric bubbling/direct event dispatch:

| Callback Prop | Trigger Timing | Use Case |
| :--- | :--- | :--- |
| **`onLoad`** | Fired once per media source when ready to play with `{ duration, naturalSize: { width, height } }`. | Hide loading skeletons, read video aspect dimensions, and initialize telemetry. |
| **`onProgress`** | Fired periodically (~4Hz / 250ms) during playback with `{ currentTime, duration, playableDuration }`. | Track watch progress, resume bookmarks, and external progress displays. |
| **`onBuffer`** | Fired when buffering transitions (`{ isBuffering: true \| false }`). | Show or hide custom network stall indicators in headless mode. |
| **`onEnd`** | Fired once when playback completes without `loop={true}`. | Advance to the next episode or show an end-of-playback card. |
| **`onFullscreenChange`** | Fired when native fullscreen transitions (`{ isFullscreen: boolean }`). | Synchronize React state with native fullscreen orientation transitions. |
| **`onScriptLoaded`** | Fired when the video manifest and metadata are parsed (`{ result: 'success' \| 'error' }`). | Initial script/manifest ready lifecycle notification. |
| **`onPlay`** | Fired when playback transitions into the active `Playing` state and frames render. | Start watch-time telemetry; pause background audio feeds. |
| **`onPause`** | Fired when playback transitions to `Paused`. | Track user pause analytics; pause telemetry timers. |
| **`onError`** | Fired when an unrecoverable network stall, invalid media URL, or decoder failure occurs. | Render a fallback error UI or trigger an automated retry. |
| **`onVideoError`** | Fired on video playback/decoding/DRM error with numerical `code` and descriptive `message` (`1001` unsupported codec, `2002` DRM error). | Log error diagnostics, switch to audio-only UI, or display custom banner. |
| **`onUnsupportedVideo`** | Fired when the media container contains video tracks, but the host operating system cannot decode the codec (e.g. `hev1` on iOS). | Display warning pill, fall back to transcoding proxy, or notify user of audio-only playback. |
| **`onPlaybackRateChange`** | Fired when the user selects a new playback speed from the settings menu (`{ rate }`). | Persist user playback speed preferences across sessions; update analytics. |
| **`onScriptLoading`** | Fired during initial media buffer acquisition. | Display pre-buffering animations or loaders. |
| **`onScriptError`** | Fired if the underlying native component fails to instantiate. | Fallback telemetry logging. |

---

## Supported Formats & Codecs (Current Configuration)

By default (`v1.0.0`), `<VideoPlayer />` delegates all demuxing and decoding directly to **OS-native playback engines** (`AVPlayer` on iOS/tvOS `15.1+`, and `Media3 ExoPlayer 1.8.0` on Android `minSdkVersion 24+`) to keep app binary sizes minimal.

### Streaming Protocols & Containers

| Format / Protocol | Android (`Media3 1.8.0`) | iOS / tvOS (`AVPlayer`) | Cross-Platform Safe? |
| :--- | :--- | :--- | :--- |
| **HLS (`.m3u8` — TS & fMP4)** | Supported (`media3-exoplayer-hls`) | Supported natively | **Yes** |
| **MP4 / fMP4 / MOV / M4A** | Supported | Supported | **Yes** |
| **DASH (`.mpd`)** | Supported (`media3-exoplayer-dash`) | Not natively supported | Android only |
| **WebM / Matroska (`.webm` / `.mkv`)** | Supported (Media3 extractors) | Not reliably supported | Android only |
| **Progressive HTTP / `file://`** | Supported | Supported | **Yes** (with supported codec) |

### Video, Audio, Subtitles & DRM

* **Video Codecs:**
  * **H.264 / AVC:** Universal support across both platforms (safest cross-platform baseline).
  * **H.265 / HEVC:** Broad hardware support on modern Android and iOS (`15.1+`) in MP4/fMP4/HLS.
  * **AV1:** Supported on modern Android devices with OS/hardware AV1 decoders (Android 10+) and on Apple silicon with hardware AV1 decode (`A17 Pro` / `M3`+ / newer Apple TV 4K in MP4/fMP4/HLS). Older devices without OS AV1 support fire `onUnsupportedVideo` (`code: 1001`).
  * **VP8 / VP9:** Reliably supported on Android (`Media3` / `MediaCodec`); not dependable across general iOS `AVPlayer` pipelines.
* **Audio Codecs:** **AAC** (`AAC-LC`, `HE-AAC`), **MP3**, **FLAC**, **PCM/WAV** (cross-platform safe); **Opus / Vorbis** on Android WebM/MKV/Ogg; device-dependent **AC-3 / E-AC-3**.
* **Subtitles & Timed Metadata:** **WebVTT**, **CEA-608/708**, **TTML** (plus **SRT/SSA/ASS** on Android) via `SubtitleManager`, and **ID3** timed metadata (**SCTE-35** also on Android).
* **DRM:** **Widevine L1/L3** on Android (`NetworkAuthManager.kt`) and **FairPlay Streaming** on iOS/tvOS (`NetworkAuthManager.mm`). HTTPS `licenseServerUrl` endpoints are enforced on both platforms.

> **Planned Future Support (Optional Software Codecs):** Opt-in build-time decoder extensions (e.g., Android Media3 extension renderers and iOS pluggable fallback engines such as `dav1d` or BSD/LGPL decoders) are planned for a future release; see [pluggable_codecs_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/pluggable_codecs_arch.md).

---

## 4. Practical Code Recipes

### Recipe 1: 16:9 Responsive Video Aspect Ratio
Use React Native’s `aspectRatio` style property to keep videos properly proportioned across phones, tablets, and TV screens:

```tsx
import React from 'react';
import { StyleSheet, View } from 'react-native';
import { VideoPlayer } from './src';

export function ResponsivePlayer({ url, title }: { url: string; title: string }) {
  return (
    <View style={styles.card}>
      <VideoPlayer
        videoUrl={url}
        title={title}
        play={true}
        style={styles.player}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  card: {
    width: '100%',
    maxWidth: 800,
    alignSelf: 'center',
    backgroundColor: '#111',
    borderRadius: 12,
    overflow: 'hidden',
  },
  player: {
    width: '100%',
    aspectRatio: 16 / 9,
  },
});
```

---

### Recipe 2: Controlling Playback from External UI Buttons
You can drive playback declaratively using standard React state:

```tsx
import React, { useState } from 'react';
import { View, Button, StyleSheet } from 'react-native';
import { VideoPlayer } from './src';

export function ControlledPlayer() {
  const [isPlaying, setIsPlaying] = useState(false);
  const [seekTime, setSeekTime] = useState<number | undefined>(undefined);

  return (
    <View style={styles.container}>
      <VideoPlayer
        videoUrl="https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4"
        title="Controlled Demo"
        play={isPlaying}
        seekTo={seekTime}
        style={styles.player}
      />

      <View style={styles.buttonRow}>
        <Button
          title={isPlaying ? "Pause" : "Play"}
          onPress={() => setIsPlaying(prev => !prev)}
        />
        <Button
          title="Jump to 1:00"
          onPress={() => setSeekTime(60)}
        />
        <Button
          title="Restart"
          onPress={() => setSeekTime(0)}
        />
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: '#000', padding: 16 },
  player: { width: '100%', height: 260 },
  buttonRow: { flexDirection: 'row', justifyContent: 'space-around', marginTop: 16 },
});
```

---

### Recipe 3: Dynamic Playlist / Stream Switching
Switching videos is as simple as updating the `videoUrl` prop. The C++ state coordinator will automatically reset its state machine and load the new media:

```tsx
import React, { useState } from 'react';
import { View, StyleSheet, FlatList, TouchableOpacity, Text } from 'react-native';
import { VideoPlayer } from './src';

const PLAYLIST = [
  { id: '1', title: 'Big Buck Bunny', url: 'https://lorem.video/720p' },
  { id: '2', title: 'Elephant Dream', url: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ElephantsDream.mp4' },
];

export function PlaylistPlayer() {
  const [activeItem, setActiveItem] = useState(PLAYLIST[0]);

  return (
    <View style={styles.container}>
      <VideoPlayer
        videoUrl={activeItem.url}
        title={activeItem.title}
        play={true}
        style={styles.player}
      />

      <FlatList
        data={PLAYLIST}
        keyExtractor={item => item.id}
        renderItem={({ item }) => (
          <TouchableOpacity
            style={[styles.item, item.id === activeItem.id && styles.activeItem]}
            onPress={() => setActiveItem(item)}
          >
            <Text style={styles.itemText}>{item.title}</Text>
          </TouchableOpacity>
        )}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: '#000' },
  player: { width: '100%', height: 260 },
  item: { padding: 16, borderBottomWidth: 1, borderBottomColor: '#333' },
  activeItem: { backgroundColor: '#222' },
  itemText: { color: '#FFF', fontSize: 16 },
});
### Recipe 5: Authenticated Streams & Hardware DRM (FairPlay / Widevine)
Pass custom headers for authenticated CDN chunks and hardware DRM options:

```tsx
import React from 'react';
import { StyleSheet, View, Platform } from 'react-native';
import { VideoPlayer } from './src';

export function ProtectedStreamPlayer() {
  const isIOS = Platform.OS === 'ios';

  return (
    <View style={styles.container}>
      <VideoPlayer
        style={styles.player}
        videoUrl={
          isIOS
            ? "https://secure-stream.example.com/hls/master.m3u8"
            : "https://secure-stream.example.com/dash/stream.mpd"
        }
        title="Protected Feature Film"
        headers={{
          Authorization: "Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
          "X-Tenant-ID": "enterprise-client-42",
        }}
        drm={
          isIOS
            ? {
                type: "fairplay",
                licenseServerUrl: "https://fps.example.com/get-ckc",
                certificateUrl: "https://fps.example.com/app_cert.cer",
                headers: { "X-FairPlay-Key": "fps_secret" },
              }
            : {
                type: "widevine",
                licenseServerUrl: "https://wv.example.com/get-license",
                multiSession: true,
                headers: { "X-Widevine-Key": "wv_secret" },
              }
        }
      />
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: '#000' },
  player: { width: '100%', height: 260 },
});
```

---

### Recipe 6: Imperative Controls via `VideoPlayerRef`
You can control playback, audio, and fullscreen imperatively using a `ref` handle without triggering parent component re-renders:

```tsx
import React, { useRef } from 'react';
import { View, Button, StyleSheet } from 'react-native';
import { VideoPlayer, VideoPlayerRef } from './src';

export function ImperativePlayer() {
  const playerRef = useRef<VideoPlayerRef>(null);

  return (
    <View style={styles.container}>
      <VideoPlayer
        ref={playerRef}
        videoUrl="https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4"
        style={styles.player}
      />
      <View style={styles.buttonRow}>
        <Button title="Play" onPress={() => playerRef.current?.play()} />
        <Button title="Pause" onPress={() => playerRef.current?.pause()} />
        <Button title="Jump 30s" onPress={() => playerRef.current?.seekTo(30)} />
        <Button title="Mute" onPress={() => playerRef.current?.setMuted(true)} />
        <Button title="Unmute" onPress={() => playerRef.current?.setMuted(false)} />
        <Button title="Vol 50%" onPress={() => playerRef.current?.setVolume(0.5)} />
        <Button title="Fullscreen" onPress={() => playerRef.current?.toggleFullscreen()} />
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: '#000', padding: 16 },
  player: { width: '100%', height: 260 },
  buttonRow: { flexDirection: 'row', flexWrap: 'wrap', gap: 8, marginTop: 16 },
});
```

---

### Recipe 7: Declarative JSON Theming, Replaceable Icons & Custom Scrubber Notch

You can skin the entire player natively using either the bundled configuration or a custom design token object:

#### Option A: Auto-Skin with Bundled Config (`readFromJson={true}`)
```tsx
<VideoPlayer
  videoUrl="https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4"
  title="Bundled JSON Skinning"
  readFromJson={true}
/>
```

#### Option B: Brand Skinning with a Custom Theme Object (`config={...}`)
```tsx
import React from 'react';
import { VideoPlayer, PlayerConfig } from './src';

const netflixTheme: PlayerConfig = {
  theme: {
    accentColor: '#E50914', // Red timeline progress track and slider notch
    trackColor: 'rgba(255, 255, 255, 0.25)',
    bufferColor: 'rgba(229, 9, 20, 0.35)',
  },
  icons: {
    play: require('./assets/icons/custom_play.png'),
    pause: require('./assets/icons/custom_pause.png'),
    sliderThumb: require('./assets/icons/custom_notch.png'), // Replaces default slider thumb
    rewind: 'gobackward.10', // SF Symbol on iOS, drawable on Android
    forward: 'goforward.10',
  },
  behavior: {
    skipInterval: 10, // 10s rewind/forward step
    autoHideTimeout: 3500, // 3.5s auto-hide delay
    showRewindButton: true,
    showForwardButton: true,
    showPlayPauseButton: true,
    showFullscreenButton: true,
  },
};

export function SkinnedPlayer() {
  return (
    <VideoPlayer
      videoUrl="https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4"
      title="Brand Custom Player"
      config={netflixTheme}
    />
  );
}
```

---

### Recipe 8: Ahead-Of-Time (AOT) Build-Time Theming & Asset Bundling

For maximum performance ($0\text{ms}$ runtime overhead), bake your design tokens and custom icon images directly into the native iOS and Android binaries at compile time:

1. **Create `player-theme.json` in your project root**:
   ```json
   {
     "theme": {
       "accentColor": "#E50914",
       "trackColor": "rgba(255, 255, 255, 0.25)",
       "bufferColor": "rgba(229, 9, 20, 0.35)"
     },
     "icons": {
       "play": "./custom-assets/play.png",
       "pause": "./custom-assets/pause.png",
       "sliderThumb": "./custom-assets/notch.png",
       "rewind": "gobackward.10",
       "forward": "goforward.10"
     },
     "behavior": {
       "skipInterval": 10,
       "autoHideTimeout": 4000
     },
     "strict": true
   }
   ```

2. **Run the AOT Theme Compiler**:
   ```bash
   npm run build:theme
   ```
   - Automatically validates colors, numbers, and asset files. If a file is missing, it fails fast with an exact error message.
   - Automatically copies image files to Android `res/drawable/` and iOS resources.
   - Inlines constants into `PlayerThemeGenerated.kt` (Android) and `PlayerThemeGenerated.h` (iOS).

3. **Render `<VideoPlayer />`**:
   Zero props required! The player mounts with your custom theme and icons already compiled into native machine code.

---

### Recipe 9: Compound Headless Components (Code-First Custom Layouts)

Compose custom layouts using `<VideoPlayer />`'s static compound primitives and slots:

```tsx
import React from 'react';
import { StyleSheet, View } from 'react-native';
import { VideoPlayer } from './src';

export function CustomCompoundPlayer() {
  return (
    <VideoPlayer
      videoUrl="https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4"
      title="Custom Headless UI"
      style={styles.player}
    >
      <VideoPlayer.Overlay>
        {/* Top Header */}
        <VideoPlayer.Row style={styles.topRow}>
          <VideoPlayer.BackButton />
          <VideoPlayer.Title />
          <VideoPlayer.Spacer />
          <VideoPlayer.LiveBadge />
        </VideoPlayer.Row>

        {/* Center Primary Playback */}
        <VideoPlayer.Center>
          <VideoPlayer.Row style={styles.centerRow}>
            <VideoPlayer.RewindButton interval={10} />
            <VideoPlayer.PlayPauseButton size="large" />
            <VideoPlayer.ForwardButton interval={10} />
          </VideoPlayer.Row>
        </VideoPlayer.Center>

        {/* Bottom Timeline */}
        <VideoPlayer.Row style={styles.bottomRow}>
          <VideoPlayer.CurrentTime />
          <VideoPlayer.Scrubber style={styles.scrubber} accentColor="#E50914" />
          <VideoPlayer.Duration />
          <VideoPlayer.FullscreenButton />
        </VideoPlayer.Row>
      </VideoPlayer.Overlay>
    </VideoPlayer>
  );
}

const styles = StyleSheet.create({
  player: { width: '100%', height: 260 },
  topRow: { padding: 16, alignItems: 'center', gap: 12 },
  centerRow: { alignItems: 'center', gap: 24 },
  bottomRow: { padding: 16, alignItems: 'center', gap: 12 },
  scrubber: { flex: 1 },
});
```

---

### Recipe 10: Server-Driven UI (SDUI) Declarative Layouts

Pass a dynamic JSON layout schema or remote `layoutUrl` to render remote over-the-air UIs:

```tsx
import React from 'react';
import { VideoPlayer, LayoutNode } from './src';

const tiktokLayout: LayoutNode = {
  type: 'PlayerOverlay',
  props: { autoHide: false },
  children: [
    {
      type: 'Column',
      style: { position: 'absolute', right: 16, bottom: 80, gap: 18, alignItems: 'center' },
      children: [
        { type: 'CustomButton', props: { icon: '❤️', label: '14.2k' }, action: { type: 'custom:event', payload: { id: 'like' } } },
        { type: 'CustomButton', props: { icon: '💬', label: '348' }, action: { type: 'custom:event', payload: { id: 'comment' } } },
        { type: 'CustomButton', props: { icon: '↗️', label: 'Share' }, action: { type: 'custom:event', payload: { id: 'share' } } },
      ],
    },
    {
      type: 'Center',
      visibleIf: 'playback.isPlaying == false',
      children: [{ type: 'PlayPauseButton', props: { size: 64 } }],
    },
    {
      type: 'Scrubber',
      style: { position: 'absolute', bottom: 0, left: 0, right: 0, height: 3 },
      props: { accentColor: '#FFFFFF', trackColor: 'rgba(255,255,255,0.2)' },
    },
  ],
};

export function SDUIPlayer() {
  return (
    <VideoPlayer
      videoUrl="https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4"
      layout={tiktokLayout}
      onAction={(actionId, payload) => {
        console.log('SDUI Action triggered:', actionId, payload);
      }}
    />
  );
}
```

---

## 5. Built-In Native Behaviors (Zero Configuration Required)

When you render `<VideoPlayer />`, the following high-performance native features operate automatically:

1. **Dual-Lane 60/120 FPS Native Controls**:
   * All touch ripples, scrubbing thumbs, rewind/forward steps, and timer displays update **100% inside native views** via the shared C++ state coordinator.
   * Your JavaScript thread is never blocked, and control interactions never stutter.
2. **Smart 5-Second Inactivity Auto-Hide**:
   * While video is actively playing, control overlays smoothly fade out after 5 seconds of inactivity.
   * **Pause Immunity**: When paused, controls remain visible indefinitely so users can inspect titles or read timestamps.
   * **Scrub Immunity**: Dragging the timeline slider keeps controls visible until released.
   * **Tap-to-Toggle**: Tapping anywhere on the video surface toggles control visibility.
3. **3-Phase Jitter-Free Scrub Engine**:
   * When dragging the slider thumb, continuous time updates render smoothly at 60 FPS while deferring native hardware seeks until touch release.
   * If video was playing prior to dragging, playback resumes seamlessly on release.
4. **Apple TV & Android TV Remote D-pad Navigation**:
   * Full remote control focus engine support: default focus on center Play/Pause, with D-pad navigation across Top, Center, and Bottom sections.
5. **Screen Reader Accessibility (VoiceOver & TalkBack)**:
   * Accessible button traits, hit targets ($\ge 44\times 44\text{pt}$ on Apple, $\ge 48\times 48\text{dp}$ on Android), and semantic announcements.

---

## 6. TypeScript Types Reference

Exported from `src/index.tsx`:

```typescript
import { ViewProps, StyleProp, ViewStyle } from 'react-native';

export type DrmType = 'fairplay' | 'widevine';

export interface DrmOptions {
  type?: DrmType;
  licenseServerUrl: string;
  certificateUrl?: string; // FairPlay Application Certificate (.cer)
  headers?: Record<string, string>;
  multiSession?: boolean;
}

export interface VideoPlayerProps extends ViewProps {
  /** Video media URL (HTTP/HTTPS stream or local path) */
  videoUrl: string;
  
  /** Title displayed in the top navigation overlay */
  title?: string;
  
  /** Declarative play/pause flag */
  play?: boolean;
  
  /** Direct seek target in seconds */
  seekTo?: number;
  
  /** Icon size override in points/dp */
  iconSize?: number;

  /** Custom HTTP request headers for manifest and media chunk fetching */
  headers?: Record<string, string>;

  /** Hardware DRM configuration (FairPlay / Widevine) */
  drm?: DrmOptions;
  
  /** Visual container style */
  style?: StyleProp<ViewStyle>;
  
  /** Lifecycle callbacks */
  onScriptLoaded?: (event: { nativeEvent: { result: 'success' | 'error' } }) => void;
  onScriptLoading?: (event: { nativeEvent: { result: 'success' | 'error' } }) => void;
  onScriptError?: (event: { nativeEvent: { result: 'success' | 'error' } }) => void;
  onError?: (event: { nativeEvent: { result: 'success' | 'error' } }) => void;
  onVideoError?: (event: { nativeEvent: { code: number; message: string } }) => void;
  onUnsupportedVideo?: (event: { nativeEvent: { hasVideo: boolean; isVideoSupported: boolean; reason: string } }) => void;
  onPlay?: (event: { nativeEvent: { result: 'success' | 'error' } }) => void;
  onPause?: (event: { nativeEvent: { result: 'success' | 'error' } }) => void;
}
```
