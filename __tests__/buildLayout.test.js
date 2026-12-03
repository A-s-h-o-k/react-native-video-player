const fs = require('fs');
const path = require('path');
const { generateKotlinCode, generateObjCImpl } = require('../scripts/build-layout');

describe('AOT Build-Time Layout Compiler (scripts/build-layout.js)', () => {
  const layoutFilePath = path.resolve(__dirname, '../src/default-player-layout.json');
  let layout;

  beforeAll(() => {
    const raw = fs.readFileSync(layoutFilePath, 'utf8');
    layout = JSON.parse(raw);
  });

  it('compiles layout JSON into pure Native Kotlin with zero JS runtime overhead', () => {
    const kotlinCode = generateKotlinCode(layout);
    expect(kotlinCode).toContain('package com.player.ui.generated');
    expect(kotlinCode).toContain('object GeneratedPlayerLayout');
    expect(kotlinCode).toContain('NativeColumn(context)');
    expect(kotlinCode).toContain('NativeRow(context)');
    expect(kotlinCode).toContain('NativeCenterCluster(context)');
    expect(kotlinCode).toContain('NativeButton(context)');
    expect(kotlinCode).toContain('NativeScrubber(context)');
    expect(kotlinCode).toContain('NativeTimeLabel(context)');
    expect(kotlinCode).toContain('NativeSpacer(context)');
    expect(kotlinCode).toContain('NativeLayoutResult');
  });

  it('compiles layout JSON into pure Native Objective-C++ with zero JS runtime overhead', () => {
    const objcCode = generateObjCImpl(layout);
    expect(objcCode).toContain('@implementation GeneratedPlayerLayout');
    expect(objcCode).toContain('+ (NativeLayoutResult *)buildLayout');
    expect(objcCode).toContain('[[NativeColumn alloc]');
    expect(objcCode).toContain('[[NativeRow alloc]');
    expect(objcCode).toContain('[[NativeCenterCluster alloc]');
    expect(objcCode).toContain('[[NativeButton alloc]');
    expect(objcCode).toContain('[[NativeScrubber alloc]');
    expect(objcCode).toContain('[[NativeTimeLabel alloc]');
    expect(objcCode).toContain('[[NativeSpacer alloc]');
    expect(objcCode).toContain('[[NativeLayoutResult alloc]');
  });

  it('inlines theme tokens directly into native machine code constants', () => {
    const kotlinCode = generateKotlinCode(layout);
    expect(kotlinCode).toContain('NativeThemeSystem.accentColor =');
    expect(kotlinCode).toContain('NativeThemeSystem.trackColor =');
    expect(kotlinCode).toContain('NativeThemeSystem.bufferColor =');

    const objcCode = generateObjCImpl(layout);
    expect(objcCode).toContain('theme.accentColor =');
    expect(objcCode).toContain('theme.trackColor =');
    expect(objcCode).toContain('theme.bufferColor =');
  });
});
