# `tests/cases/` — case-file schema

`tests/run.sh` discovers every file under `tests/cases/**` (excluding this
README) whose extension is `.json` or `.sh`, runs it, and prints one
`PASS <name>` or `FAIL <name>: <reason>` line per case. A case's **name** is
its basename with the extension stripped (`lib-foo.json` -> `lib-foo`),
regardless of which subdirectory it lives in — names must be unique across
the whole tree.

## JSON case schema

```json
{
  "script": "pre-agent.sh",
  "env": { "SOME_VAR": "value" },
  "seed": {
    "state": "state/valid-full.json",
    "started_hours_before_now": 1,
    "files": { "relative/path.txt": "file contents" },
    "transcripts": { ".wave/tr/agent.jsonl": "transcripts/all-opus.jsonl" },
    "staged": ["relative/path.txt"]
  },
  "stdin": { "hook_event_name": "PreToolUse", "...": "..." },
  "expect": {
    "exit": 0,
    "decision": "deny|block|warn|allow|silent",
    "rule": "W-TAG",
    "rules": ["W-TAG", "W-OTHER"],
    "stderr_rules": ["W-TAG", "W-OTHER"],
    "reason_template": "W-TAG",
    "reason_contains": ["substring the rendered reason must carry"],
    "stdout_absent": ["substring stdout must not carry"],
    "state_assert": ".status == \"active\"",
    "ledger_lines": 1,
    "files_absent": ["some/path"],
    "negative_control_for": "W-TAG",
    "harness_fails": true
  }
}
```

`script` is required: a case without it fails (`case is missing required
'script' field`). Every other field is optional; `stdin` defaults to `{}` when
it is absent, and `expect` fields are checked only when present (a case does
not need to assert every field).

- **`script`** — a hook script name. A bare name (no `/`) resolves to
  `scripts/hooks/<name>`; a path containing `/` resolves relative to the repo
  root (used by the harness's own fixture scripts under `tests/fixtures/`,
  never by a real hook case).
- **`ac`** / **`note`** — informational only, ignored by the harness: the AC id
  a case implements and a one-line statement of what it asserts, so a case's
  provenance travels with the case rather than living only in a report.
- **`env`** — extra environment variables exported to the script's process.
- **`seed.state`** — a path relative to `tests/fixtures/` (or an absolute
  path) copied to `<tmp-project>/.wave/state.json` before the run; an empty
  `.wave/lock` file is also created (mirroring `wave-init.sh`).
- **`seed.started_hours_before_now`** — rewrites the seeded state's `started` to
  that many whole hours before the instant this case runs at (`env.WV_NOW` if the
  case names one, else the pinned clock in `tests/lib/assert.sh`). Needs
  `seed.state`. Use it in any case whose assertion depends on which side of
  session-start.sh's 24h staleness boundary the wave falls: a fixture's literal
  `started` and the pin are two constants nothing holds a fixed distance apart, so
  a case that asserted the not-stale branch went red the moment
  `WV_PINNED_NOW=2026-11-01T00:00:00Z` moved the pin past it — with the product
  behaving exactly as specified. Deriving one side from the other is what makes
  `WV_PINNED_NOW=<any instant> bash tests/run.sh` a proof rather than a window.
- **`seed.files`** — a map of project-relative path -> file contents, written
  before the run.
- **`seed.transcripts`** — a map of project-relative destination path ->
  fixture path (resolved under `tests/fixtures/`, or absolute). Each fixture is
  copied to that destination before the run. This is how a `SubagentStop` case
  points `agent_transcript_path` at a real multi-line JSONL transcript without
  restating its bytes inline: the fixture stays the single source of truth
  under `tests/fixtures/transcripts/`. A fixture that cannot be found fails the
  case loudly (`SEED-FAILED` in the case log) rather than running the hook
  against an absent file — which would silently assert the hook's
  "no transcript" path while claiming to test the opposite.
- **`seed.staged`** — paths (already written via `seed.files`) that are
  `git add`-ed in the temp project before the run, for cases that need a
  file to be staged rather than merely present.
- **`stdin`** — the exact JSON object piped to the script on stdin. Every
  top-level key, and every key under `tool_input`, must appear in
  `tests/fixtures/measured-keys.txt` — see that file for how to extend it.
  No field name may be invented (AC-405).
- **`expect.decision`** — one of:
  - `silent`: exit 0, empty stdout, empty stderr.
  - `allow`: exit 0 and the output is not a deny or block shape (may still
    carry a warn-style `additionalContext`).
  - `deny`: `{"hookSpecificOutput":{"hookEventName":"...","permissionDecision":"deny","permissionDecisionReason":"..."}}`.
  - `block`: `{"decision":"block","reason":"..."}` (SubagentStop only).
  - `warn`: `{"hookSpecificOutput":{"hookEventName":"...","additionalContext":"..."}}`
    — the same object as a deny/warn but with `additionalContext` and no
    `permissionDecision` (Global Constraint 5). A `SubagentStop` warn is a
    state/ledger side effect rather than an stdout shape; assert that kind
    with `assert_state` / `assert_ledger_lines` instead of `assert_warn`.
- **`expect.rule`** — the rule id (`W-...`) the rendered reason must carry.
  Declaring this makes the case the **positive** case for that rule id. With a
  `deny`/`block`/`warn` decision the reason must start with `[<rule>] ` AND
  carry exactly one `W-` token in total.
- **`expect.rules`** — for a hook call that queues SEVERAL warnings into its one
  JSON object (on a stdout warn channel; the close-time W-LEFTOVER /
  W-UNDELIVERED / W-SCORECARD composition is written by the closing SubagentStop
  to stderr, see `stderr_rules`): the exact ORDERED list of `W-` rule tokens the WHOLE reason (for
  a warn, the whole `additionalContext`) must carry. Both the count and the order
  are asserted — every `W-[A-Z0-9-]+` token in the text is extracted, the same
  way the single-token check counts them, and the list must equal this one — and
  the reason must start with `[<first rule>] `. With a `deny`/`block`/`warn`
  decision the shape check takes the first rule of the list. Every id in the list
  counts as a **positive** case for coverage. A case declares `rule` OR `rules`,
  never both, and the two are exclusive by KEY PRESENCE: `"rule": ""` or
  `"rule": null` beside `rules` is still both keys. A case declaring both, or a
  `rules` that is not a non-empty array of `W-` ids, fails as a harness error.
  Self-checks: `_selfcheck-rules-order` (right order, passes) and the inverted
  `_selfcheck-rules-wrong-order` / `_selfcheck-rules-short` /
  `_selfcheck-rules-and-rule` / `_selfcheck-rules-and-rule-empty` /
  `_selfcheck-rules-and-rule-null` (reversed list, a list missing a rendered
  token, both keys declared with a real, an empty and a null `rule` — each must be
  rejected; the three both-keys cases carry no `decision`, so the exclusivity
  check is the only assertion that can reject them).
- **`expect.stderr_rules`** — the same exact ORDERED list, read from **stderr**:
  the only warning channel `SubagentStop` and `PreCompact` have, so this is how a
  case asserts the close-time composition the closing `SubagentStop` writes
  there (one warning per line). Count and order are asserted with the same token
  regex, stderr must start with `[<first rule>] `, and it never falls back to
  stdout. Independent of `decision`. A case declares exactly ONE of `rule`,
  `rules` and `stderr_rules`: `stderr_rules` is exclusive with `rule` and with
  `rules` by KEY PRESENCE, as those two are with each other (`"rule": ""` or
  `"rule": null` beside `stderr_rules` is still both keys), and a case declaring
  both is a harness error.
  Every id in the list counts as a **positive** case for coverage, and
  `tests/tools/reason-corpus.sh` drives each listed id on its own line of the
  text. A `stderr_rules` that is not a non-empty array of `W-` ids is a harness
  error. Self-checks: `_selfcheck-stderr-rules-order` (passes) and the inverted
  `_selfcheck-stderr-rules-wrong-order` / `_selfcheck-stderr-rules-stdout-only`
  (reversed list; the right list but on stdout only — both must be rejected),
  plus the inverted exclusivity checks `_selfcheck-stderr-rules-and-rule` /
  `_selfcheck-stderr-rules-and-rule-empty` / `_selfcheck-stderr-rules-and-rule-null`
  / `_selfcheck-stderr-rules-and-rules` (a real, an empty and a null `rule`, and a
  `rules` list, beside a correct `stderr_rules`). None carries a `decision`, and
  the `rules` one drives a fake-hook trigger that writes the list on both
  channels, so the exclusivity check is the only assertion that can reject them.
- **`expect.negative_control_for`** — the rule id this case proves does
  *not* fire on a neighbouring, otherwise-similar input (paired with
  `expect.decision: "allow"` or `"silent"`). Declaring this makes the case
  the rule's **negative control**.
- **`expect.reason_template`** — asserts the rendered reason starts with
  `[<rule>] ` (Interfaces: every `reasons.tsv` template starts that way).
  Byte-exact template comparison against `hooks/reasons.tsv` is
  `tests/tools/reason-corpus.sh`'s job, not this harness's.
- **`expect.reason_contains`** — a list of **literal** substrings the rendered
  reason (or, for a warn, the `additionalContext`) must contain. Literal, not
  glob or regex, because a reason quotes the offending dispatch and that text
  routinely carries `*`, `[`, `$` and `\`. Use it when an AC says the reason
  must *name* something (the active wave id, the offending prefix, the roles a
  phase defines) — `reason_template` only checks the `[<rule>] ` prefix. A
  substring MAY span a newline: the list is decoded whole rather than read line by
  line, so a two-line needle is one assertion. It used to be split on newlines
  into two independent single-line assertions, both of which a reason can satisfy
  without ever containing the two-line string the case asked for.
- **`expect.stderr_contains`** — a list of **literal** substrings stderr must
  contain. `SubagentStop` and `PreCompact` have no `additionalContext` channel, so
  a warning on those events reaches the operator on stderr and nowhere else; this
  is how a case asserts that it was actually emitted rather than merely that it
  did not break the decision.
- **`expect.stdout_absent`** — a list of literal substrings that must **not**
  appear anywhere in stdout. This is how a case proves a rule did not fire (no
  `W-MODEL-UNKNOWN` token) and how an injection case proves the hook treated
  its input as data (no `uid=` from a substituted `id`).
- **`expect.state_assert`** — a `jq` boolean filter evaluated against the
  temp project's `.wave/state.json` after the run.
- **`expect.ledger_lines`** — the exact line count of
  `.wave/ledger.jsonl` after the run (0 if the file never got created).
  Because `wc -l` counts newlines, `ledger_lines: 1` also proves the file ends
  in exactly one newline.
- **`expect.ledger_assert`** — a `jq` boolean filter evaluated against the
  **last** line of `.wave/ledger.jsonl` (the line the run appended). The line
  must parse, so this doubles as the append-integrity check: a torn or
  interleaved line fails `jq -e`.
- **`expect.ledger_prefix_unchanged`** — an integer *n*: the first *n* lines of
  `.wave/ledger.jsonl` must still be byte-identical to the first *n* lines the
  case seeded via `seed.files[".wave/ledger.jsonl"]`. Append-only is a stronger
  claim than the line count, which a rewrite can also satisfy.
- **`expect.files_absent`** — project-relative paths that must not exist
  after the run.
- **`expect.harness_fails`** — see "Self-check cases" below.

A case may instead be a `tests/cases/<area>-<name>.sh` script for multi-step
or concurrency scenarios. It is executed directly (not sourced); it must
`source "$(dirname "$0")/../lib/assert.sh"`, drive `run_hook` itself as many
times as it needs (e.g. to fire N concurrent callers against one seeded
project), and exit 0 for PASS and non-zero for FAIL, printing its own diff on
failure. Every `run_hook` call it makes writes the same positive run marker
as the JSON path, so the harness's "case log carries its run marker" check
covers `.sh` cases too.

## The wording table (`docs-031-*`)

`docs-031-contracts.sh` checks the 0.3.1 wording contracts from one table in
`tests/lib/contracts031.py`: one row per contract and target file, naming the
section it must sit in, the sentences it must carry and any replaced sentence
that must be gone. The reader folds line breaks, the pipeline tree's margin and
bold markers before it compares, and it proves itself on an in-memory tree
before it reads the real one. The table and the reader need `python3` (any 3.x)
on the test host; without it the case fails loudly. To add a contract, add a
row to the table; `docs-031-refused-commands.sh` then also drives every command
found in that text through `pre-bash.sh`.

## The rule-id coverage self-check

The id universe is the union of every id in `hooks/reasons.tsv` when that
file exists (it ships with the plugin; a missing file contributes nothing) and
every id the selected JSON cases declare. A case is a **positive** for an id
when it declares it in `expect.rule`, or lists it in `expect.rules` or
`expect.stderr_rules` (every listed id counts); it is a **negative control**
when it declares it in `expect.negative_control_for`. For every id in the
universe, at least one positive and at least one negative control must exist
(AC-402).

The pre-pass reads only the cases the run selected, so under `--filter` the
check is about the filtered set, and it reports a gap in one of two ways:

- **A selected positive whose id has no selected negative control fails that
  case**, with or without `--coverage` (`rule W-X: no negative control` is
  appended to its result). Select the negative control too, or run the family.
- **An id with no selected positive at all** is a suite-level line,
  `coverage: rule W-X: ...`. It is printed on every run and fails the run only
  under `--coverage`, so a narrow `--filter` prints many of these harmlessly.

## `tests/fixtures/state/` and `tests/fixtures/transcripts/`

`tests/fixtures/state/example-active.json` is a minimal `{"status":"active"}`
placeholder used only by this task's own smoke test
(`tests/fixtures/fake-hook.sh` only ever looks at `status`). The real,
schema-complete state fixtures (`valid-full`, `invalid`, `schema2`, `no-mode`,
`enforce-typo`, `no-enforce`, `closed`) exercise the schema
`scripts/hooks/lib.sh` defines.

`tests/fixtures/transcripts/example.jsonl` is one line in the shape measured
in spec section 2 (`type":"assistant"`, `message.model`, `message.usage.{input_tokens,output_tokens,cache_creation_input_tokens,cache_read_input_tokens}`),
kept only to document that shape. Scenario fixtures (`all-opus`, `one-haiku`,
`all-haiku`, `zero-assistant`, `model-less`, a truncated final line, an
over-cap file) are what `wv_transcript_stats` is tested against.

## Self-check cases (`tests/cases/_selfcheck/`)

These cases test the harness itself, not any hook. Each one is a
deliberately broken or incomplete fixture that exercises one of the five
built-in detections:

1. a case naming a script that does not exist,
2. a case file that is exactly 0 bytes,
3. a case file that is not a parseable JSON object,
4. a case whose `stdin` uses a key absent from `measured-keys.txt`,
5. a rule id with a positive case (`expect.rule`) and no negative control.

For (1), (3) and (4) the case JSON carries `"expect": {"harness_fails": true, ...}`.
A case with `harness_fails: true` inverts the normal PASS/FAIL meaning: it
PASSes when the harness's own checks correctly rejected it, and FAILs if the
harness let the defect through undetected.

(2) cannot carry that field — a 0-byte file cannot carry any JSON — so the
inversion is instead keyed on location: **a 0-byte case file is always a
plain failure of the suite, except when it lives under
`tests/cases/_selfcheck/`, where it is understood to be the deliberate
self-check of the "0 bytes" detector** and is reported PASS once that
detector correctly flags it. A 0-byte file anywhere else in the corpus is a
real bug and is never inverted. The same inversion applies to a case file that
is not parseable JSON (`_selfcheck-unparseable.json`), which is that detector's
planted control — AC-401 names the detection, and without a control it was code
no case had ever executed.

`tests/cases/_selfcheck/` also carries one ordinary (non-inverted) case
proving the plumbing end to end — seeding an active state fixture, running a
throwaway test-only script (`tests/fixtures/fake-hook.sh`, never wired into
`hooks/hooks.json`), and asserting the deny JSON shape, the single-rule-token
rule, the reason-template prefix, the ledger line count and the state
assertion all in one pass.

## Suite-level behaviour

`tests/run.sh` exits non-zero if any case fails, if the number of cases it
executed is fewer than the number of case files it discovered (a sign the
run loop bailed out early), if any case file is 0 bytes or unparseable
(outside the exemption above), or if a case's log is missing its positive
run marker (`RAN <script> <case> decision=<x>`) after the harness attempted
to run it.

**Coverage gate.** See "The rule-id coverage self-check" above for its two
paths. The suite-level lines (an id with no positive case) are printed but do
not fail by default; `tests/run.sh --coverage` makes each one a failure, which
is how coverage is enforced at release time. A positive case whose id has no
negative control in the run fails as a case either way.

**A suite that cannot run at all — the whole file, not one case — is
reported `SKIPPED`, never counted as a pass.** This applies repo-wide: for
example `tests/e2e.sh` (added in a later task) is documented to skip itself
loudly when the host CLI is not on `PATH`; a `SKIPPED` suite must never be
reported or logged as if it had passed.

**Scratch directory.** Each run creates `${TMPDIR:-/tmp}/wave-plugin-tests.XXXXXX`
(`WV_RUN_TMP`). The process that created it removes it on exit when it ended
green; after any failure, or with `WV_KEEP_TMP=1`, it is kept and its path is
printed so the case logs inside stay readable. A case file run standalone does
the same for its own directory, an interrupted run is cleaned like a green one,
and a `WV_RUN_TMP` supplied by the caller is never removed
(`tests/cases/_selfcheck/data-scratch-cleanup.sh`). A killed mutant is a red
run by design, so every `tests/tools/mutants-*.sh` driver runs the harness with
`TMPDIR` inside its own temp root and removes it after each run (kept with
`--keep`): a mutation sweep leaves no scratch behind
(`tests/cases/_selfcheck/data-mutant-scratch.sh`).

**Case cleanups compose; never `trap ... EXIT` in a case.** bash keeps one
EXIT trap per process, so a case that installs its own replaces the scratch
cleanup and, run standalone, leaks its run directory. Register a cleanup with
`wv_on_exit '<command>'` (tests/lib/assert.sh) instead: handlers run in
registration order, each sees the original exit status in `$?`, the scratch
cleanup runs after them, and the process keeps the status it was exiting
with. `_selfcheck/data-scratch-cleanup.sh` runs a real case that registers
its own cleanup (`data-reasons.sh`) standalone, green and red, and refuses
any case file that still installs an EXIT trap.
