#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)/.github/factory"
npm test
npm run typecheck
