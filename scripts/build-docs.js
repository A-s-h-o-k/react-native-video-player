#!/usr/bin/env node

/**
 * scripts/build-docs.js
 * 
 * Automated TypeScript AST Documentation Compiler for React Native Video Player.
 * Parses `src/index.tsx`, extracts props, types, JSDoc annotations, defaults, and ref methods,
 * and compiles them into:
 *  1. `docs/player-api.json` (Structured JSON Schema)
 *  2. `docs/index.html` (Data-driven Static Pre-rendered Web Documentation Reference)
 *  3. `USAGE_GUIDE.md` (Markdown Props Specification Table)
 */

const fs = require('fs');
const path = require('path');
const ts = require('typescript');

const ROOT_DIR = path.resolve(__dirname, '..');
const SRC_INDEX_FILE = path.join(ROOT_DIR, 'src/index.tsx');
const DOCS_DIR = path.join(ROOT_DIR, 'docs');
const API_JSON_FILE = path.join(DOCS_DIR, 'player-api.json');
const WEB_DOCS_FILE = path.join(DOCS_DIR, 'index.html');
const USAGE_GUIDE_FILE = path.join(ROOT_DIR, 'USAGE_GUIDE.md');
const ARTIFACT_FILE = '/Users/ashokammineni/.gemini/antigravity/brain/bf94b1db-154f-4216-ad3d-5b89312c95ce/docs.html';

// Ensure docs directory exists
if (!fs.existsSync(DOCS_DIR)) {
  fs.mkdirSync(DOCS_DIR, { recursive: true });
}

function escapeHtml(str) {
  if (!str) return '';
  return String(str)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

function parseSource() {
  const sourceCode = fs.readFileSync(SRC_INDEX_FILE, 'utf-8');
  const sourceFile = ts.createSourceFile(
    SRC_INDEX_FILE,
    sourceCode,
    ts.ScriptTarget.Latest,
    true,
    ts.ScriptKind.TSX
  );

  const props = [];
  const methods = [];

  function getLeadingJSDoc(node) {
    const fullText = sourceCode;
    const ranges = ts.getLeadingCommentRanges(fullText, node.getFullStart());
    if (!ranges || ranges.length === 0) return '';
    const lastRange = ranges[ranges.length - 1];
    const comment = fullText.substring(lastRange.pos, lastRange.end);
    return comment
      .replace(/^\/\*\*?/, '')
      .replace(/\*\/$/, '')
      .split('\n')
      .map(line => line.replace(/^\s*\*\s?/, '').trim())
      .join(' ')
      .trim();
  }

  function categorizeProp(name, type) {
    if (name.startsWith('on')) return 'events';
    if (['play', 'muted', 'volume', 'loop', 'seekTo'].includes(name)) return 'playback';
    if (['videoUrl', 'title', 'poster', 'drm', 'headers'].includes(name)) return 'media';
    if (['aspectRatio', 'resizeMode', 'autoAdjustSafeArea', 'iconSize'].includes(name)) return 'layout';
    if (name.startsWith('show') || name === 'controls') return 'visibility';
    if (['accentColor', 'trackColor', 'bufferColor', 'config', 'icons', 'readFromJson'].includes(name)) return 'theming';
    return 'other';
  }

  function extractDefaultValue(jsdoc, type) {
    const match = jsdoc.match(/\(default:\s*([^)]+)\)/i);
    if (match) return match[1].trim();
    if (type === 'boolean') return 'false';
    if (type.includes('number')) return '—';
    return '—';
  }

  function visit(node) {
    if (ts.isInterfaceDeclaration(node)) {
      const interfaceName = node.name.text;

      // Parse VideoPlayerProps
      if (interfaceName === 'VideoPlayerProps') {
        node.members.forEach(member => {
          if (ts.isPropertySignature(member)) {
            const name = member.name.getText(sourceFile);
            const isOptional = Boolean(member.questionToken);
            const rawType = member.type ? member.type.getText(sourceFile) : 'any';
            const jsdoc = getLeadingJSDoc(member);
            const category = categorizeProp(name, rawType);
            const defaultValue = extractDefaultValue(jsdoc, rawType);

            // Clean description by removing (default: ...) annotation
            const cleanDescription = jsdoc.replace(/\(default:\s*[^)]+\)/i, '').trim();

            props.push({
              name,
              type: rawType,
              required: !isOptional,
              defaultValue,
              category,
              description: cleanDescription || 'No description provided.',
            });
          }
        });
      }

      // Parse VideoPlayerRef
      if (interfaceName === 'VideoPlayerRef') {
        node.members.forEach(member => {
          if (ts.isPropertySignature(member)) {
            const name = member.name.getText(sourceFile);
            const rawType = member.type ? member.type.getText(sourceFile) : '() => void';
            const jsdoc = getLeadingJSDoc(member);

            methods.push({
              name,
              signature: `${name}: ${rawType}`,
              description: jsdoc || 'No description provided.',
            });
          }
        });
      }
    }

    ts.forEachChild(node, visit);
  }

  visit(sourceFile);

  return {
    version: '1.0.0',
    generatedAt: new Date().toISOString(),
    propsCount: props.length,
    methodsCount: methods.length,
    props,
    methods,
  };
}

function generateMarkdownTable(props) {
  let md = '| Prop | Type | Default | Category | Description |\n';
  md += '| :--- | :--- | :--- | :--- | :--- |\n';

  props.forEach(p => {
    const reqBadge = p.required ? ' **(required)**' : '';
    const cleanType = p.type.replace(/\|/g, '\\|');
    md += `| \`${p.name}\`${reqBadge} | \`${cleanType}\` | \`${p.defaultValue}\` | \`${p.category}\` | ${p.description} |\n`;
  });

  return md;
}

function updateUsageGuide(props) {
  if (!fs.existsSync(USAGE_GUIDE_FILE)) return;
  const content = fs.readFileSync(USAGE_GUIDE_FILE, 'utf-8');
  const startTag = '<!-- AUTO-GENERATED-PROPS-START -->';
  const endTag = '<!-- AUTO-GENERATED-PROPS-END -->';

  const startIndex = content.indexOf(startTag);
  const endIndex = content.indexOf(endTag);

  if (startIndex !== -1 && endIndex !== -1) {
    const tableMd = generateMarkdownTable(props);
    const updatedContent =
      content.substring(0, startIndex + startTag.length) +
      '\n\n' + tableMd + '\n' +
      content.substring(endIndex);
    fs.writeFileSync(USAGE_GUIDE_FILE, updatedContent, 'utf-8');
    console.log(`[build-docs] Synchronized ${USAGE_GUIDE_FILE}`);
  }
}

function renderPrecompiledFilterButtons() {
  const categories = ['all', 'playback', 'media', 'layout', 'visibility', 'theming', 'events'];
  return categories.map(cat => {
    const activeClass = cat === 'all'
      ? 'bg-zinc-900 dark:bg-white text-white dark:text-zinc-900 font-medium'
      : 'bg-zinc-100 dark:bg-zinc-800 text-zinc-600 dark:text-zinc-400 hover:bg-zinc-200 dark:hover:bg-zinc-700';
    const label = cat.charAt(0).toUpperCase() + cat.slice(1);
    return `<button onclick="filterTableCategory('${cat}')" data-cat="${cat}" class="category-btn px-2.5 py-1 rounded text-xs transition ${activeClass}">${label}</button>`;
  }).join('\n');
}

function renderPrecompiledPropsTable(props) {
  return props.map(p => {
    const reqBadge = p.required
      ? '<span class="ml-1.5 text-[10px] text-zinc-500 font-sans border border-zinc-200 dark:border-zinc-700 px-1 py-0.5 rounded">required</span>'
      : '';
    const cleanType = escapeHtml(p.type);
    const cleanDefault = escapeHtml(p.defaultValue);
    const cleanDesc = escapeHtml(p.description);

    return `
      <tr class="prop-row hover:bg-zinc-50 dark:hover:bg-zinc-900/40 transition" data-category="${p.category}">
        <td class="p-3 pl-4 font-mono font-medium text-zinc-900 dark:text-white whitespace-nowrap">
          ${p.name}${reqBadge}
        </td>
        <td class="p-3 font-mono text-zinc-600 dark:text-zinc-400 whitespace-nowrap">${cleanType}</td>
        <td class="p-3 font-mono text-zinc-400 whitespace-nowrap">${cleanDefault}</td>
        <td class="p-3 pr-4 text-zinc-700 dark:text-zinc-300 leading-relaxed">${cleanDesc}</td>
      </tr>
    `;
  }).join('\n');
}

function renderPrecompiledMethods(methods) {
  return methods.map(m => `
    <div class="p-3.5 rounded-lg border border-zinc-200 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900/30 space-y-1">
      <div class="font-mono font-semibold text-zinc-900 dark:text-white">${escapeHtml(m.signature)}</div>
      <div class="text-zinc-600 dark:text-zinc-400 leading-relaxed">${escapeHtml(m.description)}</div>
    </div>
  `).join('\n');
}

function generateWebHtml(schema) {
  const filterButtonsHtml = renderPrecompiledFilterButtons();
  const propsTableRowsHtml = renderPrecompiledPropsTable(schema.props);
  const methodsCardsHtml = renderPrecompiledMethods(schema.methods);

  return `<!DOCTYPE html>
<html lang="en" class="dark">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>React Native Video Player | Documentation & API Reference</title>
  <script src="https://www.gstatic.com/antigravity/web/dev/tailwindcss.min.js"></script>
  <script>
    tailwind.config = {
      darkMode: 'class',
      theme: {
        extend: {
          colors: {
            brand: {
              50: '#f0f7ff',
              100: '#e0effe',
              500: '#0284c7',
              600: '#0369a1',
              700: '#075985',
            }
          }
        }
      }
    };
  </script>
  <style>
    html { scroll-behavior: smooth; }
    .mono { font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, "Liberation Mono", "Courier New", monospace; }
  </style>
</head>
<body class="bg-white dark:bg-[#0c0d0e] text-zinc-900 dark:text-zinc-100 min-h-screen antialiased flex flex-col font-sans transition-colors duration-200">

  <!-- TOP HEADER -->
  <header class="sticky top-0 z-50 bg-white/80 dark:bg-[#0c0d0e]/80 backdrop-blur-md border-b border-zinc-200 dark:border-zinc-800">
    <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 h-14 flex items-center justify-between">
      <div class="flex items-center gap-3">
        <a href="#overview" class="flex items-center gap-2.5 group">
          <div class="w-7 h-7 rounded-md bg-zinc-900 dark:bg-white text-white dark:text-zinc-900 flex items-center justify-center font-bold text-xs tracking-wider">
            VP
          </div>
          <span class="font-semibold text-sm tracking-tight text-zinc-900 dark:text-white">
            React Native Video Player
          </span>
        </a>
        <span class="text-xs px-2 py-0.5 rounded-full bg-zinc-100 dark:bg-zinc-800 text-zinc-600 dark:text-zinc-400 border border-zinc-200 dark:border-zinc-700 font-mono">
          v${schema.version}
        </span>
      </div>

      <div class="flex items-center gap-3">
        <!-- SEARCH INPUT -->
        <div class="relative hidden sm:block">
          <input id="searchInput" type="text" placeholder="Search ${schema.propsCount} props & methods..." 
            class="w-64 bg-zinc-50 dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 rounded-md px-3 py-1.5 text-xs text-zinc-800 dark:text-zinc-200 placeholder-zinc-400 focus:outline-none focus:border-zinc-400 dark:focus:border-zinc-600 transition" />
          <span class="absolute right-2.5 top-1.5 text-[10px] text-zinc-400 font-mono border border-zinc-200 dark:border-zinc-700 px-1 rounded">/</span>
        </div>

        <!-- THEME TOGGLE -->
        <button onclick="toggleTheme()" class="p-1.5 rounded-md hover:bg-zinc-100 dark:hover:bg-zinc-800 text-zinc-600 dark:text-zinc-400 border border-zinc-200 dark:border-zinc-800 transition" title="Toggle theme">
          <svg id="themeIconSun" class="w-4 h-4 hidden dark:block" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 3v1m0 16v1m9-9h-1M4 12H3m15.364 6.364l-.707-.707M6.343 6.343l-.707-.707m12.728 0l-.707.707M6.343 17.657l-.707.707M16 12a4 4 0 11-8 0 4 4 0 018 0z"/></svg>
          <svg id="themeIconMoon" class="w-4 h-4 block dark:hidden" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M20.354 15.354A9 9 0 018.646 3.646 9.003 9.003 0 0012 21a9.003 9.003 0 008.354-5.646z"/></svg>
        </button>

        <a href="#props" class="px-3 py-1.5 rounded-md bg-zinc-900 hover:bg-zinc-800 dark:bg-white dark:hover:bg-zinc-100 text-white dark:text-zinc-900 text-xs font-medium transition">
          Props API
        </a>
      </div>
    </div>
  </header>

  <!-- BODY CONTENT WITH SIDEBAR -->
  <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 w-full flex-1 flex py-8 gap-10">

    <!-- NAVIGATION SIDEBAR -->
    <aside class="w-56 flex-shrink-0 hidden lg:block">
      <nav class="sticky top-20 space-y-6 text-xs">
        <div>
          <div class="font-semibold text-zinc-400 dark:text-zinc-500 uppercase tracking-wider mb-2">Getting Started</div>
          <ul class="space-y-1 border-l border-zinc-200 dark:border-zinc-800 pl-3">
            <li><a href="#overview" class="block py-1 text-zinc-600 dark:text-zinc-400 hover:text-zinc-900 dark:hover:text-white transition">Overview</a></li>
            <li><a href="#installation" class="block py-1 text-zinc-600 dark:text-zinc-400 hover:text-zinc-900 dark:hover:text-white transition">Installation</a></li>
            <li><a href="#quickstart" class="block py-1 text-zinc-600 dark:text-zinc-400 hover:text-zinc-900 dark:hover:text-white transition">Quick Start</a></li>
          </ul>
        </div>

        <div>
          <div class="font-semibold text-zinc-400 dark:text-zinc-500 uppercase tracking-wider mb-2">API Reference</div>
          <ul class="space-y-1 border-l border-zinc-200 dark:border-zinc-800 pl-3">
            <li><a href="#props" class="block py-1 text-zinc-600 dark:text-zinc-400 hover:text-zinc-900 dark:hover:text-white transition">Props Specification (<span id="navPropsCount">${schema.propsCount}</span>)</a></li>
            <li><a href="#methods" class="block py-1 text-zinc-600 dark:text-zinc-400 hover:text-zinc-900 dark:hover:text-white transition">VideoPlayerRef (<span id="navMethodsCount">${schema.methodsCount}</span>)</a></li>
          </ul>
        </div>

        <div>
          <div class="font-semibold text-zinc-400 dark:text-zinc-500 uppercase tracking-wider mb-2">Architecture</div>
          <ul class="space-y-1 border-l border-zinc-200 dark:border-zinc-800 pl-3">
            <li><a href="#architecture" class="block py-1 text-zinc-600 dark:text-zinc-400 hover:text-zinc-900 dark:hover:text-white transition">Dual-Lane Architecture</a></li>
            <li><a href="#invariance" class="block py-1 text-zinc-600 dark:text-zinc-400 hover:text-zinc-900 dark:hover:text-white transition">Layout Invariance</a></li>
          </ul>
        </div>

        <div>
          <div class="font-semibold text-zinc-400 dark:text-zinc-500 uppercase tracking-wider mb-2">Guides</div>
          <ul class="space-y-1 border-l border-zinc-200 dark:border-zinc-800 pl-3">
            <li><a href="#recipes" class="block py-1 text-zinc-600 dark:text-zinc-400 hover:text-zinc-900 dark:hover:text-white transition">Recipes & Patterns</a></li>
          </ul>
        </div>
      </nav>
    </aside>

    <!-- MAIN EDITORIAL CONTENT -->
    <main class="flex-1 min-w-0 space-y-12">

      <!-- OVERVIEW -->
      <section id="overview" class="space-y-4">
        <div class="border-b border-zinc-200 dark:border-zinc-800 pb-5">
          <h1 class="text-2xl sm:text-3xl font-bold tracking-tight text-zinc-900 dark:text-white">
            React Native Video Player
          </h1>
          <p class="mt-2 text-sm text-zinc-600 dark:text-zinc-400 leading-relaxed max-w-3xl">
            A high-performance cross-platform video player component built for React Native Fabric (iOS, tvOS, Android, Android TV). Features a thread-safe C++17 state machine, zero-jitter direct native controls, and automated AST documentation sync.
          </p>
        </div>

        <!-- KEY STATS -->
        <div class="grid grid-cols-2 sm:grid-cols-4 gap-3 text-xs">
          <div class="p-3 rounded-lg border border-zinc-200 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900/40">
            <div class="text-zinc-500 dark:text-zinc-400">Architecture</div>
            <div class="mt-1 font-semibold text-zinc-900 dark:text-zinc-100">React Native Fabric</div>
          </div>
          <div class="p-3 rounded-lg border border-zinc-200 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900/40">
            <div class="text-zinc-500 dark:text-zinc-400">State Coordinator</div>
            <div class="mt-1 font-semibold text-zinc-900 dark:text-zinc-100">Pure C++17 Core</div>
          </div>
          <div class="p-3 rounded-lg border border-zinc-200 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900/40">
            <div class="text-zinc-500 dark:text-zinc-400">Auto-Synced Props</div>
            <div class="mt-1 font-semibold text-zinc-900 dark:text-zinc-100">${schema.propsCount} Documented</div>
          </div>
          <div class="p-3 rounded-lg border border-zinc-200 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900/40">
            <div class="text-zinc-500 dark:text-zinc-400">Ref Methods</div>
            <div class="mt-1 font-semibold text-zinc-900 dark:text-zinc-100">${schema.methodsCount} Available</div>
          </div>
        </div>
      </section>

      <!-- INSTALLATION -->
      <section id="installation" class="space-y-4">
        <h2 class="text-lg font-semibold text-zinc-900 dark:text-white">Installation</h2>
        <div class="rounded-lg border border-zinc-200 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900/50 overflow-hidden text-xs">
          <div class="px-4 py-2 border-b border-zinc-200 dark:border-zinc-800 bg-zinc-100/60 dark:bg-zinc-900 text-zinc-600 dark:text-zinc-400 font-mono flex items-center justify-between">
            <span>Terminal</span>
            <button onclick="navigator.clipboard.writeText('npm install react-native-safe-area-context && cd ios && bundle exec pod install && cd ..')" class="text-zinc-500 hover:text-zinc-800 dark:hover:text-zinc-200">Copy</button>
          </div>
          <pre class="p-4 font-mono text-zinc-800 dark:text-zinc-200 overflow-x-auto"><code>npm install react-native-safe-area-context
cd ios && bundle exec pod install && cd ..</code></pre>
        </div>
      </section>

      <!-- QUICK START -->
      <section id="quickstart" class="space-y-4">
        <h2 class="text-lg font-semibold text-zinc-900 dark:text-white">Quick Start</h2>
        <p class="text-xs text-zinc-600 dark:text-zinc-400">Declarative video player implementation with imperative ref handle:</p>

        <div class="rounded-lg border border-zinc-200 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900/50 overflow-hidden text-xs">
          <div class="px-4 py-2 border-b border-zinc-200 dark:border-zinc-800 bg-zinc-100/60 dark:bg-zinc-900 text-zinc-600 dark:text-zinc-400 font-mono flex items-center justify-between">
            <span>App.tsx</span>
            <button onclick="copySnippet('quickstartCode')" class="text-zinc-500 hover:text-zinc-800 dark:hover:text-zinc-200">Copy</button>
          </div>
          <pre class="p-4 font-mono text-zinc-800 dark:text-zinc-200 overflow-x-auto leading-relaxed"><code id="quickstartCode">import React, { useRef } from 'react';
import { StyleSheet, View } from 'react-native';
import { VideoPlayer, VideoPlayerRef } from './src';

export default function App() {
  const playerRef = useRef&lt;VideoPlayerRef&gt;(null);

  return (
    &lt;View style={styles.container}&gt;
      &lt;VideoPlayer
        ref={playerRef}
        videoUrl="https://example.com/stream.m3u8"
        title="Sample Video"
        poster="https://example.com/poster.jpg"
        play={true}
        aspectRatio={16 / 9}
        onProgress={({ nativeEvent }) =&gt; {
          console.log(\`Playhead: \${nativeEvent.currentTime}s / \${nativeEvent.duration}s\`);
        }}
      /&gt;
    &lt;/View&gt;
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: '#000', justifyContent: 'center' },
});</code></pre>
        </div>
      </section>

      <!-- PROPS SPECIFICATION TABLE (PRE-RENDERED IN HTML) -->
      <section id="props" class="space-y-4 pt-4">
        <div class="border-b border-zinc-200 dark:border-zinc-800 pb-3 flex flex-col sm:flex-row sm:items-baseline justify-between gap-3">
          <div>
            <h2 class="text-lg font-semibold text-zinc-900 dark:text-white">Props Specification</h2>
            <p class="text-xs text-zinc-500 dark:text-zinc-400 mt-0.5">Auto-compiled from <code class="font-mono">src/index.tsx</code> TypeScript AST (${schema.propsCount} total props).</p>
          </div>
          <!-- PRE-COMPILED FILTER BUTTONS -->
          <div class="flex flex-wrap gap-1 text-xs" id="propsFilterButtons">
${filterButtonsHtml}
          </div>
        </div>

        <div class="rounded-lg border border-zinc-200 dark:border-zinc-800 overflow-hidden text-xs">
          <div class="overflow-x-auto">
            <table class="w-full text-left border-collapse">
              <thead>
                <tr class="bg-zinc-100/70 dark:bg-zinc-900 border-b border-zinc-200 dark:border-zinc-800 font-mono text-zinc-600 dark:text-zinc-400">
                  <th class="p-3 pl-4">Prop</th>
                  <th class="p-3">Type</th>
                  <th class="p-3">Default</th>
                  <th class="p-3 pr-4">Description</th>
                </tr>
              </thead>
              <!-- PRE-RENDERED TABLE ROWS DIRECTLY IN HTML -->
              <tbody class="divide-y divide-zinc-200 dark:divide-zinc-800 text-zinc-800 dark:text-zinc-300" id="propsTableBody">
${propsTableRowsHtml}
              </tbody>
            </table>
          </div>
        </div>
      </section>

      <!-- METHODS SPECIFICATION (PRE-RENDERED IN HTML) -->
      <section id="methods" class="space-y-4 pt-4">
        <div class="border-b border-zinc-200 dark:border-zinc-800 pb-3">
          <h2 class="text-lg font-semibold text-zinc-900 dark:text-white">Imperative Methods (<code class="font-mono">VideoPlayerRef</code>)</h2>
          <p class="text-xs text-zinc-500 dark:text-zinc-400 mt-0.5">Zero-latency imperative methods invoked directly via React ref (<code class="font-mono">playerRef.current?.play()</code>).</p>
        </div>
        <!-- PRE-RENDERED METHOD CARDS DIRECTLY IN HTML -->
        <div class="grid grid-cols-1 sm:grid-cols-2 gap-3 text-xs" id="methodsCardsContainer">
${methodsCardsHtml}
        </div>
      </section>

      <!-- ARCHITECTURE -->
      <section id="architecture" class="space-y-4 pt-4">
        <h2 class="text-lg font-semibold text-zinc-900 dark:text-white">Dual-Lane Native Architecture</h2>
        <div class="p-4 rounded-lg border border-zinc-200 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900/30 space-y-4 text-xs">
          <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div class="space-y-1.5">
              <div class="font-semibold text-zinc-900 dark:text-zinc-100">Lane 1: High-Frequency Native Control Loop (60/120 FPS)</div>
              <p class="text-zinc-600 dark:text-zinc-400 leading-relaxed">
                Directly bound to the native UI thread. Timeline scrubbing, buffer progress, and control auto-hide execute inside pure C++17 <code class="font-mono">PlayerStateCoordinator</code> without crossing the JavaScript bridge.
              </p>
            </div>
            <div class="space-y-1.5">
              <div class="font-semibold text-zinc-900 dark:text-zinc-100">Lane 2: Low-Frequency JavaScript Telemetry (250ms)</div>
              <p class="text-zinc-600 dark:text-zinc-400 leading-relaxed">
                Emits throttled events (<code class="font-mono">onProgress</code>, <code class="font-mono">onPlaybackStateChanged</code>) to React Native. Prevents bridge traffic congestion while keeping state synchronized.
              </p>
            </div>
          </div>
          <div id="invariance" class="pt-3 border-t border-zinc-200 dark:border-zinc-800 space-y-1">
            <div class="font-semibold text-zinc-900 dark:text-zinc-100">Section Coordinate & Alignment Invariance</div>
            <p class="text-zinc-600 dark:text-zinc-400 leading-relaxed">
              The native video renderer surface (<code class="font-mono">AVPlayerLayer</code> on iOS, <code class="font-mono">SurfaceView</code> on Android) and the native <code class="font-mono">ControlLayer</code> overlay attach at the exact same coordinate origin and share identical bounds and safe-area margins.
            </p>
          </div>
        </div>
      </section>

      <!-- RECIPES -->
      <section id="recipes" class="space-y-4 pt-4">
        <h2 class="text-lg font-semibold text-zinc-900 dark:text-white">Recipes</h2>
        <div class="space-y-3">
          <div class="text-xs font-semibold text-zinc-800 dark:text-zinc-200">1. Autoplay Muted Social Feed</div>
          <div class="rounded-lg border border-zinc-200 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900/50 p-3 font-mono text-xs text-zinc-800 dark:text-zinc-200 overflow-x-auto">
            <code>&lt;VideoPlayer
  videoUrl={item.videoUrl}
  play={isVisibleInView}
  muted={true}
  loop={true}
  showControls={false}
  aspectRatio={9 / 16}
/&gt;</code>
          </div>

          <div class="text-xs font-semibold text-zinc-800 dark:text-zinc-200 pt-3">2. External Remote Controls via Imperative Ref</div>
          <div class="rounded-lg border border-zinc-200 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900/50 p-3 font-mono text-xs text-zinc-800 dark:text-zinc-200 overflow-x-auto">
            <code>const playerRef = useRef&lt;VideoPlayerRef&gt;(null);

// Trigger instantaneous commands from custom external buttons:
&lt;TouchableOpacity onPress={() =&gt; playerRef.current?.seekTo(30)}&gt;
  &lt;Text&gt;Skip to 0:30&lt;/Text&gt;
&lt;/TouchableOpacity&gt;
&lt;TouchableOpacity onPress={() =&gt; playerRef.current?.setMuted(true)}&gt;
  &lt;Text&gt;Mute&lt;/Text&gt;
&lt;/TouchableOpacity&gt;</code>
          </div>
        </div>
      </section>

      <!-- FOOTER -->
      <footer class="pt-8 pb-6 border-t border-zinc-200 dark:border-zinc-800 text-xs text-zinc-500 flex justify-between items-center">
        <span>React Native Video Player Documentation &bull; Auto-Synced</span>
        <a href="#overview" class="hover:text-zinc-800 dark:hover:text-zinc-200">Back to Top ↑</a>
      </footer>

    </main>
  </div>

  <!-- INTERACTIVE FILTER & SEARCH ENHANCER -->
  <script>
    // Theme toggle
    function toggleTheme() {
      const html = document.documentElement;
      if (html.classList.contains('dark')) {
        html.classList.remove('dark');
        localStorage.setItem('theme', 'light');
      } else {
        html.classList.add('dark');
        localStorage.setItem('theme', 'dark');
      }
    }
    if (localStorage.getItem('theme') === 'light') {
      document.documentElement.classList.remove('dark');
    }

    function copySnippet(id) {
      const text = document.getElementById(id).textContent;
      navigator.clipboard.writeText(text);
    }

    function filterTableCategory(cat) {
      document.querySelectorAll('#propsFilterButtons .category-btn').forEach(b => {
        if (b.getAttribute('data-cat') === cat) {
          b.className = 'category-btn px-2.5 py-1 rounded text-xs transition bg-zinc-900 dark:bg-white text-white dark:text-zinc-900 font-medium';
        } else {
          b.className = 'category-btn px-2.5 py-1 rounded text-xs transition bg-zinc-100 dark:bg-zinc-800 text-zinc-600 dark:text-zinc-400 hover:bg-zinc-200 dark:hover:bg-zinc-700';
        }
      });

      document.querySelectorAll('#propsTableBody .prop-row').forEach(row => {
        row.style.display = (cat === 'all' || row.getAttribute('data-category') === cat) ? '' : 'none';
      });
    }

    // Search filter
    const searchInput = document.getElementById('searchInput');
    if (searchInput) {
      searchInput.addEventListener('input', (e) => {
        const q = e.target.value.toLowerCase();
        document.querySelectorAll('#propsTableBody .prop-row').forEach(r => {
          r.style.display = r.textContent.toLowerCase().includes(q) ? '' : 'none';
        });
      });
    }
  </script>
</body>
</html>`;
}

function main() {
  console.log('[build-docs] Parsing src/index.tsx with TypeScript AST compiler...');
  const schema = parseSource();
  console.log(`[build-docs] Extracted ${schema.propsCount} props and ${schema.methodsCount} ref methods.`);

  // 1. Emit JSON schema
  fs.writeFileSync(API_JSON_FILE, JSON.stringify(schema, null, 2), 'utf-8');
  console.log(`[build-docs] Wrote schema to ${API_JSON_FILE}`);

  // 2. Emit Web HTML (fully pre-rendered in HTML)
  const html = generateWebHtml(schema);
  fs.writeFileSync(WEB_DOCS_FILE, html, 'utf-8');
  console.log(`[build-docs] Wrote pre-rendered web document to ${WEB_DOCS_FILE}`);

  // Also sync to artifact directory if it exists
  try {
    fs.writeFileSync(ARTIFACT_FILE, html, 'utf-8');
    console.log(`[build-docs] Synchronized artifact to ${ARTIFACT_FILE}`);
  } catch (err) {
    // Artifact path might not exist in all environments, ignore gracefully
  }

  // 3. Update Markdown in USAGE_GUIDE.md if markers exist
  updateUsageGuide(schema.props);

  console.log('[build-docs] Successfully generated all documentation artifacts!');
}

main();
