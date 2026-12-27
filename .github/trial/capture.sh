#!/usr/bin/env bash
set -euo pipefail

name=$1
started=$SECONDS
dq() { .claude/skills/verify-dailyquest/scripts/dq "$@"; }
lap() { echo "TRIAL | $name | $1 | $((SECONDS - started))s"; }
trap 'dq cleanup || true' EXIT

dq launch
lap launched
dq doctor
dq value "Today's progress"
dq tap "Meditate, completed"
progress=$(dq value "Today's progress")
echo "$progress"
[[ "$progress" == *"0 of 1 marked"* ]]
dq tap "Meditate, not completed"
progress=$(dq value "Today's progress")
echo "$progress"
[[ "$progress" == *"All 1 marked"* ]]
cp "$(dq shot "$name")" "$OUTPUT_DIR/$name.png"
lap captured
