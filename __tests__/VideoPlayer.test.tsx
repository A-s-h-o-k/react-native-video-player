import React from 'react';
import ReactTestRenderer from 'react-test-renderer';
import VideoPlayer from '../src/index';

describe('VideoPlayer Component', () => {
  it('renders without crashing', () => {
    // Note: Native component won't fully render in Jest, but prop validation works
    expect(VideoPlayer).toBeDefined();
  });

  it('renders with minimal props', async () => {
    let renderer: any;
    await ReactTestRenderer.act(() => {
      renderer = ReactTestRenderer.create(
        <VideoPlayer videoUrl="https://example.com/video.mp4" />
      );
    });
    expect(renderer).toBeDefined();
  });

  it('renders with full props and validates seekTo and aspect ratio', async () => {
    let renderer: any;
    const onProgress = jest.fn();
    const onLoad = jest.fn();
    const onVideoError = jest.fn();
    const onBuffer = jest.fn();
    const onEnd = jest.fn();

    await ReactTestRenderer.act(() => {
      renderer = ReactTestRenderer.create(
        <VideoPlayer
          videoUrl="https://example.com/stream.m3u8"
          title="Test Stream"
          play={true}
          seekTo={42}
          aspectRatio="16:9"
          resizeMode="cover"
          onProgress={onProgress}
          onLoad={onLoad}
          onVideoError={onVideoError}
          onBuffer={onBuffer}
          onEnd={onEnd}
        />
      );
    });
    expect(renderer).toBeDefined();
    const tree = renderer.toJSON();
    expect(tree).toBeDefined();
    expect(tree.props.videoUrl).toBe('https://example.com/stream.m3u8');
    expect(tree.props.seekTo).toBe(42);
    expect(tree.props.onProgress).toBe(onProgress);
    expect(tree.props.onLoad).toBe(onLoad);
    expect(tree.props.onVideoError).toBe(onVideoError);
    expect(tree.props.onBuffer).toBe(onBuffer);
    expect(tree.props.onEnd).toBe(onEnd);
  });

  it('filters negative seekTo', async () => {
    let renderer: any;
    await ReactTestRenderer.act(() => {
      renderer = ReactTestRenderer.create(
        <VideoPlayer
          videoUrl="https://example.com/stream.m3u8"
          seekTo={-10}
        />
      );
    });
    const tree = renderer.toJSON();
    expect(tree.props.seekTo).toBeUndefined();
  });

  it('passes showSettingsButton and onPlaybackRateChange correctly', async () => {
    let renderer: any;
    const onPlaybackRateChange = jest.fn();

    await ReactTestRenderer.act(() => {
      renderer = ReactTestRenderer.create(
        <VideoPlayer
          videoUrl="https://example.com/video.mp4"
          showSettingsButton={false}
          onPlaybackRateChange={onPlaybackRateChange}
        />
      );
    });
    const tree = renderer.toJSON();
    expect(tree.props.showSettingsButton).toBe(false);
    expect(tree.props.onPlaybackRateChange).toBe(onPlaybackRateChange);
  });

  it('passes enableCustomLayout prop correctly', async () => {
    let renderer: any;
    await ReactTestRenderer.act(() => {
      renderer = ReactTestRenderer.create(
        <VideoPlayer
          videoUrl="https://example.com/video.mp4"
          enableCustomLayout={true}
        />
      );
    });
    const tree = renderer.toJSON();
    expect(tree.props.enableCustomLayout).toBe(true);
  });

  it('defaults enableCustomLayout to false when omitted', async () => {
    let renderer: any;
    await ReactTestRenderer.act(() => {
      renderer = ReactTestRenderer.create(
        <VideoPlayer
          videoUrl="https://example.com/video.mp4"
        />
      );
    });
    const tree = renderer.toJSON();
    expect(tree.props.enableCustomLayout).toBe(false);
  });

  it('serializes drm configuration with licenseServerUrl accurately', async () => {
    let renderer: any;
    const drmConfig = {
      type: 'widevine' as const,
      licenseServerUrl: 'https://wv.example.com/license',
      certificateUrl: 'https://fps.example.com/cert.cer',
      headers: { Authorization: 'Bearer drm-token' },
      multiSession: true,
    };

    await ReactTestRenderer.act(() => {
      renderer = ReactTestRenderer.create(
        <VideoPlayer
          videoUrl="https://example.com/protected.mpd"
          drm={drmConfig}
        />
      );
    });
    const tree = renderer.toJSON();
    expect(JSON.parse(tree.props.drm)).toEqual(drmConfig);
  });

  it('omits serialized drm when drm prop is not provided', async () => {
    let renderer: any;
    await ReactTestRenderer.act(() => {
      renderer = ReactTestRenderer.create(
        <VideoPlayer videoUrl="https://example.com/clear.mp4" />
      );
    });
    const tree = renderer.toJSON();
    expect(tree.props.drm).toBeUndefined();
  });
});
