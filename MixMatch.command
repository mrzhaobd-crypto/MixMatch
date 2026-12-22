#!/bin/zsh
set -eu
cd "$(dirname "$0")"
if ! command -v node >/dev/null; then
  export PATH="/Applications/Codex.app/Contents/Resources:/opt/homebrew/bin:/usr/local/bin:$PATH"
fi
if [[ ! -f server/node_modules/json-server/package.json ]]; then
  (cd server && npm ci)
fi
if [[ ! -f build/web/main.dart.js ]]; then
  flutter build web --no-web-resources-cdn
fi
if curl -fsSI --max-time 3 http://127.0.0.1:4317/ | grep -iq 'X-App: MixMatch'; then
  open 'http://127.0.0.1:4317/'
  exit
fi
node server/start.cjs &
service=$!
trap 'kill "$service" 2>/dev/null || true' EXIT
for i in {1..35}; do
  if curl -fsSI --max-time 1 http://127.0.0.1:4317/ 2>/dev/null | grep -iq 'X-App: MixMatch'; then
    open 'http://127.0.0.1:4317/'
    echo 'MixMatch 正在运行。结束预览请按 Control+C。'
    wait "$service"
    exit
  fi
  sleep .3
done
echo '启动失败，请检查 4317 端口是否被占用。'
exit 1
