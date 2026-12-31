#!/usr/bin/env bash
set -uo pipefail
scripts=$(cd "$(dirname "$0")" && pwd)
cd "$(git rev-parse --show-toplevel)/ios" || exit 1

simulator=$(python3 "$scripts/simulator.py" "iPhone 17") || exit 1
xcrun simctl bootstatus "$simulator" -b > /dev/null || exit 1
destination="platform=iOS Simulator,id=$simulator"
derived="${RUNNER_TEMP:-${TMPDIR:-/tmp}}/DailyQuest-derived-data"
failed=()

xcode() {
  local name=$1 dir=$2; shift 2
  echo "::group::$name"
  (cd "$dir" && xcodebuild "$@" -scheme "$name" -destination "$destination" -derivedDataPath "$derived/$name" -quiet) || failed+=("$name")
  echo "::endgroup::"
}

for package in Packages/*/Package.swift Features/*/Package.swift; do
  dir=$(dirname "$package")
  xcode "$(basename "$dir")" "$dir" test
done
xcode DailyQuest . build -workspace DailyQuest.xcworkspace

if [ ${#failed[@]} -gt 0 ]; then
  echo "::error::iOS failed: ${failed[*]}"
  exit 1
fi
