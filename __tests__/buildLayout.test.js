const fs = require('fs');
const path = require('path');
const {
  generateKotlinCode,
  generateObjCImpl,
  generateObjCHeader,
  resolveCustomLayout,
} = require('../scripts/build-layout');

describe('AOT Build-Time Layout Compiler (scripts/build-layout.js)', () => {
  const layoutFilePath = path.resolve(__dirname, '../src/default-player-layout.json');
  let defaultLayout;

  beforeAll(() => {
    const raw = fs.readFileSync(layoutFilePath, 'utf8');
    defaultLayout = JSON.parse(raw);
  });

  it('compiles Default Template JSON into pure Native Kotlin with buildDefault and buildCustom', () => {
    const kotlinCode = generateKotlinCode(defaultLayout, null);
    expect(kotlinCode).toContain('package com.player.ui.generated');
    expect(kotlinCode).toContain('object GeneratedPlayerLayout');
    expect(kotlinCode).toContain('const val HAS_CUSTOM_LAYOUT_OVERRIDE: Boolean = false');
    expect(kotlinCode).toContain('fun buildDefault(context: Context): NativeLayoutResult');
    expect(kotlinCode).toContain('fun buildCustom(context: Context): NativeLayoutResult');
    expect(kotlinCode).toContain('NativeColumn(context)');
    expect(kotlinCode).toContain('NativeRow(context)');
    expect(kotlinCode).toContain('NativeCenterCluster(context)');
    expect(kotlinCode).toContain('NativeButton(context)');
    expect(kotlinCode).toContain('NativeScrubber(context)');
    expect(kotlinCode).toContain('NativeTimeLabel(context)');
    expect(kotlinCode).toContain('NativeTextLabel(context)');
    expect(kotlinCode).toContain('NativeSpacer(context)');
    expect(kotlinCode).toContain('setSpacingDp(12)');
    expect(kotlinCode).toContain('setSpacingDp(32)');
    expect(kotlinCode).toContain('LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1.0f)');
    expect(kotlinCode).toContain('textLabels = textLabels');
  });

  it('compiles Default Template JSON into pure Native Objective-C++ with buildDefaultLayout and buildCustomLayout', () => {
    const objcHeader = generateObjCHeader();
    expect(objcHeader).toContain('+ (NativeLayoutResult *)buildDefaultLayout;');
    expect(objcHeader).toContain('+ (NativeLayoutResult *)buildCustomLayout;');
    expect(objcHeader).toContain('+ (BOOL)hasCustomLayoutOverride;');

    const objcCode = generateObjCImpl(defaultLayout, null);
    expect(objcCode).toContain('@implementation GeneratedPlayerLayout');
    expect(objcCode).toContain('+ (NativeLayoutResult *)buildDefaultLayout');
    expect(objcCode).toContain('+ (NativeLayoutResult *)buildCustomLayout');
    expect(objcCode).toContain('[[NativeColumn alloc]');
    expect(objcCode).toContain('[[NativeRow alloc]');
    expect(objcCode).toContain('[[NativeCenterCluster alloc]');
    expect(objcCode).toContain('[[NativeButton alloc]');
    expect(objcCode).toContain('[[NativeScrubber alloc]');
    expect(objcCode).toContain('[[NativeTimeLabel alloc]');
    expect(objcCode).toContain('[[NativeTextLabel alloc]');
    expect(objcCode).toContain('[[NativeSpacer alloc]');
    expect(objcCode).toContain('textLabels:textLabels');
  });

  it('compiles distinct Custom Template override when custom layout is provided and escapes special characters', () => {
    const customLayout = {
      theme: {
        accentColor: '#00FF00',
      },
      root: {
        type: 'column',
        id: 'custom_root',
        children: [
          {
            type: 'title',
            id: 'custom_title',
            text: 'Hero "Movie" $100',
          },
          {
            type: 'button',
            id: 'custom_play',
            action: 'player:togglePlay',
            icon: 'play.fill',
            size: 'custom',
            customDimension: 60,
            accessibility: { label: 'Play "Custom"', hint: 'Starts $playback' },
          },
        ],
      },
    };

    const kotlinCode = generateKotlinCode(defaultLayout, customLayout);
    expect(kotlinCode).toContain('const val HAS_CUSTOM_LAYOUT_OVERRIDE: Boolean = true');
    expect(kotlinCode).toContain('text = "Hero \\"Movie\\" \\$100"');
    expect(kotlinCode).toContain('customDimensionDp = 60');
    expect(kotlinCode).toContain('configureAccessibility("Play \\"Custom\\"", "Starts \\$playback")');

    const objcCode = generateObjCImpl(defaultLayout, customLayout);
    expect(objcCode).toContain('+ (BOOL)hasCustomLayoutOverride {\n    return YES;');
    expect(objcCode).toContain('.text = @"Hero \\"Movie\\" $100";');
    expect(objcCode).toContain('.customDimension = 60.0;');
  });

  it('inlines theme tokens directly into native machine code constants', () => {
    const kotlinCode = generateKotlinCode(defaultLayout, null);
    expect(kotlinCode).toContain('NativeThemeSystem.accentColor =');
    expect(kotlinCode).toContain('NativeThemeSystem.trackColor =');
    expect(kotlinCode).toContain('NativeThemeSystem.bufferColor =');

    const objcCode = generateObjCImpl(defaultLayout, null);
    expect(objcCode).toContain('theme.accentColor =');
    expect(objcCode).toContain('theme.trackColor =');
    expect(objcCode).toContain('theme.bufferColor =');
  });

  it('supports partial section overrides and null section omission in scripts/build-layout.js', () => {
    const partialCustom = {
      theme: { accentColor: '#00AAFF' },
      sections: {
        center_controls: null,
        bottom_bar: {
          type: 'row',
          id: 'bottom_bar',
          style: {
            backgroundColor: '#00000099',
            cornerRadius: 16,
            borderColor: '#FFFFFF',
            borderWidth: 1,
            padding: [8, 12, 8, 12],
            spacing: 10,
          },
          children: [
            { type: 'button', id: 'btn_mute', action: 'player:toggleMute', fallbackRes: 'ic_volume_up', size: 'small' },
            { type: 'text', id: 'badge_live', text: 'LIVE', fontSize: 12 },
            { type: 'scrubber', id: 'timeline_scrubber' },
            { type: 'button', id: 'btn_next', action: 'custom:next_episode', fallbackRes: 'ic_media_ff', size: 'small' },
          ],
        },
      },
    };

    const resolved = resolveCustomLayout(defaultLayout, partialCustom);
    expect(resolved.theme.accentColor).toBe('#00AAFF');

    const kotlinCode = generateKotlinCode(defaultLayout, partialCustom);
    const kotlinCustomBody = kotlinCode.split('fun buildCustom(context: Context): NativeLayoutResult {')[1];
    expect(kotlinCode).toContain('const val HAS_CUSTOM_LAYOUT_OVERRIDE: Boolean = true');
    expect(kotlinCustomBody).toContain('controlsById["top_bar"]');
    expect(kotlinCustomBody).not.toContain('controlsById["center_controls"]');
    expect(kotlinCustomBody).toContain('setContainerStyle(Color.argb(153, 0, 0, 0), 16.0f, Color.argb(255, 255, 255, 255), 1.0f)');
    expect(kotlinCustomBody).toContain('controlIdentifier = "btn_mute"');
    expect(kotlinCustomBody).toContain('actionIdentifier = "player:toggleMute"');
    expect(kotlinCustomBody).toContain('com.player.R.drawable.ic_volume_up');
    expect(kotlinCustomBody).toContain('isDynamicTitle = false');
    expect(kotlinCustomBody).toContain('text = "LIVE"');
    expect(kotlinCustomBody).toContain('actionIdentifier = "custom:next_episode"');

    const objcCode = generateObjCImpl(defaultLayout, partialCustom);
    const objcCustomBody = objcCode.split('+ (NativeLayoutResult *)buildCustomLayout {')[1];
    expect(objcCode).toContain('+ (BOOL)hasCustomLayoutOverride {\n    return YES;');
    expect(objcCustomBody).toContain('controlsById[@"top_bar"]');
    expect(objcCustomBody).not.toContain('controlsById[@"center_controls"]');
    expect(objcCustomBody).toContain('setContainerBackgroundColor:[UIColor colorWithRed:0.000 green:0.000 blue:0.000 alpha:0.600] cornerRadius:16.0 borderColor:[UIColor colorWithRed:1.000 green:1.000 blue:1.000 alpha:1.000] borderWidth:1.0');
    expect(objcCustomBody).toContain('.controlIdentifier = @"btn_mute";');
    expect(objcCustomBody).toContain('.actionIdentifier = @"player:toggleMute";');
    expect(objcCustomBody).toContain('.isDynamicTitle = NO;');
    expect(objcCustomBody).toContain('.isDynamicTitle = YES;');
  });
});
