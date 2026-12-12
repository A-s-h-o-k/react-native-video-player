import React, {
  forwardRef,
  useEffect,
  useImperativeHandle,
  useRef,
  useState,
} from 'react';
import {
  ImageSourcePropType,
  StyleSheet,
  ViewProps,
} from 'react-native';

import VideoPlayerNativeComponent from '../specs/VideoPlayerNativeComponent';
import defaultPlayerConfig from './default-player-config.json';
import { parseAspectRatio, serializeIcons } from './utils';

export { parseAspectRatio, serializeIcons } from './utils';

export type DrmType = 'fairplay' | 'widevine';

export interface PlayerThemeConfig {
  /** Brand accent color for scrubber notch (thumb) and active progress track */
  accentColor?: string;
  /** Background timeline track color */
  trackColor?: string;
  /** Buffered chunks progress bar color */
  bufferColor?: string;
}

export interface PlayerBehaviorConfig {
  /** Seek step interval in seconds for rewind and forward buttons (default: 15) */
  skipInterval?: number;
  /** Controls overlay auto-hide inactivity timeout in milliseconds (default: 5000, 0 = always visible) */
  autoHideTimeout?: number;
  /** Whether to display the rewind button in the center controls (default: true) */
  showRewindButton?: boolean;
  /** Whether to display the fast forward button in the center controls (default: true) */
  showForwardButton?: boolean;
  /** Whether to display the center play/pause button (default: true) */
  showPlayPauseButton?: boolean;
  /** Whether to display the settings gear button in the top bar (default: true) */
  showSettingsButton?: boolean;
  /** Whether to display the fullscreen button in the bottom bar (default: false) */
  showFullscreenButton?: boolean;
  /** Whether to display the native control overlay (default: true) */
  controls?: boolean;
}

export interface PlayerConfig {
  /** Visual color theme tokens */
  theme?: PlayerThemeConfig;
  /** Complete icon replacement map (local assets, SF Symbols, drawables, or remote URLs) */
  icons?: PlayerIcons;
  /** Playback and overlay behavior configuration */
  behavior?: PlayerBehaviorConfig;
}

export interface PlayerIcons {
  /** Custom icon for Play state */
  play?: ImageSourcePropType | string;
  /** Custom icon for Pause state */
  pause?: ImageSourcePropType | string;
  /** Custom icon for Replay state (when video ends) */
  replay?: ImageSourcePropType | string;
  /** Custom icon for Rewind / Step backward */
  rewind?: ImageSourcePropType | string;
  /** Custom icon for Fast-Forward / Step forward */
  forward?: ImageSourcePropType | string;
  /** Custom icon for Enter Fullscreen */
  fullscreenEnter?: ImageSourcePropType | string;
  /** Custom icon for Exit Fullscreen */
  fullscreenExit?: ImageSourcePropType | string;
  /** Custom graphic/icon replacing the slider scrubber notch (thumb) */
  sliderThumb?: ImageSourcePropType | string;
  /** Custom icon for Back / Dismiss button */
  back?: ImageSourcePropType | string;
  /** Custom icon for Captions / Closed Captions toggle */
  captions?: ImageSourcePropType | string;
  /** Custom icon for Settings menu */
  settings?: ImageSourcePropType | string;
  /** Custom icon for Muted speaker state (`player:toggleMute`) */
  mute?: ImageSourcePropType | string;
  /** Custom icon for Unmuted speaker state (`player:toggleMute`) */
  unmute?: ImageSourcePropType | string;
}

export interface DrmOptions {
  /** DRM encryption scheme ('fairplay' on iOS/tvOS, 'widevine' on Android/Fire TV) */
  type?: DrmType;
  /** License acquisition endpoint URL */
  licenseServerUrl: string;
  /** Apple FairPlay Application Certificate URL (.cer) */
  certificateUrl?: string;
  /** Custom authentication / token headers passed to license server */
  headers?: Record<string, string>;
  /** Whether to allow multiple DRM sessions for concurrent keys */
  multiSession?: boolean;
}

export interface VideoProgressEvent {
  currentTime: number;
  duration: number;
  playableDuration: number;
}

export interface VideoLoadEvent {
  duration: number;
  naturalSize: {
    width: number;
    height: number;
  };
}

export interface VideoErrorEvent {
  code: number;
  message: string;
}

export interface VideoBufferEvent {
  isBuffering: boolean;
}

export interface VideoPlaybackRateChangeEvent {
  rate: number;
}

export interface UnsupportedVideoEvent {
  hasVideo: boolean;
  isVideoSupported: boolean;
  reason: string;
}

export interface VideoCustomActionEvent {
  action: string;
  controlId: string;
}

export interface VideoPlayerRef {
  /** Starts playback */
  play: () => void;
  /** Pauses playback */
  pause: () => void;
  /** Seeks playhead to specific second timestamp */
  seekTo: (seconds: number) => void;
  /** Sets audio volume (0.0 to 1.0) */
  setVolume: (volume: number) => void;
  /** Mutes or unmutes audio playback */
  setMuted: (muted: boolean) => void;
  /** Toggles native fullscreen */
  toggleFullscreen: () => void;
}

export interface VideoPlayerProps extends ViewProps {
  /** Media URL (HLS .m3u8, MP4, DASH .mpd, or local file) */
  videoUrl: string;
  /** Video title displayed in the top navigation overlay */
  title?: string;
  /** Declarative playback state (true = playing, false = paused) */
  play?: boolean;
  /** Whether the audio is muted (default: false) */
  muted?: boolean;
  /** Audio playback volume from 0.0 (silent) to 1.0 (full) (default: 1.0) */
  volume?: number;
  /** Whether the video loops continuously when reaching the end (default: false) */
  loop?: boolean;
  /** Custom poster / cover image URL displayed before playback starts */
  poster?: string;
  /** Scaling mode for the video surface ('contain', 'cover', 'stretch') */
  resizeMode?: 'contain' | 'cover' | 'stretch';
  /** Target aspect ratio override (e.g. 16/9, '16:9', or 1.777) */
  aspectRatio?: number | string;
  /** Seek playhead to specific second timestamp */
  seekTo?: number;
  /** Custom HTTP request headers for playlist manifest and segment chunk fetching */
  headers?: Record<string, string>;
  /** Hardware DRM configuration (FairPlay / Widevine) */
  drm?: DrmOptions;
  /** Controlled native fullscreen toggle */
  fullscreen?: boolean;
  /** Whether to render the fullscreen toggle button in the bottom bar (default: false) */
  showFullscreenButton?: boolean;
  /** Smart safe area cutout clearance (default: true) */
  autoAdjustSafeArea?: boolean;
  /** Whether to auto-load configuration from the bundled default-player-config.json (default: false) */
  readFromJson?: boolean;
  /** Declarative JSON design tokens / theme configuration object */
  config?: PlayerConfig;
  /** Complete icon replacement map (local assets, SF Symbols, drawables, or remote URLs) */
  icons?: PlayerIcons;
  /** Brand accent color for scrubber notch (thumb) and active progress track */
  accentColor?: string;
  /** Background timeline track color */
  trackColor?: string;
  /** Buffered chunks progress bar color */
  bufferColor?: string;
  /** Seek step interval in seconds for rewind and forward buttons (default: 15) */
  skipInterval?: number;
  /** Whether to display the rewind button in the center controls (default: true) */
  showRewindButton?: boolean;
  /** Whether to display the fast forward button in the center controls (default: true) */
  showForwardButton?: boolean;
  /** Whether to display the center play/pause button (default: true) */
  showPlayPauseButton?: boolean;
  /** Whether to display the settings gear button in the top bar (default: true) */
  showSettingsButton?: boolean;
  /** Controls overlay auto-hide inactivity timeout in milliseconds (default: 5000, 0 = always visible) */
  autoHideTimeout?: number;
  /** Whether to display the native control overlay (default: true). Set false for headless/custom JSX overlays. */
  controls?: boolean;
  /** Whether to enable the AOT-compiled custom native layout (`player-layout.json`) instead of the compiled Default Template (`default-player-layout.json`) (default: false) */
  enableCustomLayout?: boolean;
  /** Fired when native fullscreen state changes */
  onFullscreenChange?: (event: { nativeEvent: { isFullscreen: boolean } }) => void;
  /** Fired when media metadata is parsed and first frame decodes */
  onScriptLoaded?: (event: { nativeEvent: { result: 'success' | 'error' } }) => void;
  /** Fired during initial buffer load */
  onScriptLoading?: (event: { nativeEvent: { result: 'success' | 'error' } }) => void;
  /** Fired if component fails to instantiate */
  onScriptError?: (event: { nativeEvent: { result: 'success' | 'error' } }) => void;
  /** Fired on playback error (network stall, decoding failure, DRM rejection) */
  onError?: (event: { nativeEvent: { result: 'success' | 'error' } }) => void;
  /** Fired when playback transitions to Playing */
  onPlay?: (event: { nativeEvent: { result: 'success' | 'error' } }) => void;
  /** Fired when playback transitions to Paused */
  onPause?: (event: { nativeEvent: { result: 'success' | 'error' } }) => void;
  /** Fired periodically during playback with timing and buffer stats */
  onProgress?: (event: { nativeEvent: VideoProgressEvent }) => void;
  /** Fired when media is loaded with duration and natural video dimensions */
  onLoad?: (event: { nativeEvent: VideoLoadEvent }) => void;
  /** Fired on video playback error */
  onVideoError?: (event: { nativeEvent: VideoErrorEvent }) => void;
  /** Fired when buffering state changes */
  onBuffer?: (event: { nativeEvent: VideoBufferEvent }) => void;
  /** Fired when video reaches the end */
  onEnd?: (event: { nativeEvent: null }) => void;
  /** Fired when playback rate is changed */
  onPlaybackRateChange?: (event: { nativeEvent: VideoPlaybackRateChangeEvent }) => void;
  /** Fired when video format/codec is not supported by the OS (audio-only fallback) */
  onUnsupportedVideo?: (event: { nativeEvent: UnsupportedVideoEvent }) => void;
  /** Fired when a custom AOT layout button triggers a non-built-in action identifier (e.g. `custom:next_episode`) */
  onCustomAction?: (event: { nativeEvent: VideoCustomActionEvent }) => void;
}

const VideoPlayerBase = forwardRef<VideoPlayerRef, VideoPlayerProps>(
  (
    {
      videoUrl,
      title,
      play = false,
      muted = false,
      volume = 1.0,
      loop = false,
      poster,
      resizeMode = 'contain',
      aspectRatio,
      seekTo,
      headers,
      drm,
      fullscreen,
      showFullscreenButton,
      autoAdjustSafeArea = true,
      readFromJson = false,
      config,
      icons,
      accentColor,
      trackColor,
      bufferColor,
      skipInterval,
      showRewindButton,
      showForwardButton,
      showPlayPauseButton,
      showSettingsButton,
      autoHideTimeout,
      controls,
      enableCustomLayout = false,
      onScriptLoaded,
      onScriptLoading,
      onScriptError,
      onError,
      onPlay,
      onPause,
      onFullscreenChange,
      onProgress,
      onLoad,
      onVideoError,
      onBuffer,
      onEnd,
      onPlaybackRateChange,
      onUnsupportedVideo,
      onCustomAction,
      style,
      ...props
    },
    ref
  ) => {
    // 0. Imperative state management allowing both props and ref commands
    const [internalPlay, setInternalPlay] = useState<boolean>(play);
    const [internalMuted, setInternalMuted] = useState<boolean>(muted);
    const [internalVolume, setInternalVolume] = useState<number>(volume);
    const [internalSeekTo, setInternalSeekTo] = useState<number | undefined>(seekTo);
    const [internalFullscreen, setInternalFullscreen] = useState<boolean | undefined>(fullscreen);

    useEffect(() => {
      setInternalPlay(play);
    }, [play]);

    useEffect(() => {
      setInternalMuted(muted);
    }, [muted]);

    useEffect(() => {
      setInternalVolume(volume);
    }, [volume]);

    useEffect(() => {
      setInternalSeekTo(seekTo);
    }, [seekTo]);

    useEffect(() => {
      setInternalFullscreen(fullscreen);
    }, [fullscreen]);

    const playerRefBridge = useRef<VideoPlayerRef>({
      play: () => setInternalPlay(true),
      pause: () => setInternalPlay(false),
      seekTo: (seconds: number) => setInternalSeekTo(seconds),
      setVolume: (vol: number) => setInternalVolume(Math.max(0, Math.min(1, vol))),
      setMuted: (isMute: boolean) => setInternalMuted(isMute),
      toggleFullscreen: () => setInternalFullscreen((prev) => !prev),
    });

    useImperativeHandle(ref, () => playerRefBridge.current);

    // 1. Resolve configuration hierarchy:
    // Priority: Explicit prop > config object > defaultPlayerConfig (if readFromJson)
    const baseConfig: PlayerConfig = (readFromJson || config)
      ? {
          theme: { ...(readFromJson ? defaultPlayerConfig.theme : {}), ...(config?.theme || {}) },
          icons: { ...(readFromJson ? defaultPlayerConfig.icons : {}), ...(config?.icons || {}) },
          behavior: { ...(readFromJson ? defaultPlayerConfig.behavior : {}), ...(config?.behavior || {}) },
        }
      : {};

    const resolvedAccentColor = accentColor ?? baseConfig.theme?.accentColor;
    const resolvedTrackColor = trackColor ?? baseConfig.theme?.trackColor;
    const resolvedBufferColor = bufferColor ?? baseConfig.theme?.bufferColor;

    const mergedIcons: PlayerIcons | undefined = (icons || baseConfig.icons)
      ? { ...(baseConfig.icons || {}), ...(icons || {}) }
      : undefined;

    const resolvedSkipInterval = skipInterval ?? baseConfig.behavior?.skipInterval ?? 15;
    const resolvedAutoHideTimeout = autoHideTimeout ?? baseConfig.behavior?.autoHideTimeout ?? 5000;
    const resolvedShowRewindButton = showRewindButton ?? baseConfig.behavior?.showRewindButton ?? true;
    const resolvedShowForwardButton = showForwardButton ?? baseConfig.behavior?.showForwardButton ?? true;
    const resolvedShowPlayPauseButton = showPlayPauseButton ?? baseConfig.behavior?.showPlayPauseButton ?? true;
    const resolvedShowSettingsButton = showSettingsButton ?? baseConfig.behavior?.showSettingsButton ?? true;
    const resolvedShowFullscreenButton = showFullscreenButton ?? baseConfig.behavior?.showFullscreenButton ?? false;

    const resolvedControls = controls !== undefined ? controls : (baseConfig.behavior?.controls ?? true);

    const serializedHeaders = headers ? JSON.stringify(headers) : undefined;
    const serializedDrm = drm ? JSON.stringify(drm) : undefined;
    const serializedIcons = serializeIcons(mergedIcons);
    const computedAspectRatio = parseAspectRatio(aspectRatio);
    const validatedSeekTo = internalSeekTo != null && internalSeekTo >= 0 ? internalSeekTo : undefined;

    return (
      <VideoPlayerNativeComponent
        style={[
          styles.defaultStyle,
          computedAspectRatio ? { aspectRatio: computedAspectRatio } : null,
          style,
        ]}
        videoUrl={videoUrl}
        title={title}
        play={internalPlay}
        muted={internalMuted}
        volume={internalVolume}
        loop={loop}
        poster={poster}
        resizeMode={resizeMode}
        seekTo={validatedSeekTo}
        headers={serializedHeaders}
        drm={serializedDrm}
        fullscreen={internalFullscreen}
        showFullscreenButton={resolvedShowFullscreenButton}
        autoAdjustSafeArea={autoAdjustSafeArea}
        icons={serializedIcons}
        accentColor={resolvedAccentColor}
        trackColor={resolvedTrackColor}
        bufferColor={resolvedBufferColor}
        skipInterval={resolvedSkipInterval}
        showRewindButton={resolvedShowRewindButton}
        showForwardButton={resolvedShowForwardButton}
        showPlayPauseButton={resolvedShowPlayPauseButton}
        showSettingsButton={resolvedShowSettingsButton}
        autoHideTimeout={resolvedAutoHideTimeout}
        controls={resolvedControls}
        enableCustomLayout={enableCustomLayout}
        onScriptLoaded={onScriptLoaded}
        onScriptLoading={onScriptLoading}
        onScriptError={onScriptError}
        onError={onError}
        onFullscreenChange={onFullscreenChange}
        onProgress={onProgress}
        onPlay={onPlay}
        onPause={onPause}
        onBuffer={onBuffer}
        onEnd={onEnd}
        onLoad={onLoad}
        onVideoError={onVideoError}
        onPlaybackRateChange={onPlaybackRateChange}
        onUnsupportedVideo={onUnsupportedVideo}
        onCustomAction={onCustomAction}
        {...props}
      />
    );
  }
);

export const VideoPlayer = VideoPlayerBase;

const styles = StyleSheet.create({
  defaultStyle: {
    width: '100%',
    height: '100%',
    backgroundColor: '#000000',
  },
});

export default VideoPlayer;
