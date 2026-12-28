#!/usr/bin/env bash
#
# Stops the whole run when the config lists a package the Homebridge project doesn't own.
# Run right after the config is loaded, before anything is resolved, installed or pushed.
#
# Usage: check-owned.sh <config.json>
# Exit 0 when every package is allowed. Exit 1 (with an ::error:: for each) when any is not.
#
# Why: the bot's updates can merge, and publish a prerelease, with no human review. That is only
# safe for code we publish ourselves. In Dec 2026 it was following matter.js nightly builds.
#
# There is deliberately no config option to switch this off: allowing another package means a
# reviewed change to this file.

set -euo pipefail

config="${1:?usage: check-owned.sh <config.json>}"

names=$(jq -r '.directories[].packages[].name' "$config") || {
  echo "::error::Could not read the package names from $config"
  exit 1
}

# The scope owned by the Homebridge project.
owned_scope='^@homebridge/[a-z0-9][a-z0-9._-]*$'

failed=0
while IFS= read -r name; do
  [[ "$name" =~ $owned_scope ]] && continue

  case "$name" in
    # Unscoped packages published from github.com/homebridge.
    homebridge | homebridge-config-ui-x | fast-srp-hap | ffmpeg-for-homebridge) ;;
    # Bundled by homebridge-apt-pkg. Only this package, not the whole @homebridge-plugins scope.
    @homebridge-plugins/homebridge-updater) ;;
    # The one third-party exception: homebridge-apt-pkg bundles the Node.js runtime.
    node) ;;
    *)
      echo "::error::$name is not a Homebridge-owned package, so the dependency bot will not run. Remove it from the config."
      failed=1
      ;;
  esac
done <<< "$names"

exit "$failed"
