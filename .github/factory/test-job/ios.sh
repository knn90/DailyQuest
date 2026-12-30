#!/usr/bin/env bash
set -uo pipefail
cd "$(git rev-parse --show-toplevel)/ios"

destination='platform=iOS Simulator,name=iPhone 17'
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
