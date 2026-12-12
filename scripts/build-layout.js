#!/usr/bin/env node

/**
 * scripts/build-layout.js
 *
 * Ahead-Of-Time (AOT) Build-Time Layout Compiler for Enterprise React Native Video Player.
 * Compiles `src/default-player-layout.json` into Default Template methods and optional
 * root `player-layout.json` (falling back to default) into Custom Template methods across
 * Kotlin and Objective-C++.
 *
 * Guaranteed 0% JavaScript runtime overhead and 0ms JSON parsing latency on cold start.
 */

const fs = require('fs');
const path = require('path');

const ROOT_DIR = path.resolve(__dirname, '..');
const LAYOUT_FILE_DEFAULT = path.join(ROOT_DIR, 'src/default-player-layout.json');
const LAYOUT_FILE_CUSTOM = path.join(ROOT_DIR, 'player-layout.json');

const ANDROID_OUTPUT_DIR = path.join(ROOT_DIR, 'android/app/src/main/java/com/player/ui/generated');
const ANDROID_OUTPUT_FILE = path.join(ANDROID_OUTPUT_DIR, 'GeneratedPlayerLayout.kt');

const IOS_OUTPUT_DIR = path.join(ROOT_DIR, 'ios/VideoPlayer/Generated');
const IOS_HEADER_FILE = path.join(IOS_OUTPUT_DIR, 'GeneratedPlayerLayout.h');
const IOS_IMPL_FILE = path.join(IOS_OUTPUT_DIR, 'GeneratedPlayerLayout.mm');

function ensureDir(dir) {
  if (!fs.existsSync(dir)) {
    fs.mkdirSync(dir, { recursive: true });
  }
}

function escapeKotlinString(value) {
  return String(value)
    .replace(/\\/g, '\\\\')
    .replace(/"/g, '\\"')
    .replace(/\n/g, '\\n')
    .replace(/\r/g, '\\r')
    .replace(/\$/g, '\\$');
}

function escapeObjCString(value) {
  return String(value)
    .replace(/\\/g, '\\\\')
    .replace(/"/g, '\\"')
    .replace(/\n/g, '\\n')
    .replace(/\r/g, '\\r');
}

function parseColorToRgba(colorStr) {
  if (!colorStr) return { r: 1, g: 1, b: 1, a: 1 };
  const str = String(colorStr).trim();
  if (str.startsWith('#')) {
    let hex = str.slice(1);
    if (hex.length === 3) {
      hex = hex.split('').map((c) => c + c).join('') + 'FF';
    } else if (hex.length === 6) {
      hex = hex + 'FF';
    }
    const num = parseInt(hex, 16);
    if (!Number.isNaN(num)) {
      return {
        r: ((num >>> 24) & 255) / 255,
        g: ((num >>> 16) & 255) / 255,
        b: ((num >>> 8) & 255) / 255,
        a: (num & 255) / 255,
      };
    }
  } else if (str.startsWith('rgba') || str.startsWith('rgb')) {
    const match = str.match(/\(([^)]+)\)/);
    if (match) {
      const parts = match[1].split(',').map((p) => parseFloat(p.trim()));
      return {
        r: Math.max(0, Math.min(255, parts[0] || 0)) / 255,
        g: Math.max(0, Math.min(255, parts[1] || 0)) / 255,
        b: Math.max(0, Math.min(255, parts[2] || 0)) / 255,
        a: parts[3] !== undefined ? Math.max(0, Math.min(1, parts[3])) : 1,
      };
    }
  }
  return { r: 1, g: 1, b: 1, a: 1 };
}

function rgbaToKotlinColor(colorStr) {
  const { r, g, b, a } = parseColorToRgba(colorStr);
  const aInt = Math.round(a * 255);
  const rInt = Math.round(r * 255);
  const gInt = Math.round(g * 255);
  const bInt = Math.round(b * 255);
  return `Color.argb(${aInt}, ${rInt}, ${gInt}, ${bInt})`;
}

function rgbaToObjCColor(colorStr) {
  const { r, g, b, a } = parseColorToRgba(colorStr);
  return `[UIColor colorWithRed:${r.toFixed(3)} green:${g.toFixed(3)} blue:${b.toFixed(3)} alpha:${a.toFixed(3)}]`;
}

function normalizePadding(padding) {
  if (Array.isArray(padding) && padding.length === 4) {
    return padding.map((n) => Number(n) || 0);
  }
  if (typeof padding === 'number' && !Number.isNaN(padding)) {
    return [padding, padding, padding, padding];
  }
  return [0, 0, 0, 0];
}

function mapButtonSizeKotlin(size) {
  switch ((size || '').toLowerCase()) {
    case 'small': return 'NativeButtonSize.SMALL';
    case 'large': return 'NativeButtonSize.LARGE';
    case 'custom': return 'NativeButtonSize.CUSTOM';
    case 'medium':
    default: return 'NativeButtonSize.MEDIUM';
  }
}

function mapButtonStyleKotlin(style) {
  switch ((style || '').toLowerCase()) {
    case 'clear': return 'NativeButtonStyle.CLEAR';
    case 'solid': return 'NativeButtonStyle.SOLID';
    case 'translucent_circle':
    default: return 'NativeButtonStyle.TRANSLUCENT_CIRCLE';
  }
}

function mapTimeModeKotlin(mode) {
  switch ((mode || '').toLowerCase()) {
    case 'duration': return 'NativeTimeLabelMode.DURATION';
    case 'remaining': return 'NativeTimeLabelMode.REMAINING';
    case 'combined': return 'NativeTimeLabelMode.COMBINED';
    case 'live': return 'NativeTimeLabelMode.LIVE';
    case 'elapsed':
    default: return 'NativeTimeLabelMode.ELAPSED';
  }
}

function mapFallbackDrawableKotlin(resName) {
  switch (resName) {
    case 'ic_arrow_back': return 'com.player.R.drawable.ic_arrow_back';
    case 'ic_settings': return 'com.player.R.drawable.ic_settings';
    case 'ic_aspect_ratio': return 'com.player.R.drawable.ic_aspect_ratio';
    case 'ic_speed': return 'com.player.R.drawable.ic_speed';
    case 'ic_replay': return 'com.player.R.drawable.ic_replay';
    case 'ic_media_play': return 'android.R.drawable.ic_media_play';
    case 'ic_media_pause': return 'android.R.drawable.ic_media_pause';
    case 'ic_media_rew': return 'android.R.drawable.ic_media_rew';
    case 'ic_media_ff': return 'android.R.drawable.ic_media_ff';
    case 'ic_menu_rotate': return 'android.R.drawable.ic_menu_rotate';
    case 'ic_menu_revert': return 'android.R.drawable.ic_menu_revert';
    case 'ic_menu_crop': return 'android.R.drawable.ic_menu_crop';
    case 'ic_menu_close_clear_cancel': return 'android.R.drawable.ic_menu_close_clear_cancel';
    case 'ic_menu_info_details': return 'android.R.drawable.ic_menu_info_details';
    case 'ic_volume_up': return 'com.player.R.drawable.ic_volume_up';
    case 'ic_volume_off': return 'com.player.R.drawable.ic_volume_off';
    default:
      if (resName && typeof resName === 'string') {
        const escaped = escapeKotlinString(resName);
        return `context.resources.getIdentifier("${escaped}", "drawable", context.packageName).takeIf { it != 0 } ?: com.player.R.drawable.ic_replay`;
      }
      return 'com.player.R.drawable.ic_replay';
  }
}

function mapButtonSizeObjC(size) {
  switch ((size || '').toLowerCase()) {
    case 'small': return 'NativeButtonSizeSmall';
    case 'large': return 'NativeButtonSizeLarge';
    case 'custom': return 'NativeButtonSizeCustom';
    case 'medium':
    default: return 'NativeButtonSizeMedium';
  }
}

function mapButtonStyleObjC(style) {
  switch ((style || '').toLowerCase()) {
    case 'clear': return 'NativeButtonStyleClear';
    case 'solid': return 'NativeButtonStyleSolid';
    case 'translucent_circle':
    default: return 'NativeButtonStyleTranslucentCircle';
  }
}

function mapTimeModeObjC(mode) {
  switch ((mode || '').toLowerCase()) {
    case 'duration': return 'NativeTimeLabelModeDuration';
    case 'remaining': return 'NativeTimeLabelModeRemaining';
    case 'combined': return 'NativeTimeLabelModeCombined';
    case 'live': return 'NativeTimeLabelModeLive';
    case 'elapsed':
    default: return 'NativeTimeLabelModeElapsed';
  }
}

function cloneJson(obj) {
  return obj ? JSON.parse(JSON.stringify(obj)) : null;
}

function applySectionOverrides(node, sections) {
  if (!node || typeof node !== 'object') return node;
  if (node.id && Object.prototype.hasOwnProperty.call(sections, node.id)) {
    const replacement = sections[node.id];
    if (replacement === null) {
      return null;
    }
    if (typeof replacement === 'object') {
      const cloned = cloneJson(replacement);
      if (!cloned.id) cloned.id = node.id;
      return cloned;
    }
  }
  const copy = { ...node };
  if (Array.isArray(copy.children)) {
    copy.children = copy.children
      .map((child) => applySectionOverrides(child, sections))
      .filter((child) => child !== null);
  }
  return copy;
}

function resolveCustomLayout(defaultLayout, customLayout) {
  if (!customLayout) return null;
  const mergedTheme = {
    ...(defaultLayout.theme || {}),
    ...(customLayout.theme || {}),
  };

  if (customLayout.root && typeof customLayout.root === 'object') {
    return {
      ...defaultLayout,
      ...customLayout,
      theme: mergedTheme,
      root: cloneJson(customLayout.root),
    };
  }

  if (customLayout.sections && typeof customLayout.sections === 'object') {
    const baseRoot = cloneJson(defaultLayout.root || defaultLayout);
    const patchedRoot = applySectionOverrides(baseRoot, customLayout.sections) || baseRoot;
    return {
      ...defaultLayout,
      ...customLayout,
      theme: mergedTheme,
      root: patchedRoot,
    };
  }

  return {
    ...defaultLayout,
    ...customLayout,
    theme: mergedTheme,
    root: cloneJson(defaultLayout.root || defaultLayout),
  };
}

function emitContainerCardStyleKotlin(node, safeVar, indent, statements) {
  const style = node.style || {};
  const hasBg = typeof style.backgroundColor === 'string' && style.backgroundColor.trim().length > 0;
  const radius = Number(style.cornerRadius) || 0;
  const hasBorderColor = typeof style.borderColor === 'string' && style.borderColor.trim().length > 0;
  const borderWidth = Number(style.borderWidth) || 0;
  if (!hasBg && radius <= 0 && !(hasBorderColor && borderWidth > 0)) {
    return;
  }
  const bgExpr = hasBg ? rgbaToKotlinColor(style.backgroundColor) : 'null';
  const borderColorExpr = hasBorderColor ? rgbaToKotlinColor(style.borderColor) : 'null';
  statements.push(
    `${indent}    setContainerStyle(${bgExpr}, ${radius.toFixed(1)}f, ${borderColorExpr}, ${borderWidth.toFixed(1)}f)`
  );
}

function emitContainerCardStyleObjC(node, safeVar, statements) {
  const style = node.style || {};
  const hasBg = typeof style.backgroundColor === 'string' && style.backgroundColor.trim().length > 0;
  const radius = Number(style.cornerRadius) || 0;
  const hasBorderColor = typeof style.borderColor === 'string' && style.borderColor.trim().length > 0;
  const borderWidth = Number(style.borderWidth) || 0;
  if (!hasBg && radius <= 0 && !(hasBorderColor && borderWidth > 0)) {
    return;
  }
  const bgExpr = hasBg ? rgbaToObjCColor(style.backgroundColor) : 'nil';
  const borderColorExpr = hasBorderColor ? rgbaToObjCColor(style.borderColor) : 'nil';
  statements.push(
    `    [${safeVar} setContainerBackgroundColor:${bgExpr} cornerRadius:${radius.toFixed(1)} borderColor:${borderColorExpr} borderWidth:${borderWidth.toFixed(1)}];`
  );
}

function generateKotlinBody(layout, indent = '        ') {
  const root = layout.root || layout;
  let varCounter = 0;
  const statements = [];

  function addChildKotlin(parentVar, parentType, childVar, childType) {
    if (!parentVar) return;
    if (parentType === 'column') {
      if (childType === 'spacer') {
        statements.push(`${indent}${parentVar}.addView(${childVar}, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1.0f))`);
      } else if (childType === 'center_cluster') {
        statements.push(`${indent}${parentVar}.addView(${childVar}, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply { gravity = Gravity.CENTER_HORIZONTAL })`);
      } else {
        statements.push(`${indent}${parentVar}.addView(${childVar}, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))`);
      }
    } else if (parentType === 'row') {
      if (childType === 'spacer' || childType === 'scrubber' || childType === 'title') {
        statements.push(`${indent}${parentVar}.addView(${childVar}, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1.0f))`);
      } else {
        statements.push(`${indent}${parentVar}.addView(${childVar}, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))`);
      }
    } else {
      statements.push(`${indent}${parentVar}.addView(${childVar}, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))`);
    }
  }

  function walk(node, parentVar, parentType) {
    varCounter++;
    const type = (node.type || '').toLowerCase();
    const id = node.id || `view_${varCounter}`;
    const safeBase = id.replace(/[^a-zA-Z0-9_]/g, '_') || 'node';
    const safeVar = `node_${varCounter}_${safeBase}`;
    const escapedId = escapeKotlinString(id);

    switch (type) {
      case 'column': {
        const padding = normalizePadding(node.style?.padding);
        const spacing = Number(node.style?.spacing) || 0;
        const align = (node.style?.alignment || '').toLowerCase();
        statements.push(`${indent}val ${safeVar} = NativeColumn(context).apply {`);
        if (spacing > 0) {
          statements.push(`${indent}    setSpacingDp(${Math.round(spacing)})`);
        }
        if (padding.some((p) => p !== 0)) {
          statements.push(`${indent}    setPaddingDp(${Math.round(padding[3])}, ${Math.round(padding[0])}, ${Math.round(padding[1])}, ${Math.round(padding[2])})`);
        }
        if (align === 'center') {
          statements.push(`${indent}    gravity = Gravity.CENTER_HORIZONTAL`);
        } else if (align === 'leading' || align === 'left') {
          statements.push(`${indent}    gravity = Gravity.START`);
        } else if (align === 'trailing' || align === 'right') {
          statements.push(`${indent}    gravity = Gravity.END`);
        }
        emitContainerCardStyleKotlin(node, safeVar, indent, statements);
        statements.push(`${indent}}`);
        statements.push(`${indent}controlsById["${escapedId}"] = ${safeVar}`);
        addChildKotlin(parentVar, parentType, safeVar, type);
        if (Array.isArray(node.children)) {
          node.children.forEach((c) => walk(c, safeVar, type));
        }
        return safeVar;
      }
      case 'row': {
        const padding = normalizePadding(node.style?.padding);
        const spacing = Number(node.style?.spacing) || 0;
        const align = (node.style?.alignment || '').toLowerCase();
        statements.push(`${indent}val ${safeVar} = NativeRow(context).apply {`);
        if (spacing > 0) {
          statements.push(`${indent}    setSpacingDp(${Math.round(spacing)})`);
        }
        if (padding.some((p) => p !== 0)) {
          statements.push(`${indent}    setPaddingDp(${Math.round(padding[3])}, ${Math.round(padding[0])}, ${Math.round(padding[1])}, ${Math.round(padding[2])})`);
        }
        if (align === 'center') {
          statements.push(`${indent}    gravity = Gravity.CENTER_VERTICAL`);
        } else if (align === 'top') {
          statements.push(`${indent}    gravity = Gravity.TOP`);
        } else if (align === 'bottom') {
          statements.push(`${indent}    gravity = Gravity.BOTTOM`);
        }
        emitContainerCardStyleKotlin(node, safeVar, indent, statements);
        statements.push(`${indent}}`);
        statements.push(`${indent}controlsById["${escapedId}"] = ${safeVar}`);
        addChildKotlin(parentVar, parentType, safeVar, type);
        if (Array.isArray(node.children)) {
          node.children.forEach((c) => walk(c, safeVar, type));
        }
        return safeVar;
      }
      case 'center_cluster': {
        const padding = normalizePadding(node.style?.padding);
        const spacing = node.style?.spacing !== undefined ? Number(node.style.spacing) : 24;
        statements.push(`${indent}val ${safeVar} = NativeCenterCluster(context).apply {`);
        statements.push(`${indent}    setSpacingDp(${Math.round(spacing)})`);
        if (padding.some((p) => p !== 0)) {
          statements.push(`${indent}    setPaddingDp(${Math.round(padding[3])}, ${Math.round(padding[0])}, ${Math.round(padding[1])}, ${Math.round(padding[2])})`);
        }
        emitContainerCardStyleKotlin(node, safeVar, indent, statements);
        statements.push(`${indent}}`);
        statements.push(`${indent}controlsById["${escapedId}"] = ${safeVar}`);
        addChildKotlin(parentVar, parentType, safeVar, type);
        if (Array.isArray(node.children)) {
          node.children.forEach((c) => walk(c, safeVar, type));
        }
        return safeVar;
      }
      case 'spacer': {
        statements.push(`${indent}val ${safeVar} = NativeSpacer(context)`);
        statements.push(`${indent}controlsById["${escapedId}"] = ${safeVar}`);
        addChildKotlin(parentVar, parentType, safeVar, type);
        return safeVar;
      }
      case 'button': {
        const sizeEnum = mapButtonSizeKotlin(node.size);
        const styleEnum = mapButtonStyleKotlin(node.style);
        const fallback = mapFallbackDrawableKotlin(node.fallbackRes);
        statements.push(`${indent}val ${safeVar} = NativeButton(context).apply {`);
        statements.push(`${indent}    buttonSize = ${sizeEnum}`);
        if ((node.size || '').toLowerCase() === 'custom' && node.customDimension) {
          statements.push(`${indent}    customDimensionDp = ${Math.round(Number(node.customDimension) || 48)}`);
        }
        statements.push(`${indent}    buttonStyle = ${styleEnum}`);
        statements.push(`${indent}    controlIdentifier = "${escapedId}"`);
        if (node.action) {
          statements.push(`${indent}    actionIdentifier = "${escapeKotlinString(node.action)}"`);
        }
        if (node.icon) {
          statements.push(`${indent}    setIconSource("${escapeKotlinString(node.icon)}", ${fallback})`);
        } else if (node.fallbackRes) {
          statements.push(`${indent}    setIconSource(null, ${fallback})`);
        }
        if (node.badge) {
          statements.push(`${indent}    setBadgeText("${escapeKotlinString(node.badge)}")`);
        }
        if (node.accessibility?.label) {
          const hintArg = node.accessibility.hint ? `"${escapeKotlinString(node.accessibility.hint)}"` : 'null';
          statements.push(`${indent}    configureAccessibility("${escapeKotlinString(node.accessibility.label)}", ${hintArg})`);
        }
        statements.push(`${indent}}`);
        statements.push(`${indent}controlsById["${escapedId}"] = ${safeVar}`);
        statements.push(`${indent}buttons.add(${safeVar})`);
        addChildKotlin(parentVar, parentType, safeVar, type);
        return safeVar;
      }
      case 'scrubber': {
        statements.push(`${indent}val ${safeVar} = NativeScrubber(context).apply {`);
        if (node.trackHeight) {
          statements.push(`${indent}    trackHeightDp = ${Number(node.trackHeight).toFixed(1)}f`);
        }
        if (node.thumbDiameter) {
          statements.push(`${indent}    thumbDiameterDp = ${Number(node.thumbDiameter).toFixed(1)}f`);
        }
        statements.push(`${indent}}`);
        statements.push(`${indent}controlsById["${escapedId}"] = ${safeVar}`);
        statements.push(`${indent}scrubbers.add(${safeVar})`);
        addChildKotlin(parentVar, parentType, safeVar, type);
        return safeVar;
      }
      case 'time_label': {
        const modeEnum = mapTimeModeKotlin(node.mode);
        const tapToggle = node.tapToToggle === true;
        statements.push(`${indent}val ${safeVar} = NativeTimeLabel(context).apply {`);
        statements.push(`${indent}    mode = ${modeEnum}`);
        statements.push(`${indent}    tapToToggle = ${tapToggle}`);
        if (node.fontSize) {
          statements.push(`${indent}    fontSizeSp = ${Number(node.fontSize).toFixed(1)}f`);
        }
        statements.push(`${indent}}`);
        statements.push(`${indent}controlsById["${escapedId}"] = ${safeVar}`);
        statements.push(`${indent}timeLabels.add(${safeVar})`);
        addChildKotlin(parentVar, parentType, safeVar, type);
        return safeVar;
      }
      case 'title':
      case 'text': {
        const initialText = node.text ?? node.title;
        statements.push(`${indent}val ${safeVar} = NativeTextLabel(context).apply {`);
        statements.push(`${indent}    isDynamicTitle = ${type === 'title'}`);
        if (initialText) {
          statements.push(`${indent}    text = "${escapeKotlinString(initialText)}"`);
        }
        if (node.fontSize) {
          statements.push(`${indent}    fontSizeSp = ${Number(node.fontSize).toFixed(1)}f`);
        }
        if (node.maxLines) {
          statements.push(`${indent}    maxLinesCount = ${Math.round(Number(node.maxLines) || 1)}`);
        }
        statements.push(`${indent}}`);
        statements.push(`${indent}controlsById["${escapedId}"] = ${safeVar}`);
        statements.push(`${indent}textLabels.add(${safeVar})`);
        addChildKotlin(parentVar, parentType, safeVar, type);
        return safeVar;
      }
      default:
        return null;
    }
  }

  const rootVar = walk(root, null, null);
  return { rootVar, statements };
}

function generateKotlinThemeMethod(methodName, theme) {
  const t = theme || {};
  return `    fun ${methodName}() {
        NativeThemeSystem.accentColor = ${rgbaToKotlinColor(t.accentColor || '#E50914')}
        NativeThemeSystem.trackColor = ${rgbaToKotlinColor(t.trackColor || 'rgba(255,255,255,0.25)')}
        NativeThemeSystem.bufferColor = ${rgbaToKotlinColor(t.bufferColor || 'rgba(255,255,255,0.45)')}
        NativeThemeSystem.controlBackgroundColor = ${rgbaToKotlinColor(t.controlBackgroundColor || 'rgba(0,0,0,0.55)')}
        NativeThemeSystem.textColor = ${rgbaToKotlinColor(t.textColor || '#FFFFFF')}
        NativeThemeSystem.cornerRadiusDp = ${(Number(t.cornerRadius) || 8).toFixed(1)}f
        NativeThemeSystem.pressScale = ${(Number(t.pressScale) || 0.92).toFixed(2)}f
        NativeThemeSystem.focusScale = ${(Number(t.focusScale) || 1.15).toFixed(2)}f
    }`;
}

function generateKotlinBuildMethod(methodName, themeMethodName, layout) {
  const { rootVar, statements } = generateKotlinBody(layout);
  return `    fun ${methodName}(context: Context): NativeLayoutResult {
        ${themeMethodName}()

        val controlsById = mutableMapOf<String, View>()
        val buttons = mutableListOf<NativeButton>()
        val scrubbers = mutableListOf<NativeScrubber>()
        val timeLabels = mutableListOf<NativeTimeLabel>()
        val textLabels = mutableListOf<NativeTextLabel>()

${statements.join('\n')}

        return NativeLayoutResult(
            rootView = ${rootVar},
            controlsById = controlsById,
            buttons = buttons,
            scrubbers = scrubbers,
            timeLabels = timeLabels,
            textLabels = textLabels
        )
    }`;
}

function generateKotlinCode(defaultLayout, customLayout) {
  const resolvedCustom = resolveCustomLayout(defaultLayout, customLayout) || defaultLayout;
  const hasCustomOverride = Boolean(customLayout);
  const defaultBlock = generateKotlinBuildMethod('buildDefault', 'applyDefaultThemeTokens', defaultLayout);
  const customBlock = generateKotlinBuildMethod('buildCustom', 'applyCustomThemeTokens', resolvedCustom);
  const combinedSource = `${defaultBlock}\n${customBlock}`;

  const controlClasses = [
    'NativeButton',
    'NativeButtonSize',
    'NativeButtonStyle',
    'NativeCenterCluster',
    'NativeColumn',
    'NativeRow',
    'NativeScrubber',
    'NativeSpacer',
    'NativeTextLabel',
    'NativeTimeLabel',
    'NativeTimeLabelMode',
  ].filter((cls) => new RegExp(`\\b${cls}\\b`).test(combinedSource));

  const controlImports = controlClasses
    .map((cls) => `import com.player.ui.controls.${cls}`)
    .join('\n');

  return `package com.player.ui.generated

import android.content.Context
import android.graphics.Color
import android.view.Gravity
import android.view.View
import android.widget.LinearLayout
import com.player.ui.base.NativeThemeSystem
${controlImports}
import com.player.ui.layout.NativeLayoutResult

/**
 * AUTO-GENERATED AT BUILD TIME BY scripts/build-layout.js
 * DO NOT EDIT DIRECTLY.
 * Ingests default and custom layout JSON at build time to produce 100% native compiled views (0ms parse time).
 */
object GeneratedPlayerLayout {

    const val HAS_CUSTOM_LAYOUT_OVERRIDE: Boolean = ${hasCustomOverride}

    fun build(context: Context): NativeLayoutResult = buildCustom(context)

${defaultBlock}

${customBlock}

${generateKotlinThemeMethod('applyDefaultThemeTokens', defaultLayout.theme)}

${generateKotlinThemeMethod('applyCustomThemeTokens', resolvedCustom.theme)}
}
`;
}

function generateObjCHeader() {
  return `//
//  GeneratedPlayerLayout.h
//  Player
//
//  AUTO-GENERATED AT BUILD TIME BY scripts/build-layout.js
//  DO NOT EDIT DIRECTLY.
//

#import <UIKit/UIKit.h>
#import "../Controls/NativeLayoutResult.h"

NS_ASSUME_NONNULL_BEGIN

@interface GeneratedPlayerLayout : NSObject

/** Whether a root player-layout.json override was compiled */
+ (BOOL)hasCustomLayoutOverride;

/** Builds the pre-compiled default template layout (from src/default-player-layout.json) */
+ (NativeLayoutResult *)buildDefaultLayout;

/** Builds the pre-compiled custom template layout (from player-layout.json, or default fallback) */
+ (NativeLayoutResult *)buildCustomLayout;

/** Alias for buildCustomLayout */
+ (NativeLayoutResult *)buildLayout;

/** Applies compiled theme tokens to NativeThemeSystem */
+ (void)applyDefaultThemeTokens;
+ (void)applyCustomThemeTokens;

@end

NS_ASSUME_NONNULL_END
`;
}

function generateObjCBody(layout) {
  const root = layout.root || layout;
  let varCounter = 0;
  const statements = [];

  function walk(node, parentVar) {
    varCounter++;
    const type = (node.type || '').toLowerCase();
    const id = node.id || `view_${varCounter}`;
    const safeBase = id.replace(/[^a-zA-Z0-9_]/g, '_') || 'node';
    const safeVar = `node_${varCounter}_${safeBase}`;
    const escapedId = escapeObjCString(id);

    switch (type) {
      case 'column': {
        const padding = normalizePadding(node.style?.padding);
        const spacing = Number(node.style?.spacing) || 0;
        const align = (node.style?.alignment || '').toLowerCase();
        statements.push(`    NativeColumn *${safeVar} = [[NativeColumn alloc] initWithSpacing:${spacing}];`);
        if (padding.some((p) => p !== 0)) {
          statements.push(`    [${safeVar} setPaddingInsets:UIEdgeInsetsMake(${padding[0]}, ${padding[3]}, ${padding[2]}, ${padding[1]})];`);
        }
        if (align === 'center') {
          statements.push(`    ${safeVar}.alignment = UIStackViewAlignmentCenter;`);
        } else if (align === 'leading' || align === 'left') {
          statements.push(`    ${safeVar}.alignment = UIStackViewAlignmentLeading;`);
        } else if (align === 'trailing' || align === 'right') {
          statements.push(`    ${safeVar}.alignment = UIStackViewAlignmentTrailing;`);
        }
        emitContainerCardStyleObjC(node, safeVar, statements);
        statements.push(`    controlsById[@"${escapedId}"] = ${safeVar};`);
        if (parentVar) {
          statements.push(`    [${parentVar} addArrangedSubview:${safeVar}];`);
        }
        if (Array.isArray(node.children)) {
          node.children.forEach((c) => walk(c, safeVar));
        }
        return safeVar;
      }
      case 'row': {
        const padding = normalizePadding(node.style?.padding);
        const spacing = Number(node.style?.spacing) || 0;
        const align = (node.style?.alignment || '').toLowerCase();
        statements.push(`    NativeRow *${safeVar} = [[NativeRow alloc] initWithSpacing:${spacing}];`);
        if (padding.some((p) => p !== 0)) {
          statements.push(`    [${safeVar} setPaddingInsets:UIEdgeInsetsMake(${padding[0]}, ${padding[3]}, ${padding[2]}, ${padding[1]})];`);
        }
        if (align === 'center') {
          statements.push(`    ${safeVar}.alignment = UIStackViewAlignmentCenter;`);
        } else if (align === 'top') {
          statements.push(`    ${safeVar}.alignment = UIStackViewAlignmentTop;`);
        } else if (align === 'bottom') {
          statements.push(`    ${safeVar}.alignment = UIStackViewAlignmentBottom;`);
        }
        emitContainerCardStyleObjC(node, safeVar, statements);
        statements.push(`    controlsById[@"${escapedId}"] = ${safeVar};`);
        if (parentVar) {
          statements.push(`    [${parentVar} addArrangedSubview:${safeVar}];`);
        }
        if (Array.isArray(node.children)) {
          node.children.forEach((c) => walk(c, safeVar));
        }
        return safeVar;
      }
      case 'center_cluster': {
        const padding = normalizePadding(node.style?.padding);
        const spacing = node.style?.spacing !== undefined ? Number(node.style.spacing) : 24;
        statements.push(`    NativeCenterCluster *${safeVar} = [[NativeCenterCluster alloc] initWithSpacing:${spacing}];`);
        if (padding.some((p) => p !== 0)) {
          statements.push(`    [${safeVar} setPaddingInsets:UIEdgeInsetsMake(${padding[0]}, ${padding[3]}, ${padding[2]}, ${padding[1]})];`);
        }
        emitContainerCardStyleObjC(node, safeVar, statements);
        statements.push(`    controlsById[@"${escapedId}"] = ${safeVar};`);
        if (parentVar) {
          statements.push(`    [${parentVar} addArrangedSubview:${safeVar}];`);
        }
        if (Array.isArray(node.children)) {
          node.children.forEach((c) => walk(c, safeVar));
        }
        return safeVar;
      }
      case 'spacer': {
        statements.push(`    NativeSpacer *${safeVar} = [[NativeSpacer alloc] init];`);
        statements.push(`    controlsById[@"${escapedId}"] = ${safeVar};`);
        if (parentVar) {
          statements.push(`    [${parentVar} addArrangedSubview:${safeVar}];`);
        }
        return safeVar;
      }
      case 'button': {
        const sizeEnum = mapButtonSizeObjC(node.size);
        const styleEnum = mapButtonStyleObjC(node.style);
        const defaultPt = (node.size === 'large') ? 32.0 : (node.size === 'small' ? 16.0 : 22.0);
        const ptSize = node.iconSize ? Number(node.iconSize) : defaultPt;
        const weight = (node.size === 'large') ? 'UIImageSymbolWeightBold' : 'UIImageSymbolWeightSemibold';
        statements.push(`    NativeButton *${safeVar} = [[NativeButton alloc] initWithSize:${sizeEnum} style:${styleEnum}];`);
        if ((node.size || '').toLowerCase() === 'custom' && node.customDimension) {
          statements.push(`    ${safeVar}.customDimension = ${Number(node.customDimension).toFixed(1)};`);
        }
        statements.push(`    ${safeVar}.controlIdentifier = @"${escapedId}";`);
        if (node.action) {
          statements.push(`    ${safeVar}.actionIdentifier = @"${escapeObjCString(node.action)}";`);
        }
        if (node.icon || node.fallbackIcon) {
          const iconSrc = node.icon ? `@"${escapeObjCString(node.icon)}"` : 'nil';
          const isPathOrUrl = typeof node.icon === 'string' && (node.icon.includes('/') || node.icon.startsWith('http'));
          const fallbackCandidate = node.fallbackIcon || (!isPathOrUrl ? node.icon : null) || 'play.fill';
          const fallbackSrc = escapeObjCString(fallbackCandidate);
          statements.push(`    [${safeVar} setIconSource:${iconSrc} fallbackSystemIcon:@"${fallbackSrc}" pointSize:${ptSize.toFixed(1)} weight:${weight}];`);
        }
        if (node.badge) {
          statements.push(`    [${safeVar} setBadgeText:@"${escapeObjCString(node.badge)}"];`);
        }
        if (node.accessibility?.label) {
          const hintArg = node.accessibility.hint ? `@"${escapeObjCString(node.accessibility.hint)}"` : 'nil';
          statements.push(`    [${safeVar} configureAccessibilityWithLabel:@"${escapeObjCString(node.accessibility.label)}" hint:${hintArg}];`);
        }
        statements.push(`    controlsById[@"${escapedId}"] = ${safeVar};`);
        statements.push(`    [buttons addObject:${safeVar}];`);
        if (parentVar) {
          statements.push(`    [${parentVar} addArrangedSubview:${safeVar}];`);
        }
        return safeVar;
      }
      case 'scrubber': {
        statements.push(`    NativeScrubber *${safeVar} = [[NativeScrubber alloc] init];`);
        if (node.trackHeight) {
          statements.push(`    ${safeVar}.trackHeight = ${Number(node.trackHeight).toFixed(1)};`);
        }
        if (node.thumbDiameter) {
          statements.push(`    ${safeVar}.thumbDiameter = ${Number(node.thumbDiameter).toFixed(1)};`);
        }
        statements.push(`    controlsById[@"${escapedId}"] = ${safeVar};`);
        statements.push(`    [scrubbers addObject:${safeVar}];`);
        if (parentVar) {
          statements.push(`    [${parentVar} addArrangedSubview:${safeVar}];`);
        }
        return safeVar;
      }
      case 'time_label': {
        const modeEnum = mapTimeModeObjC(node.mode);
        const tapToggle = node.tapToToggle === true ? 'YES' : 'NO';
        statements.push(`    NativeTimeLabel *${safeVar} = [[NativeTimeLabel alloc] initWithMode:${modeEnum}];`);
        statements.push(`    ${safeVar}.tapToToggle = ${tapToggle};`);
        if (node.fontSize) {
          statements.push(`    ${safeVar}.fontSize = ${Number(node.fontSize).toFixed(1)};`);
        }
        statements.push(`    controlsById[@"${escapedId}"] = ${safeVar};`);
        statements.push(`    [timeLabels addObject:${safeVar}];`);
        if (parentVar) {
          statements.push(`    [${parentVar} addArrangedSubview:${safeVar}];`);
        }
        return safeVar;
      }
      case 'title':
      case 'text': {
        const initialText = node.text ?? node.title;
        statements.push(`    NativeTextLabel *${safeVar} = [[NativeTextLabel alloc] init];`);
        statements.push(`    ${safeVar}.isDynamicTitle = ${type === 'title' ? 'YES' : 'NO'};`);
        if (initialText) {
          statements.push(`    ${safeVar}.text = @"${escapeObjCString(initialText)}";`);
        }
        if (node.fontSize) {
          statements.push(`    ${safeVar}.fontSize = ${Number(node.fontSize).toFixed(1)};`);
        }
        if (node.maxLines) {
          statements.push(`    ${safeVar}.maxLines = ${Math.round(Number(node.maxLines) || 1)};`);
        }
        statements.push(`    controlsById[@"${escapedId}"] = ${safeVar};`);
        statements.push(`    [textLabels addObject:${safeVar}];`);
        if (parentVar) {
          statements.push(`    [${parentVar} addArrangedSubview:${safeVar}];`);
        }
        return safeVar;
      }
      default:
        return null;
    }
  }

  const rootVar = walk(root, null);
  return { rootVar, statements };
}

function generateObjCThemeMethod(methodName, theme) {
  const t = theme || {};
  return `+ (void)${methodName} {
    NativeThemeSystem *theme = [NativeThemeSystem sharedTheme];
    theme.accentColor = ${rgbaToObjCColor(t.accentColor || '#E50914')};
    theme.trackColor = ${rgbaToObjCColor(t.trackColor || 'rgba(255,255,255,0.25)')};
    theme.bufferColor = ${rgbaToObjCColor(t.bufferColor || 'rgba(255,255,255,0.45)')};
    theme.controlBackgroundColor = ${rgbaToObjCColor(t.controlBackgroundColor || 'rgba(0,0,0,0.55)')};
    theme.textColor = ${rgbaToObjCColor(t.textColor || '#FFFFFF')};
    theme.cornerRadius = ${(Number(t.cornerRadius) || 8).toFixed(1)};
    theme.pressScale = ${(Number(t.pressScale) || 0.92).toFixed(2)};
    theme.focusScale = ${(Number(t.focusScale) || 1.15).toFixed(2)};
}`;
}

function generateObjCBuildMethod(methodName, themeMethodName, layout) {
  const { rootVar, statements } = generateObjCBody(layout);
  return `+ (NativeLayoutResult *)${methodName} {
    [self ${themeMethodName}];

    NSMutableDictionary<NSString *, UIView *> *controlsById = [NSMutableDictionary dictionary];
    NSMutableArray<NativeButton *> *buttons = [NSMutableArray array];
    NSMutableArray<NativeScrubber *> *scrubbers = [NSMutableArray array];
    NSMutableArray<NativeTimeLabel *> *timeLabels = [NSMutableArray array];
    NSMutableArray<NativeTextLabel *> *textLabels = [NSMutableArray array];

${statements.join('\n')}

    return [[NativeLayoutResult alloc] initWithRootView:${rootVar}
                                           controlsById:controlsById
                                                buttons:buttons
                                              scrubbers:scrubbers
                                             timeLabels:timeLabels
                                             textLabels:textLabels];
}`;
}

function generateObjCImpl(defaultLayout, customLayout) {
  const resolvedCustom = resolveCustomLayout(defaultLayout, customLayout) || defaultLayout;
  const hasCustomOverride = Boolean(customLayout);

  return `//
//  GeneratedPlayerLayout.mm
//  Player
//
//  AUTO-GENERATED AT BUILD TIME BY scripts/build-layout.js
//  DO NOT EDIT DIRECTLY.
//

#import "GeneratedPlayerLayout.h"
#import "../Base/NativeThemeSystem.h"
#import "../Controls/NativeContainers.h"
#import "../Controls/NativeButton.h"
#import "../Controls/NativeScrubber.h"
#import "../Controls/NativeTimeLabel.h"
#import "../Controls/NativeTextLabel.h"

@implementation GeneratedPlayerLayout

+ (BOOL)hasCustomLayoutOverride {
    return ${hasCustomOverride ? 'YES' : 'NO'};
}

+ (NativeLayoutResult *)buildLayout {
    return [self buildCustomLayout];
}

${generateObjCBuildMethod('buildDefaultLayout', 'applyDefaultThemeTokens', defaultLayout)}

${generateObjCBuildMethod('buildCustomLayout', 'applyCustomThemeTokens', resolvedCustom)}

${generateObjCThemeMethod('applyDefaultThemeTokens', defaultLayout.theme)}

${generateObjCThemeMethod('applyCustomThemeTokens', resolvedCustom.theme)}

@end
`;
}

function parseJsonFile(filePath) {
  const rawJson = fs.readFileSync(filePath, 'utf8');
  return JSON.parse(rawJson);
}

function run() {
  console.log('⚡ [VideoPlayer AOT] Starting Ahead-Of-Time Layout Compilation...');

  if (!fs.existsSync(LAYOUT_FILE_DEFAULT)) {
    console.error(`❌ [VideoPlayer AOT] Default layout file not found at: ${LAYOUT_FILE_DEFAULT}`);
    process.exit(1);
  }

  let defaultLayout;
  try {
    defaultLayout = parseJsonFile(LAYOUT_FILE_DEFAULT);
  } catch (err) {
    console.error('❌ [VideoPlayer AOT] Failed to parse default layout JSON:', err);
    process.exit(1);
  }
  console.log(`📁 [VideoPlayer AOT] Loaded Default Template from: ${LAYOUT_FILE_DEFAULT}`);

  let customLayout = null;
  if (fs.existsSync(LAYOUT_FILE_CUSTOM)) {
    try {
      customLayout = parseJsonFile(LAYOUT_FILE_CUSTOM);
      console.log(`📁 [VideoPlayer AOT] Loaded Custom Template from: ${LAYOUT_FILE_CUSTOM}`);
    } catch (err) {
      console.error('❌ [VideoPlayer AOT] Failed to parse custom player-layout.json:', err);
      process.exit(1);
    }
  } else {
    console.log('ℹ️  [VideoPlayer AOT] No custom player-layout.json found; Custom Template falls back to Default Template.');
  }

  // 1. Android Kotlin Generation
  ensureDir(ANDROID_OUTPUT_DIR);
  const kotlinCode = generateKotlinCode(defaultLayout, customLayout);
  fs.writeFileSync(ANDROID_OUTPUT_FILE, kotlinCode, 'utf8');
  console.log(`✅ [VideoPlayer AOT] Generated Kotlin layout: ${ANDROID_OUTPUT_FILE}`);

  // 2. iOS Objective-C++ Generation
  ensureDir(IOS_OUTPUT_DIR);
  const objcHeader = generateObjCHeader();
  fs.writeFileSync(IOS_HEADER_FILE, objcHeader, 'utf8');
  console.log(`✅ [VideoPlayer AOT] Generated Objective-C++ header: ${IOS_HEADER_FILE}`);

  const objcImpl = generateObjCImpl(defaultLayout, customLayout);
  fs.writeFileSync(IOS_IMPL_FILE, objcImpl, 'utf8');
  console.log(`✅ [VideoPlayer AOT] Generated Objective-C++ implementation: ${IOS_IMPL_FILE}`);

  console.log('🎉 [VideoPlayer AOT] Layout Compilation Succeeded with 0% JS runtime code!');
}

if (require.main === module) {
  run();
}

module.exports = { run, generateKotlinCode, generateObjCImpl, generateObjCHeader, resolveCustomLayout };
