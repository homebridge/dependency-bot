#!/usr/bin/env bash
#
# Tests for scripts/resolve-pattern.sh. Needs network access to the npm registry, jq and npx.
# Uses published homebridge versions. Each pattern is bounded to versions that already exist, so a
# new release can never change the expected answer.

set -uo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
RESOLVE=scripts/resolve-pattern.sh
failed=0

ok() { echo "  ok    $1"; }
fail() { echo "  FAIL  $1${2:+ ($2)}"; failed=$((failed + 1)); }
check() { if [ "$2" = "$3" ]; then ok "$1"; else fail "$1" "expected '$2', got '$3'"; fi; }

echo "== a release beats its own betas (semver, not sort -V)"
# 2.5.1 and 2.5.1-beta.0 to beta.17 all match. sort -V picked 2.5.1-beta.17.
check "homebridge 2.5.1 or its betas picks 2.5.1" "2.5.1" \
  "$(bash "$RESOLVE" homebridge '^2\.5\.1(-beta\.([0-9]|1[0-7]))?$' 2>/dev/null)"

echo "== betas are ranked by number, not as text"
check "homebridge 2.5.1 betas pick beta.17, not beta.9" "2.5.1-beta.17" \
  "$(bash "$RESOLVE" homebridge '^2\.5\.1-beta\.([0-9]|1[0-7])$' 2>/dev/null)"

echo "== a higher version wins across minor versions"
check "homebridge 2.4.x up to 2.5.1 picks 2.5.1" "2.5.1" \
  "$(bash "$RESOLVE" homebridge '^2\.(4\.[0-9]+|5\.[01])(-beta\.([0-9]|1[0-9]|2[0-2]))?$' 2>/dev/null)"

echo "== an empty pattern matches every version, as before"
got=$(bash "$RESOLVE" homebridge '' 2>/dev/null)
check "empty pattern resolves to a version" "yes" "$([ -n "$got" ] && echo yes || echo no)"

echo "== a pattern that matches nothing fails the run"
if bash "$RESOLVE" homebridge '^0\.0\.0-no-such-version$' >/dev/null 2>&1; then
  fail "no match exits non-zero"
else
  ok "no match exits non-zero"
fi

if [ "$failed" -gt 0 ]; then
  echo "$failed test(s) failed"
  exit 1
fi
echo "All tests passed"
