#!/usr/bin/env bash
# Run the checks CI runs. M0: build the package and run the tests.
set -euo pipefail

cd "$(dirname "$0")/.."

swift build
swift test
swift run Benchmark --quick
