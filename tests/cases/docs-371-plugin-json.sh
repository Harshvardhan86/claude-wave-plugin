#!/usr/bin/env bash
# tests/cases/docs-371-plugin-json.sh — AC-371.
# Verify that .claude-plugin/plugin.json has version == "0.4.0" and no "hooks" key,
# and that its description is the one in marketplace.json.
set -u

name="${WV_CASE_NAME:-$(basename "$0" .sh)}"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"
rc=0
fail() { printf 'ASSERT FAIL: %s\n' "$*" >&2; rc=1; }

# Check version is 0.4.0
if ! jq -e '.version == "0.4.0"' .claude-plugin/plugin.json >/dev/null 2>&1; then
  fail "plugin.json version is not 0.4.0"
fi

# Check hooks key does not exist
if jq -e 'has("hooks")' .claude-plugin/plugin.json >/dev/null 2>&1; then
  fail "plugin.json has a hooks key (must not be present)"
fi

# The description stands in three places, says the same in each and names the
# lessons catalogue.
want="$(jq -r '.description // empty' .claude-plugin/plugin.json)"
case "$want" in
  *'a catalogue of lessons'*) ;;
  *) fail "plugin.json description does not name the lessons catalogue" ;;
esac
if ! jq -e --arg d "$want" '.description == $d and ([.plugins[].description] | all(. == $d))' \
  .claude-plugin/marketplace.json >/dev/null 2>&1; then
  fail "marketplace.json does not repeat the description of plugin.json"
fi

printf 'RAN docs-check %s decision=allow\n' "$name" >> "$log"
exit $rc
