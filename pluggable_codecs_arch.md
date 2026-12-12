# Optional Pluggable Codecs & Decoder Extensions Architecture (`pluggable_codecs_arch.md`)

> **Status**: `[PLANNED]` (Post-v1.0 Roadmap)
> **Related Docs**: [ARCHITECTURE.md](file:///Users/ashokammineni/video-player/new_2/Player/ARCHITECTURE.md) | [core_player_arch.md](file:///Users/ashokammineni/video-player/new_2/Player/core_player_arch.md) | [USAGE_GUIDE.md](file:///Users/ashokammineni/video-player/new_2/Player/USAGE_GUIDE.md) | [TASK_STATUS.md](file:///Users/ashokammineni/video-player/new_2/Player/TASK_STATUS.md)

---

## 1. Executive Summary & Design Goals

In **v1.0.0**, the player intentionally delegates decoding strictly to **OS-native playback engines** (`AVPlayer` on iOS/tvOS and `Media3 ExoPlayer` with `MediaCodec` on Android/Android TV) to keep app binary footprints minimal and preserve hardware battery efficiency and DRM compliance.

This specification defines a future **opt-in pluggable codec architecture** so consumers who need broader codec or container support (for example, **AV1** on older Apple/Android silicon, **VP9/WebM** on iOS, or **Matroska/MKV**) can enable software decoders optionally **without bloating the core library for everyone else**.

### Core Design Principles
1. **Zero Default Binary Bloat**: Default builds remain 100% OS-native (`AVPlayer` + `Media3` without third-party decoder binaries). Extra codecs are strictly **opt-in at build time**.
2. **Hardware-First Decoding (`'auto'` Policy)**: Prefer OS hardware decoders (`AVPlayer` / `MediaCodec`) for battery life, thermal limits, and DRM; invoke optional software decoders only when the OS cannot decode the track or when explicitly requested.
3. **Shared C++ Coordinator Invariance**: All playback state, scrubbing, and overlay lifecycle continue running through [PlayerStateCoordinator](file:///Users/ashokammineni/video-player/new_2/Player/cpp/PlayerStateCoordinator.hpp) and [IPlaybackEngineBridge](file:///Users/ashokammineni/video-player/new_2/Player/cpp/IPlaybackEngineBridge.hpp).
4. **Layout & Surface Alignment Invariance (`AGENTS.md` Rules 4 & 5)**: Any fallback video rendering surface (`AVSampleBufferDisplayLayer`, custom `UIView`/`CALayer`, or `VideoSurfaceContainer` / `SurfaceView`) must attach at the exact same origin, coordinate bounds, and safe-area insets as `ControlLayer`.
5. **App Store & License Hygiene**: Prefer permissive **BSD / MIT / LGPL** decoders (e.g., `dav1d`, `libvpx`, LGPL FFmpeg builds) over GPL builds (`x264`/`x265`) for commercial closed-source mobile apps.

---

## 2. Current Configuration Baseline (v1.0 OS-Native)

| Platform | Engine & SDK Baseline | Included Streaming Modules | Built-In Codec Detection |
| :--- | :--- | :--- | :--- |
| **Android / Android TV** | `Media3 ExoPlayer 1.8.0` (`minSdkVersion = 24`) | Opt-in `media3-exoplayer-hls` (`playerIncludeHls`), `media3-exoplayer-dash` (`playerIncludeDash`), scoped `ExtractorsFactory` (`playerFullExtractors=false`) | Checks `C.TRACK_TYPE_VIDEO` `isSupported` in [ReactVideoPlayer.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/ReactVideoPlayer.kt#L335-L348); emits `onUnsupportedVideo` + error `1001`. |
| **iOS / tvOS** | `AVFoundation` / `AVPlayer` (`iOS 15.1+`) | Native HLS, MP4/fMP4, progressive HTTP/file | Checks `AVAssetTrack.isPlayable` & `isDecodable` in [AVPlayerAdapter.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Core/AVPlayerAdapter.mm#L322-L341); emits `onUnsupportedVideo` + error `1001`. |

---

## 3. Planned Two-Layer Opt-In Architecture

Because JavaScript props alone cannot exclude compiled native `.so` or `.xcframework` binaries from an APK/IPA, consumer opt-in is split across **build-time linking** and **runtime policy**:

```mermaid
graph TD
    subgraph Build_OptIn ["Layer 1: Build-Time Opt-In (Controls Binary Size)"]
        AndroidFlags["Android gradle.properties / build.gradle\n(playerEnableAv1, playerEnableVp9, playerEnableFfmpeg)"]
        AppleFlags["iOS SPM Binary Target / Pod Subspec\n(Optional EngineFactory / dav1d XCFramework)"]
    end

    subgraph Runtime_Config ["Layer 2: Runtime Policy (TS / Fabric Props)"]
        DecoderProp["decoderMode: 'auto' | 'hardware' | 'software'"]
    end

    subgraph Playback_Dispatch ["Native Engine Routing"]
        AndroidFactory["BasePlayer.kt\nDefaultRenderersFactory\n(EXTENSION_RENDERER_MODE_ON / PREFER)"]
        AppleRouter["RCTVideoPlayer.mm\nAVPlayerAdapter (Primary)\n-> Optional Fallback Engine (via IPlaybackEngineBridge)"]
    end

    AndroidFlags --> AndroidFactory
    AppleFlags --> AppleRouter
    DecoderProp --> AndroidFactory
    DecoderProp --> AppleRouter
```

### Planned Consumer JS/TS API Surface (Draft)
Extend `PlayerConfig` / `VideoPlayerProps` ([src/index.tsx](file:///Users/ashokammineni/video-player/new_2/Player/src/index.tsx)) and [VideoPlayerNativeComponent.ts](file:///Users/ashokammineni/video-player/new_2/Player/specs/VideoPlayerNativeComponent.ts):

```ts
export type DecoderMode = 'auto' | 'hardware' | 'software';

// Inside PlayerBehaviorConfig or top-level VideoPlayerProps:
// decoderMode?: DecoderMode; // default: 'auto'
```

* **`'auto'` (default):** Use OS hardware decoding first; fall back to bundled optional software decoder(s) if available; only emit `onUnsupportedVideo` (`1001`) if no hardware or registered software decoder supports the track.
* **`'hardware'`:** Strictly use OS hardware decoders (current v1.0 behavior) even if software decoders are linked.
* **`'software'`:** Prefer registered software extension renderers/engines for debugging or bypassing buggy device `MediaCodec` implementations.

---

## 4. Platform-Specific Designs

### A. Android / Android TV (`Media3 ExoPlayer`)
`ExoPlayer` natively supports extension renderers without replacing `VideoSurfaceContainer` or `NetworkAuthManager.buildMediaSourceFactory()`:

1. **Gradle Opt-In Flags** (in `android/gradle.properties` & `android/app/build.gradle`):
   * `playerEnableAv1=true|false` (default `false`)
   * `playerEnableVp9=true|false` (default `false`)
   * `playerEnableFfmpeg=true|false` (default `false`)
2. **`DefaultRenderersFactory` Integration** in [BasePlayer.kt](file:///Users/ashokammineni/video-player/new_2/Player/android/app/src/main/java/com/player/videoplayer/BasePlayer.kt):
   * Configure `DefaultRenderersFactory(context).setExtensionRendererMode(...)`:
     * `EXTENSION_RENDERER_MODE_ON` when `decoderMode === 'auto'`
     * `EXTENSION_RENDERER_MODE_OFF` when `decoderMode === 'hardware'`
     * `EXTENSION_RENDERER_MODE_PREFER` when `decoderMode === 'software'`
   * Pass into `ExoPlayer.Builder(context, renderersFactory)`.
3. **Native `.so` Build Caveat**:
   * Media3 decoder modules (`media3-decoder-av1`, `media3-decoder-vp9`, `media3-decoder-ffmpeg`) require compiled native C/C++ libraries (`dav1d`, `libvpx`, `ffmpeg` per ABI: `armeabi-v7a`, `arm64-v8a`, `x86`, `x86_64`) rather than pure Java/Kotlin jars alone.
   * Note: Upgrading Media3 to `1.9.0+` switches `media3-decoder-av1` to VideoLAN's `dav1d` decoder.

### B. iOS / tvOS (`AVPlayer` + Pluggable Engine Factory)
Unlike ExoPlayer, Apple's **`AVPlayer` does not expose a plugin API** for third-party video decoders. Supporting non-`AVPlayer` codecs (such as AV1 on pre-A17 Pro hardware or VP9/WebM/MKV) requires swapping the playback engine behind an adapter:

1. **Pluggable Engine Protocol (`VideoPlaybackEngine`)**:
   * Extract the engine lifecycle & track-reporting surface currently coupled to `AVPlayerAdapter` in [RCTVideoPlayer.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/RCTVideoPlayer.mm) behind a uniform Objective-C++ protocol backed by `IPlaybackEngineBridge`.
   * Register optional external engine providers via an opt-in registry (`[VideoEngineRegistry registerFallbackEngineFactory:...]`).
2. **Automatic Fallback Flow (when `decoderMode === 'auto'`)**:
   * Primary playback always starts with `AVPlayerAdapter` + `AVPlayerLayer`.
   * If `onVideoTrackSupportDetermined(hasVideo = YES, isVideoSupported = NO)` triggers (or `AVPlayerItemStatusFailed` reports an unsupported format) **and** a fallback engine factory is registered, `RCTVideoPlayer` hands playback off to the fallback engine (preserving `videoUrl`, `headers`, `play`, `seekTo`, `volume`, `muted`, and `resizeMode`) instead of immediately firing `onUnsupportedVideo`.
   * The fallback engine's render view/layer attaches at the exact same bounds and safe-area frame as `ControlLayer` (enforcing `AGENTS.md` Rules 4 & 5).
3. **Two Consumer Engine Choices on iOS**:
   * **Option A — General Fallback Engine (e.g., `VLCKit` or LGPL `FFmpeg` wrapper via SPM `.xcframework`):** Supports nearly all containers/codecs (`AV1`, `VP9`, `MKV`, `FLV`) with complete A/V sync and seeking, at a larger binary footprint (~15–35+ MB depending on codecs included).
   * **Option B — Targeted `dav1d` + `AVSampleBufferDisplayLayer` Pipeline:** Smaller binary footprint (~3–6 MB) focused strictly on AV1 fallback for older iPhones/iPads, but requires custom MP4/fMP4 demuxing, A/V synchronization, and HLS variant handling.

---

## 5. Constraints, DRM & Operational Trade-offs

| Area | Impact & Boundary |
| :--- | :--- |
| **Binary Size** | Default build adds **0 bytes**. Opting into `dav1d`-only adds a few MB; opting into full multi-codec `FFmpeg`/`VLCKit` can add **15–35+ MB** per platform. |
| **FairPlay DRM (iOS)** | `AVContentKeySession` ([NetworkAuthManager.mm](file:///Users/ashokammineni/video-player/new_2/Player/ios/VideoPlayer/Network/NetworkAuthManager.mm#L62-L76)) is strictly tied to `AVPlayer` / `AVURLAsset`. **Third-party software decoders cannot decrypt FairPlay streams.** |
| **Widevine DRM (Android)** | Works seamlessly alongside Media3 `DefaultRenderersFactory` when using supported containers/CDM pipelines, though secure L1 paths require hardware `MediaCodec` decoders. |
| **Picture-in-Picture (PiP)** | On iOS, `AVPictureInPictureController` with a custom software decoder requires `AVSampleBufferDisplayLayer` (`AVPictureInPictureControllerContentSource`) rather than `AVPlayerLayer`. |
| **Battery & Thermals** | Software decoding (1080p60 / 4K) increases CPU load and battery draw compared to hardware silicon. |
| **Software Licenses** | Consumers shipping closed-source App Store apps must ensure opted-in builds use **BSD / MIT / LGPL** (`dav1d`, `libvpx`, LGPL FFmpeg) and avoid **GPL** codec configurations. |

---

## 6. Phased Implementation Checklist (`[PLANNED]`)

- [ ] **Phase 1 — Android Media3 Opt-In Wiring**: Add Gradle flags, `DefaultRenderersFactory` mode switching in `BasePlayer.kt`, and automated Robolectric tests verifying `decoderMode` and `onUnsupportedVideo` behavior.
- [ ] **Phase 2 — iOS Engine Protocol Abstraction**: Refactor `RCTVideoPlayer.mm` to consume a `VideoPlaybackEngine` protocol over `IPlaybackEngineBridge` with fallback handoff before emitting `onUnsupportedVideo`.
- [ ] **Phase 3 — Optional Consumer Packages & JS API**: Add `decoderMode` prop to `specs/VideoPlayerNativeComponent.ts` & `src/index.tsx`, optional SPM `.xcframework` / Gradle recipes, and full Jest + ASan + visual alignment test parity (`AGENTS.md` Rule 12).
