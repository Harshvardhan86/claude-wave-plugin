#!/usr/bin/env bash
# tests/cases/docs-376-readme-changelog.sh — AC-376.
# Verify README.md and CHANGELOG.md:
# - README carries a hooks section and the 0.4.0 badge and Status paragraph
# - CHANGELOG has the current 0.4.0 entry; the 0.3.1 and 0.3.0 entries are history
#   and stay, as do the historical 0.2.1 rule contracts and the 0.2.0 entry listing
#   the hooks layer, three modes and data files
# - every other mention of 0.3.0 in the live docs says when something arrived
#   and stays (docs-031-misc pins the files that state 0.4.0 and 0.3.1)
set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"

name="${WV_CASE_NAME:-$(basename "$0" .sh)}"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"
rc=0
fail() { printf 'ASSERT FAIL: %s\n' "$*" >&2; rc=1; }

# Check README
readme="README.md"
if ! command grep -F 'Hook enforcement (v0.2.0)' "$readme" >/dev/null 2>&1; then
  fail "README missing 'Hook enforcement (v0.2.0)' section"
fi

if ! command grep -F 'version-0.4.0-blue.svg' "$readme" >/dev/null 2>&1; then
  fail "README missing 0.4.0 version badge"
fi
if command grep -F 'version-0.3.1-blue.svg' "$readme" >/dev/null 2>&1; then
  fail "README still carries the 0.3.1 version badge"
fi
status="$(sed -n '/^## Status/,/^## Contributing/p' "$readme")"
if ! command grep -F '**v0.4.0**' <<< "$status" >/dev/null 2>&1; then
  fail "README Status paragraph does not state v0.4.0"
fi

# Check CHANGELOG
changelog="CHANGELOG.md"
if ! command grep -F '## [0.2.0]' "$changelog" >/dev/null 2>&1; then
  fail "CHANGELOG missing [0.2.0] entry"
fi

# The current release has its own entry, above the 0.3.1 one.
newest="$(sed -n '/^## \[0.4.0\]/,/^## \[0.3.1\]/p' "$changelog")"
if [ -z "$newest" ]; then
  fail "CHANGELOG has no [0.4.0] entry above [0.3.1]"
fi
if [ "$(command grep -n '^## \[' "$changelog" | head -1 | cut -d: -f2- | cut -c1-9)" != '## [0.4.0' ]; then
  fail "CHANGELOG's first entry is not [0.4.0]"
fi
for term in '## [0.4.0] — 20' 'catalogue of lessons' 'project lessons file' '## Lessons' \
            'inherited the approvals' 'interrupted part way' 'checkpoint command could save nothing' \
            '### Known limits' 'has not been measured' 'ignores TERM, INT and HUP' '--force' \
            'a waiting ledger file' 'planned for a later release'; do
  if ! command grep -F -e "$term" <<< "$newest" >/dev/null 2>&1; then
    fail "CHANGELOG 0.4.0 entry missing $term"
  fi
done

# The 0.3.1 entry is history now and stays as written.
previous="$(sed -n '/^## \[0.3.1\]/,/^## \[0.3.0\]/p' "$changelog")"
for term in '## [0.3.1] — 2026-12-04' 'Superseded-test census' 'Rule-copy census' 'Deferral check' \
            'Limits census' 'Long test runs are scarce' 'planned for 0.4.0, not 0.3.1'; do
  if ! command grep -F "$term" <<< "$previous" >/dev/null 2>&1; then
    fail "CHANGELOG 0.3.1 entry missing $term"
  fi
done

# The 0.3.0 contracts are history now and stay as written.
current="$(sed -n '/^## \[0.3.0\]/,/^## \[0.2.1\]/p' "$changelog")"
for term in '## [0.3.0] — 2026-10-27' '[UIA]' '[BEN]' '[ES]' '[BF-ES]' '[BEN-CLOSE]' \
            'vocabulary' 'W-UNDELIVERED' '38 rules'; do
  if ! command grep -F "$term" <<< "$current" >/dev/null 2>&1; then
    fail "CHANGELOG current release missing $term"
  fi
done
if ! command grep -F 'v0.3.0 adds' "$readme" >/dev/null 2>&1; then
  fail "README missing the current enforcement additions"
fi

# History that names 0.3.0 stays: it says when each thing arrived.
root="$WV_REPO_ROOT"
for pair in 'skills/wave-orchestrator/SKILL.md|v0.3.0 adds' 'framework/SKILL.md|Scope rule (v0.3.0)' \
            'framework/references/03-wave-pipeline.md|v0.3.0 additions' \
            'framework/references/11-hooks-and-automation.md|Wave completion (v0.3.0)'; do
  f="${pair%%|*}"; t="${pair#*|}"
  if ! command grep -F "$t" "$root/$f" >/dev/null 2>&1; then
    fail "$f lost its history line '$t'"
  fi
done

# The previous release entry and its README sentence are history and must stay.
release="$(sed -n '/^## \[0.2.1\]/,/^## \[0.2.0\]/p' "$changelog")"
for term in '## [0.2.1] — 2026-09-12' 'W-BGWAIT' 'W-POLL' 'W-LEFTOVER' '37 rules'; do
  if ! command grep -F "$term" <<< "$release" >/dev/null 2>&1; then
    fail "CHANGELOG 0.2.1 release missing $term"
  fi
done
if ! command grep -F 'v0.2.1 adds' "$readme" >/dev/null 2>&1; then
  fail "README missing the 0.2.1 enforcement additions"
fi

# Check for key terms in CHANGELOG 0.2.0 section
if ! command grep -A 30 '\[0.2.0\]' "$changelog" | command grep -F 'Hook enforcement' >/dev/null 2>&1; then
  fail "CHANGELOG 0.2.0 section missing 'Hook enforcement'"
fi

# Check for three modes mentioned
for mode in 'full' 'demo' 'solo'; do
  if ! command grep -A 40 '\[0.2.0\]' "$changelog" | command grep -i "$mode" >/dev/null 2>&1; then
    fail "CHANGELOG 0.2.0 section missing mention of $mode mode"
  fi
done

# Check for data files mentioned (TSV or data files references)
if ! command grep -A 40 '\[0.2.0\]' "$changelog" | command grep -i 'tsv\|data' >/dev/null 2>&1; then
  fail "CHANGELOG 0.2.0 section missing reference to data files"
fi

printf 'RAN docs-check %s decision=allow\n' "$name" >> "$log"
exit $rc
