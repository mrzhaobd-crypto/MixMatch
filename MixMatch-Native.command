#!/bin/zsh
set -eu
cd "$(dirname "$0")"
export PATH="$HOME/.local/bin:$PATH:/opt/homebrew/bin:/usr/local/bin"
if [[ ! -f server/node_modules/json-server/package.json ]]; then (cd server && npm ci); fi
exec node server/native.cjs
