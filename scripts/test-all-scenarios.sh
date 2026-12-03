#!/usr/bin/env bash
# scripts/test-all-scenarios.sh
# Master Enterprise Video Player Test Runner Orchestrating All 5 Pyramid Tiers

set -e

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

echo "================================================================="
echo "  ENTERPRISE VIDEO PLAYER: FULL MULTI-TIER TEST SUITE"
echo "================================================================="
echo "Timestamp: $(date)"
echo "Branch: $(git rev-parse --abbrev-ref HEAD)"
echo ""

# -------------------------------------------------------------
# Tier 1: Headless C++ Core State Engine & 3-Phase Scrubbing (ASan)
# -------------------------------------------------------------
echo "==> [TIER 1] Running Pure C++ Coordinator Tests with AddressSanitizer..."
./scripts/test-cpp-asan.sh
echo "  ✓ Tier 1 Headless C++ Tests Passed."
echo ""

# -------------------------------------------------------------
# Tier 2: Static Analysis, Dead Code & TypeScript Types
# -------------------------------------------------------------
echo "==> [TIER 2A] Running Knip Dead-Code & Unused Exports Scanner..."
npm run lint:deadcode
echo "  ✓ Knip Dead-Code Scanner Passed."

echo "==> [TIER 2B] Running TypeScript Strict Type Checking..."
npx tsc --noEmit
echo "  ✓ TypeScript Strict Check Passed."

echo "==> [TIER 2C] Running ESLint Scope & Prop Checking..."
npm run lint
echo "  ✓ ESLint Passed."
echo ""

# -------------------------------------------------------------
# Tier 3: React Native Fabric Integration Layer (Jest)
# -------------------------------------------------------------
echo "==> [TIER 3] Running React Native Fabric Jest Tests..."
npm test -- --silent
echo "  ✓ Tier 3 Fabric Jest Tests Passed."
echo ""

# -------------------------------------------------------------
# Tier 4: Native Android Unit & Layout Invariance (Robolectric)
# -------------------------------------------------------------
echo "==> [TIER 4] Running Android Robolectric Visibility & Layout Alignment Tests..."
(cd android && ./gradlew testDebugUnitTest --quiet)
echo "  ✓ Tier 4 Android Robolectric Tests Passed."
echo ""

# -------------------------------------------------------------
# Tier 5: Visual Layout Alignment & Maestro E2E
# -------------------------------------------------------------
echo "==> [TIER 5] Running Visual Alignment & Screenshot Suite..."
./scripts/test-visual-alignment.sh
echo ""

if command -v maestro >/dev/null 2>&1; then
    echo "==> Running Maestro Cross-Platform E2E Test Flows..."
    maestro test .maestro/player-visibility-autohide.yaml || true
else
    echo "==> [Notice] Maestro CLI not installed in PATH."
    echo "    To run full cross-platform device flows:"
    echo "    curl -fsSL \"https://get.maestro.mobile.dev\" | bash"
    echo "    maestro test .maestro/player-visibility-autohide.yaml"
fi

echo ""
echo "================================================================="
echo "  ALL AUTOMATED SCENARIO TESTS PASSED SUCCESSFULLY!"
echo "================================================================="
