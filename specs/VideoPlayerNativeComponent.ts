import type {
  HostComponent,
  ViewProps,
} from 'react-native';
import { codegenNativeComponent } from 'react-native';
import type {
  BubblingEventHandler,
  Double,
  Int32,
  WithDefault,
} from 'react-native/Libraries/Types/CodegenTypes';

type VideoPlayer = {
  result: 'success' | 'error';
};

type FullscreenChangeEvent = {
  isFullscreen: boolean;
};

// New event types
type ProgressEvent = Readonly<{
  currentTime: Double;
  duration: Double;
  playableDuration: Double;
}>;

type LoadEvent = Readonly<{
  duration: Double;
  naturalSize: Readonly<{
    width: Double;
    height: Double;
  }>;
}>;

type ErrorEvent = Readonly<{
  code: Int32;
  message: string;
}>;

type BufferEvent = Readonly<{
  isBuffering: boolean;
}>;

type PlaybackRateChangeEvent = Readonly<{
  rate: Double;
}>;

type UnsupportedVideoEvent = Readonly<{
  hasVideo: boolean;
  isVideoSupported: boolean;
  reason: string;
}>;

type CustomActionEvent = Readonly<{
  action: string;
  controlId: string;
}>;

export interface NativeProps extends ViewProps {
  videoUrl: string;
  title?: string;
  onScriptLoaded?: BubblingEventHandler<VideoPlayer> | null;
  seekTo?: WithDefault<Int32, -1>;
  play: boolean;
  onScriptLoading?: BubblingEventHandler<VideoPlayer> | null;
  onScriptError?: BubblingEventHandler<VideoPlayer> | null;
  onError?: BubblingEventHandler<VideoPlayer> | null;
  onPlay?: BubblingEventHandler<VideoPlayer> | null;
  onPause?: BubblingEventHandler<VideoPlayer> | null;
  headers?: string;
  drm?: string;
  resizeMode?: string;
  fullscreen?: boolean;
  showFullscreenButton?: WithDefault<boolean, false>;
  autoAdjustSafeArea?: WithDefault<boolean, true>;
  icons?: string;
  accentColor?: string;
  trackColor?: string;
  bufferColor?: string;
  skipInterval?: WithDefault<Int32, 15>;
  showRewindButton?: WithDefault<boolean, true>;
  showForwardButton?: WithDefault<boolean, true>;
  showPlayPauseButton?: WithDefault<boolean, true>;
  showSettingsButton?: WithDefault<boolean, true>;
  autoHideTimeout?: WithDefault<Int32, 5000>;
  controls?: WithDefault<boolean, true>;
  enableCustomLayout?: WithDefault<boolean, false>;
  muted?: WithDefault<boolean, false>;
  volume?: WithDefault<Double, 1.0>;
  loop?: WithDefault<boolean, false>;
  poster?: string;
  onFullscreenChange?: BubblingEventHandler<FullscreenChangeEvent> | null;
  onProgress?: BubblingEventHandler<ProgressEvent>;
  onLoad?: BubblingEventHandler<LoadEvent>;
  onVideoError?: BubblingEventHandler<ErrorEvent>;
  onBuffer?: BubblingEventHandler<BufferEvent>;
  onEnd?: BubblingEventHandler<null>;
  onPlaybackRateChange?: BubblingEventHandler<PlaybackRateChangeEvent>;
  onUnsupportedVideo?: BubblingEventHandler<UnsupportedVideoEvent>;
  onCustomAction?: BubblingEventHandler<CustomActionEvent> | null;
}

export default codegenNativeComponent<NativeProps>(
  'VideoPlayer',
) as HostComponent<NativeProps>;
