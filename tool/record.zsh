#!/bin/zsh
# Only run with a dedicated, idle simulator. Output is a backup, not device evidence.
set -eu
cd "$(dirname "$0")/.."
[[ $# == 2 ]] || { echo 'Usage: tool/record.zsh SIMULATOR_ID new-output.mov'; exit 2; }
device="$1"
out="$2"
[[ ! -e "$out" ]] || exit 3
app=build/ios/iphonesimulator/Runner.app
work=$(mktemp -d)
node tool/demo_server.cjs >"$work/log" 2>&1 &
server=$!
rec=''
function cleanup_demo {
  if [[ -n "$rec" ]]; then kill -INT "$rec" 2>/dev/null || true; fi
  kill -TERM "$server" 2>/dev/null || true
  cat "$work/log"
  rm -f "$work/log"
  rmdir "$work"
}
trap cleanup_demo EXIT
function wait_for_demo {
  for i in {1..180}; do
    if grep -qx "$1" "$work/log"; then return 0; fi
    if grep -qx failed "$work/log" || ! kill -0 "$server" 2>/dev/null; then return 1; fi
    sleep 0.25
  done
  return 1
}
wait_for_demo listening
xcrun simctl bootstatus "$device" -b >/dev/null
xcrun simctl install "$device" "$app"
xcrun simctl launch "$device" dev.mixmatch.mixmatch >/dev/null
wait_for_demo waiting
xcrun simctl io "$device" recordVideo --codec=h264 "$out" &
rec=$!
sleep 1
curl -fsS http://127.0.0.1:4391/demo/record >/dev/null
wait_for_demo verified
kill -INT "$rec"
wait "$rec" || true
rec=''
test -s "$out"
