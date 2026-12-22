#!/bin/zsh
set -eu
cd "$(dirname "$0")"
export PATH="$PATH:/Applications/Codex.app/Contents/Resources:/opt/homebrew/bin:/usr/local/bin"
exec node server/native.cjs
