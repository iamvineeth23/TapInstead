#!/bin/bash

# Test runner script for TapInstead

echo "=== TapInstead Test Suite ==="
echo ""

# Run tests using Swift Package Manager
echo "🧪 Running tests with Swift Package Manager..."
if swift test "$@" && bash Tests/DeviceLifecycle/run.sh; then
    echo ""
    echo "🎉 All tests passed!"
    exit 0
else
    echo ""
    echo "💔 Some tests failed"
    exit 1
fi
