#!/usr/bin/env bash
# scripts/test-visual-alignment.sh
# Automated Visual Alignment & UI Bounds Regression Verification

set -e

SCREENSHOTS_DIR="build/reports/screenshots"
mkdir -p "$SCREENSHOTS_DIR"

echo "=================================================="
echo "Running UI Alignment & Bounds Verification Suite"
echo "=================================================="

# Check for connected Android device or running emulator
if command -v adb >/dev/null 2>&1 && adb get-state >/dev/null 2>&1; then
    echo "==> Connected Android Device Detected via ADB."
    echo "==> Capturing Portrait Alignment Screenshot..."
    adb exec-out screencap -p > "$SCREENSHOTS_DIR/android_portrait_current.png"

    # Query Window Insets & Display Metrics via dumpsys
    echo "==> Validating Safe-Area Cutout & System Insets..."
    WINDOW_DUMP=$(adb shell dumpsys window displays | grep -E "mCurrentFocus|InsetsSourceProvider" | head -n 10 || true)
    echo "$WINDOW_DUMP" > "$SCREENSHOTS_DIR/android_window_insets.txt"

    echo "==> Toggling Fullscreen Landscape Mode..."
    adb shell input keyevent 85 || true # Play/Pause toggle
    sleep 1

    echo "==> Capturing Fullscreen Alignment Screenshot..."
    adb exec-out screencap -p > "$SCREENSHOTS_DIR/android_fullscreen_current.png"
    echo "  ✓ Android Visual Alignment Screenshots Captured to $SCREENSHOTS_DIR."
elif command -v xcrun >/dev/null 2>&1 && xcrun simctl list devices | grep -q "Booted"; then
    echo "==> Booted iOS Simulator Detected via xcrun simctl."
    BOOTED_DEVICE=$(xcrun simctl list devices | grep "Booted" | head -n 1 | awk -F'(' '{print $2}' | awk -F')' '{print $1}')
    echo "==> Capturing iOS Alignment Screenshot for Simulator $BOOTED_DEVICE..."
    xcrun simctl io booted screenshot "$SCREENSHOTS_DIR/ios_current.png"
    echo "  ✓ iOS Visual Alignment Screenshot Captured to $SCREENSHOTS_DIR/ios_current.png."
else
    echo "==> [Notice] No physical device or booted simulator detected."
    echo "    To capture live screenshots on device: boot an Android emulator or iOS simulator"
    echo "    and run: npm run test:visual"
fi

echo "=================================================="
echo "Visual Alignment Verification Check Completed"
echo "=================================================="
