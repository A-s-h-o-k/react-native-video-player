# Video Player Context & Headless Hooks Specification (`video_player_context_arch.md`)

## 1. Overview & Purpose

`VideoPlayerContext` provides the central state bus and imperative dispatch bridge for Tier 2 (Compound Headless Components) and Tier 3 (Server-Driven UI).

It enables developers to build 100% custom video player UIs in React Native JSX without managing complex internal video playback state machines, timer loops, or ref boilerplate.

---

## 2. Architecture & Data Flow

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│ REACT NATIVE COMPONENT TREE                                                            │
│                                                                                        │
│   <VideoPlayer.Root>  (VideoPlayerContext.Provider)                                    │
│   │                                                                                    │
│   ├── <VideoPlayer.Surface />  (Native AVPlayerLayer / PlayerView)                     │
│   │                                                                                    │
│   └── <VideoPlayer.Overlay>                                                            │
│       ├── <VideoPlayer.TopBar>                                                         │
│       ├── <VideoPlayer.CenterCluster>                                                  │
│       └── <VideoPlayer.BottomBar>                                                      │
│           └── <VideoPlayer.Scrubber />  (useVideoTimeline)                             │
└─────────────────────────────────────────▲──────────────────────────────────────────────┘
                                          │
                                          │ Context Dispatch & Native Events
                                          ▼
┌────────────────────────────────────────────────────────────────────────────────────────┐
│ VideoPlayerContextValue                                                                │
│ • State Snapshot: isPlaying, currentTime, duration, bufferedTime, isBuffering, etc.     │
│ • Ref Actions: play(), pause(), seekTo(t), setVolume(v), setMuted(m), toggleFullscreen()│
│ • UI State: isControlsVisible, autoHideTimeout, resetAutoHideTimer()                   │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 3. Context Value Interface Contract

```typescript
export interface VideoPlayerContextState {
  // Playback state
  isPlaying: boolean;
  isBuffering: boolean;
  hasEnded: boolean;
  playbackRate: number;
  
  // Timing & Telemetry
  currentTime: number;
  duration: number;
  playableDuration: number;
  progress: number; // 0.0 to 1.0
  
  // Audio state
  volume: number; // 0.0 to 1.0
  isMuted: boolean;
  
  // Display & UI state
  isFullscreen: boolean;
  isControlsVisible: boolean;
  autoHideTimeout: number; // ms
  
  // Stream attributes
  isLive: boolean;
  title?: string;
  videoUrl: string;
}

export interface VideoPlayerContextActions {
  play: () => void;
  pause: () => void;
  togglePlay: () => void;
  seekTo: (seconds: number) => void;
  seekRelative: (deltaSeconds: number) => void;
  setVolume: (volume: number) => void;
  setMuted: (muted: boolean) => void;
  toggleMute: () => void;
  toggleFullscreen: () => void;
  setControlsVisible: (visible: boolean) => void;
  resetAutoHideTimer: () => void;
}

export interface VideoPlayerContextValue {
  state: VideoPlayerContextState;
  actions: VideoPlayerContextActions;
}
```

---

## 4. Headless Hooks Catalog

To prevent unnecessary re-renders across the entire component tree, specialized selector hooks extract only the state slices needed by specific primitives:

### `useVideoControls()`
Extracts core playback states and play/pause commands:
```typescript
const { isPlaying, isBuffering, play, pause, togglePlay } = useVideoControls();
```

### `useVideoTimeline()`
Extracts timing, scrub calculations, and seek actions:
```typescript
const { currentTime, duration, playableDuration, progress, seekTo, seekRelative } = useVideoTimeline();
```

### `useVideoAudio()`
Extracts volume and mute toggles:
```typescript
const { volume, isMuted, setVolume, setMuted, toggleMute } = useVideoAudio();
```

### `useVideoFullscreen()`
Extracts fullscreen states and toggle command:
```typescript
const { isFullscreen, toggleFullscreen } = useVideoFullscreen();
```

### `useVideoOverlay()`
Controls overlay visibility, scrims, and auto-hide timers:
```typescript
const { isControlsVisible, setControlsVisible, resetAutoHideTimer } = useVideoOverlay();
```

---

## 5. Performance & Memory Safety
1. **Selector Throttling**: Low-frequency hooks (`useVideoControls`, `useVideoFullscreen`) only re-render on discrete state changes.
2. **Timeline Decoupling**: High-frequency scrubber interactions bypass React re-renders during active drag phases using internal gesture tracking.
3. **Clean Teardown**: Auto-hide timers automatically clear when the provider unmounts.
