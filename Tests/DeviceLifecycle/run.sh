#!/bin/bash
set -e

cd "$(dirname "$0")/../.."
test_dir=Tests/DeviceLifecycle
build_dir=$(mktemp -d "${TMPDIR:-/tmp}/tapinstead-lifecycle.XXXXXX")
trap 'rm -rf "$build_dir"' EXIT

export MACOSX_DEPLOYMENT_TARGET=12.0

clang -c "$test_dir/MultitouchMock.m" -o "$build_dir/mock.o"
swiftc -module-cache-path "$build_dir/cache" \
    -import-objc-header "$test_dir/MultitouchMock.h" \
    "$test_dir/main.swift" Sources/TapInstead/{AppDelegate,MultitouchManager,SettingsView,TroubleshootView}.swift \
    Sources/TapInsteadLib/*.swift "$build_dir/mock.o" -o "$build_dir/check"
"$build_dir/check"
