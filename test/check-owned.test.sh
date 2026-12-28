#!/usr/bin/env bash
#
# Tests for scripts/check-owned.sh. No network access needed.

set -uo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
failed=0

ok() { echo "  ok    $1"; }
fail() { echo "  FAIL  $1${2:+ ($2)}"; failed=$((failed + 1)); }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Writes a config with one directory per argument, each listing one package.
config() {
  printf '%s\n' "$@" | jq -Rn '{directories: [inputs | {directory: ".", packages: [{name: ., tag: "latest"}]}]}' > "$tmp/config.json"
}
allows() { config "$@"; if bash scripts/check-owned.sh "$tmp/config.json" >/dev/null 2>&1; then ok "allows $*"; else fail "allows $*"; fi; }
blocks() { config "$@"; if bash scripts/check-owned.sh "$tmp/config.json" >/dev/null 2>&1; then fail "blocks $*"; else ok "blocks $*"; fi; }

echo "== check-owned: Homebridge packages, and Node.js, are allowed"
allows homebridge
allows homebridge-config-ui-x
allows fast-srp-hap
allows ffmpeg-for-homebridge
allows @homebridge/hap-nodejs
allows @homebridge-plugins/homebridge-updater
allows node

echo "== check-owned: anything else stops the run"
blocks @matter/main
blocks @matter/nodejs
blocks @homebridge/hap-nodejs @matter/main
blocks @matter/main @homebridge/hap-nodejs
blocks homebridge-some-plugin
blocks @homebridge-plugins/homebridge-some-plugin
blocks @homebridge-evil/hap-nodejs
blocks @homebridge
blocks "@homebridge/hap-nodejs@npm:evil"
blocks "homebridge@npm:evil"
blocks ""

config @matter/main homebridge @matter/nodejs
out=$(bash scripts/check-owned.sh "$tmp/config.json" 2>&1)
if [ "$(grep -c '^::error::@matter/' <<< "$out")" -eq 2 ]; then ok "every blocked package is named"; else fail "every blocked package is named" "$out"; fi

echo 'not json' > "$tmp/bad.json"
if bash scripts/check-owned.sh "$tmp/bad.json" >/dev/null 2>&1; then fail "an unreadable config fails"; else ok "an unreadable config fails"; fi

echo
if [ "$failed" -eq 0 ]; then
  echo "All tests passed"
else
  echo "$failed test(s) failed"
  exit 1
fi
