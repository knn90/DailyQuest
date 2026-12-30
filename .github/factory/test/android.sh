#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)/android"
./gradlew --continue -Dorg.gradle.jvmargs=-Xmx2g testDebugUnitTest assembleDebug lintDebug
