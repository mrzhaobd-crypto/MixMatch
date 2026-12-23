#!/bin/zsh
set -eu
cd "$(dirname "$0")"
export PATH="$HOME/.local/bin:$PATH:/opt/homebrew/bin:/usr/local/bin"
if [[ ! -f server/node_modules/qrcode-generator/package.json ]]; then (cd server && npm ci); fi
if [[ ! -f build/web/main.dart.js ]]; then flutter build web --no-web-resources-cdn; fi
exec node server/phone.cjs
