#!/usr/bin/env bash
#
# Prints the highest version of an npm package that matches a regex pattern.
#
# Usage: resolve-pattern.sh <package> <pattern>
#   resolve-pattern.sh homebridge '^2\.5\.1(-beta\.[0-9]+)?$'   -> 2.5.1
#
# Versions are ranked with semver, not sort -V, which puts 2.5.1-beta.17 above 2.5.1.
# With sort -V, a pattern that matches a release and its betas picked the last beta, and once the
# release was pinned the downgrade check then failed the run.
#
# Needs npm, npx and jq. Exit code 1 when nothing matches or npm can not be reached.

set -euo pipefail

PKG="${1:?usage: resolve-pattern.sh <package> <pattern>}"
# An empty pattern is allowed: it matches every version, as it did before this script
PATTERN="${2?usage: resolve-pattern.sh <package> <pattern>}"

if ! json=$(npm view "$PKG" versions --json 2> /dev/null) || [ -z "$json" ]; then
  echo "::error::Could not list the versions of $PKG" >&2
  exit 1
fi

# "npm view" prints a plain string when a package has only one version
mapfile -t matches < <(jq -r --arg re "$PATTERN" '(if type == "array" then .[] else . end) | select(test($re))' <<< "$json")

if [ "${#matches[@]}" -eq 0 ]; then
  echo "::error::No versions found for $PKG matching pattern $PATTERN" >&2
  exit 1
fi

highest=$(npx -y semver@7 "${matches[@]}" | tail -n 1)

if [ -z "$highest" ]; then
  echo "::error::Could not pick the highest version of $PKG matching $PATTERN" >&2
  exit 1
fi

echo "$highest"
