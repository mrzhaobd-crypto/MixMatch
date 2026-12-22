#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
dart analyze lib test
flutter test --no-pub --concurrency=1 --reporter expanded
node --test server/check.cjs
flutter build web --no-pub --no-web-resources-cdn --no-wasm-dry-run
