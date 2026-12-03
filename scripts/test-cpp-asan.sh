#!/usr/bin/env bash
# scripts/test-cpp-asan.sh
# Compiles and runs PlayerStateCoordinator C++ tests under Clang AddressSanitizer & UndefinedBehaviorSanitizer

set -e

mkdir -p build

echo "==> Compiling PlayerStateCoordinator with AddressSanitizer..."
clang++ -std=c++17 -fsanitize=address,undefined -g -O1 \
  cpp/PlayerStateCoordinator.cpp \
  tests/cpp/TestCoordinator.cpp \
  -I cpp \
  -o build/test_coordinator_asan

echo "==> Executing C++ tests under ASan..."
./build/test_coordinator_asan

echo "==> C++ ASan verification SUCCESS."
