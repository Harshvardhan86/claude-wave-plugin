# wave-orchestrator

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://github.com/Harshvardhan86/claude-wave-plugin/blob/main/LICENSE) [![Version](https://img.shields.io/badge/version-0.4.0-blue.svg)](https://github.com/Harshvardhan86/claude-wave-plugin/blob/main/CHANGELOG.md) [![Plugin](https://img.shields.io/badge/plugin-ready-7C3AED.svg)](https://docs.claude.com/en/docs/claude-code/plugins) [![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](https://github.com/Harshvardhan86/claude-wave-plugin/blob/main/CONTRIBUTING.md)

> Run your coding agent like an engineering org. Wave-based execution with dedicated sub-agents per phase, computed-style visual verification, no "tsc passes" lies.

![A complete wave run — 17 phases, 4h 56m, 483.2k tokens, all checks green](assets/wave-run-output.png)

*A real `/wave-orchestrator:wave-start` run end-to-end, recorded on 0.2.x: 17 phases dispatched through dedicated sub-agents, TDD-RED → GREEN → visual gates → cleanup → checkpoint. Unattended.*

The defaults of "vibe-coding" optimise for *time-to-first-demo*. This plugin optimises for *time-to-shippable*.

---

## Table of contents

- [How is this different?](#how-is-this-different)
- [Why this exists](#why-this-exists)
- [Prerequisites](#prerequisites)
- [Install](#install)
- [Quickstart — your first wave](#quickstart--your-first-wave)
- [What you get](#what-you-get)
- [Hook enforcement (v0.2.0)](#hook-enforcement-v020)
- [The 10 invariants](#the-10-invariants-verbatim-from-v1-preserved-in-v2)
- [The 5 hard-won rules](#the-5-hard-won-rules-the-demo-skills-add-on-top)
- [Repository structure](#repository-structure)
- [Community](#community)
- [Listed on](#listed-on)
- [Used in production by](#used-in-production-by)
- [Talks & writing](#talks--writing)
- [Status](#status)
- [Contributing](#contributing)
- [License](#license)

---

## How is this different?

|                              | wave-orchestrator            | Superpowers              | Vanilla host CLI    |
|------------------------------|------------------------------|--------------------------|---------------------|
| Workflow philosophy          | Evidence-first verification  | Brainstorm → plan → execute | One-shot prompts |
| Phases per feature           | 31 rows: 18 always, 13 conditional | 7 stages           | None                |
| TDD enforcement              | Hooks gate RED → GREEN order and evidence-file markers | Recommended              | None                |
| Visual verification gates    | ✅ Computed-style assertions | ❌                       | ❌                  |
| Sub-agent isolation          | ✅ Per-phase, lean context   | ✅                       | ❌                  |
| Auto-compact recovery        | ✅ Checkpoint resume          | ❌                       | ❌                  |
| Best for                     | Production codebases where bugs cost money | Greenfield features, creative flow | Prototypes |

Both `wave-orchestrator` and Superpowers are serious frameworks built by people shipping real code with the host CLI. They optimise for different problems. If you're brainstorming a new product feature, Superpowers' creative flow is excellent. If you're shipping into a production codebase where "the agent said it's done" is not acceptable evidence, this plugin is for you.

## Why this exists

Most single-agent workflows are one-shot: type a prompt, get a diff, ship it. That works for prototypes. It produces piles of fake-done features in production codebases — features whose tests pass but whose pages render blank, whose configs validate but whose runtime never reads them, whose `data-theme="dark"` attribute gets set on `<html>` while the screenshot stays light.

Wave-based execution treats the host CLI as an **orchestration layer**, not an autocomplete. Every phase of shipping a feature gets its own dedicated sub-agent with lean context — and the orchestrator gates each hand-off on real evidence (live stack screenshots, computed-style assertions, true end-to-end runs), not on "build clean".

This plugin packages that workflow.

## Prerequisites

- **The host CLI** installed and authenticated. See its official documentation.
- A project to run waves against (any language / stack).
- For hook enforcement: Bash, Git, `jq`, `flock`, `realpath` and standard shell utilities.
  Missing hook prerequisites warn and allow; install them for the gates to operate.
- For UI waves: a browser-driving setup such as Playwright. The framework's TEET phase uses Playwright via the official MCP.
- Optional but recommended: the [CodeRabbit plugin](https://www.coderabbit.ai/) if you want the `[CR]` Code Review gate at Phase 3.5.
- Optional: Python 3.8 or later, for the checker of the lessons catalogue (`framework/lessons/check.py`). Looking up and recording lessons works without it.

## Install

Inside the host CLI (2.1.275 or later), install from the marketplace in one step:

```text
/plugin install wave-orchestrator --marketplace Harshvardhan86/claude-wave-plugin
```

On an older version, add the marketplace first and then install:

```text
/plugin marketplace add Harshvardhan86/claude-wave-plugin
/plugin install wave-orchestrator@wave-orchestrator
```

After installation you should see two new slash commands available:

- `/wave-orchestrator:wave-start`
- `/wave-orchestrator:wave-checkpoint`

…and seven skills registered: `wave-orchestrator`, `benefit-contract`, `ac-writer`, `design-reviewer`, `red-tests`, `green-impl`, `teet-verify`.

### Command names

Claude Code lists plugin commands under the plugin's name, so type `/wave-orchestrator:wave-start` and `/wave-orchestrator:wave-checkpoint`.
Typing the bare `/wave-start` does not run the command.
If you already installed the plugin, you don't need to do anything else: use the prefixed form in your existing setup.

## Quickstart — your first wave

In any project you want to ship a feature in:

```bash
/wave-orchestrator:wave-start --demo "make the save button show a loading spinner"
```

What you'll see:

1. The orchestrator dispatches the **AC** sub-agent. `.wave/ac.md` lands with brutal, testable criteria.
2. **DR** sub-agent audits your design system's installed dist files, writes a per-route mockup, defines computed-style visual ACs. Any design-system gap becomes an OPEN item that pauses the wave.
3. **RED** writes failing tests against those ACs and prints the failure output. *That's the point.*
4. **GREEN** writes the minimum code, starts the live stack, runs the full test suite, takes a Playwright screenshot.
5. **Visual approval gate.** The orchestrator stops, shows you the screenshot, asks you to confirm before proceeding.
6. **TEET** runs cross-system computed-style assertions and produces the final verdict.

If the agent says "done" without showing you a screenshot, refuse the hand-off — that's the failure mode the plugin exists to prevent.

Once you've shipped two or three waves with `--demo` successfully, drop the flag:

```bash
/wave-orchestrator:wave-start "let users save a search"
```

This invokes the canonical pipeline: 31 phase rows, 18 of which run in every full wave and 13 of which depend on what the wave is — `[UIA]` and `[ES]` on a wave that introduces new vocabulary, `[BEN]` and `[BEN-CLOSE]` on a wave that changes existing behaviour, `[DR]` on a wave that does either, `[CR]` when the code-review gate is opted in, and each `[BF-*]` row when the scan before it found something. Benefit contract, user-intent criteria, Brutal AC, Empty-State Scan, Silent Error Analysis, Brutal SEA, Dependency Audit, Output Alignment, Brutalised E2E, benefit verdict, version bump, commit, cleanup, checkpoint, dashboard — all dispatched as separate Agents with proper model-tier routing.

Before that first dispatch the command asks whether the wave introduces new vocabulary and whether it changes existing behaviour. Both answers are required: they decide four of the conditional rows, and an unanswered scope flag is never read as "no".

If context fills before completion, `/wave-orchestrator:wave-checkpoint` writes resume state to `.wave/checkpoints/`. A fresh session reads that file and goes on from there; a part that was not filled in says so in the file.

## What you get

### The full v2 framework (`framework/`)

This plugin **vendors the complete Wave Execution Framework v2** — refined over months of production engineering work where bugs cost real money. A table of 31 phase rows: 18 run in every full wave, 7 are the `[BF-*]` fix rows that run only when the scan before them reported findings, and 6 depend on the wave's scope — `[UIA]` at 0.5 and `[ES]` at 4.2 (new vocabulary), `[BEN]` at 0.8 and `[BEN-CLOSE]` at 12.5 (changed behaviour), `[DR]` Design Review at 1.5 (UI **or** changed behaviour) and `[CR]` Code Review at 3.5 (optional, opt-in). Maximum surface per wave: 31 phases; the smallest full wave runs 18. Model-routed across three tiers (advisor, executor, mechanical), with hook-enforced invariants and worktree isolation for writing dispatches.

### The lessons catalogue (`framework/lessons/`)

The catalogue is a set of field lessons for the agent that does the work: one file per topic, and in each entry a trigger the reader can see, a check to make and the reason for it. An agent reads only the entries whose trigger matches its work.

The guidance tells the orchestrator to put fixed lines into the briefs that name the files to search or the entries to read; in a demo wave the phase skill names its topic too. The project lessons file is `.wave/lessons.md`, or `docs/wave-lessons.md` in a project that shares it. No hook checks that an agent looked: the scorecard shows which finished rows that write a file have no lessons block.

Every wave keeps a copy of the catalogue, about 0.6 MB, in `.wave/lesson-catalogue/`. The copy is written again at every start, so never write into it: a project's own lessons go into the project lessons file. [CONTRIBUTING.md](https://github.com/Harshvardhan86/claude-wave-plugin/blob/main/CONTRIBUTING.md) says how to propose a lesson for the catalogue.

### Demo on-ramps (`skills/`)

For first-time users, small features, and live-demo segments, the plugin ships **six polished entry skills** plus the orchestrator:

| Skill | Phase | Owns |
| --- | --- | --- |
| `wave-orchestrator` | Router | Full/demo dispatch and hand-off gates; solo mode for direct tasks |
| `benefit-contract` | 0.8 Benefit Contract | The one-sentence Benefit AC, the authority census, the integration count |
| `ac-writer` | 1. Acceptance Criteria | Brutal, testable ACs grounded in real visual vocabulary, each with its data-state matrix |
| `design-reviewer` | UI **or** behaviour change: pre-RED gate (matches Phase 1.5) | Component API audit, per-route mockup, visual ACs |
| `red-tests` | RED | Failing tests *first*, prove they fail before any code is written |
| `green-impl` | GREEN | Minimum implementation, verify-before-scan: live stack + tests + screenshot |
| `teet-verify` | TEET | True end-to-end with computed-style assertions, not `toBeVisible()` lies |

These run as `/wave-orchestrator:wave-start --demo "<feature>"`. The recommended starting point.

### Commands (`commands/`)

- `/wave-orchestrator:wave-start <feature>` — runs the full v2 pipeline (31 rows; 18 always, 13 conditional)
- `/wave-orchestrator:wave-start --demo <feature>` — runs the trimmed 5-phase entry subset
- `/wave-orchestrator:wave-start --solo <feature>` — runs a direct task with explicit models, commit guard,
  PreCompact checkpoint and token ledger
- `/wave-orchestrator:wave-checkpoint` — saves wave state to disk so an auto-compact (or laptop battery dying) doesn't kill the run

## Hook enforcement (v0.2.0)

An active wave now has executable gates: phase order, valid phase/role/model,
hand-off artifacts and markers, scope answers, design-review resolutions, UI
screenshot approval and bug-fix strategy approval. Hooks keep the full/demo
orchestrator focused on dispatch by gating tracked source edits, source reads,
recognised build/test commands, nested dispatches and forks. Third phase/role
rounds and output-token budget overruns require recorded approval. With present
models, an approval for a budget overrun is the usual case, not an exception.

Every main-session full/demo `Agent` dispatch starts its `description` with:

```text
[W:<wave> P:<PHASE> R:<lead|executor|reviewer|scanner|writer>]
```

For example: `[W:1 P:TDE-GREEN R:executor] implement AC-3`. The tag is
case-sensitive, begins at byte 0 and has exactly one space between fields. The
first line of `prompt` is accepted as a fallback. Name `model` explicitly;
full/demo routing requires at least the tier in `hooks/phases.tsv`.

- **Full** applies the full phase table and all process gates. DR runs for UI
  **or behaviour-changing** waves; CR is conditional on its scope flag.
- **Demo** applies the same rules to `AC`, `DR`, `TDE-RED`, `TDE-GREEN`, `TEET`.
  Skipped conditional or out-of-mode rows are looked through transitively so
  unfinished applicable predecessors cannot be bypassed.
- **Solo** (`/wave-orchestrator:wave-start --solo`) keeps only the explicit-model rule, commit
  guard, PreCompact checkpoint, ledger and W-LEFTOVER inventory. No tag, prompt caps, phase order,
  tiers, orchestrator-only rules, rounds or budgets are enforced.

`/wave-orchestrator:wave-start` creates `.wave/state.json` before dispatch and records full/demo
scope answers with `scripts/wave-set.sh`. The state defaults to `enforce: "block"`.
**Escape hatch:** use `--enforce warn` when invoking `scripts/wave-init.sh`, or
set `enforce` to `warn` in the active `.wave/state.json`. Event-hook denials become
warnings with the same rule id and remedy. `wave-set.sh` changes scope flags only.
Close the wave with `scripts/wave-close.sh` when finished. With no active state,
plugin event hooks are silent; unreadable inputs and missing prerequisites warn
and allow.

Approvals, reports and checkpoints live under `.wave/`, excluded locally through
`.git/info/exclude`. Approval files record the user's decision; they are not
signatures or durable audit history. The commit guard checks staged planning
paths and message hygiene; `.wave/approvals/commit-doc.md` permits an intentional
planning-document exception. `wave-init.sh` also installs a Git `commit-msg`
guard when one is absent. That separate message guard remains active after a
wave closes and does not consult `enforce`.

The append-only `.wave/ledger.jsonl` records requested/resolved models and
input/output/cache tokens per agent, including failed hand-offs.
`scripts/wave-scorecard.sh` writes `.wave/scorecard.md` with spend, budget ratios,
rework, GREEN output per changed line and a `## Lessons` section: which done rows
with a lessons topic and a file hold a lessons block of this wave, the misses
recorded, and the checker's result for the project lessons file. Model downgrades warn and are recorded. Long prompts
warn; copying ≥4,000 characters from a `.wave/` file into a prompt is denied
(the copy of the catalogue is not searched).
Pass a report path and return a summary under 2,000 characters.

v0.2.1 adds these enforced contracts:

- **W-BGWAIT:** full/demo subagents must finish background Bash tasks; block once, then fail only after a prior background-wait latch; warn mode records orphans immediately.
- **W-POLL:** full/demo Bash denies lexical unbounded waits and bare sleeps over 300 seconds; inspect the `-c` argument of bash/sh/dash/ksh/zsh recursively through depth 3, strip other quoted spans, and gate Monitor by identity only — a subagent's Monitor call is denied, its command is never inspected, and the main session may Monitor.
- **W-LEFTOVER:** closing SubagentStop and still-active completion Stop inventory remaining work into checkpoint/scorecard and warn at most once per wave; a leftover close prints W-LEFTOVER instead of the W-SCORECARD pointer, which the leftover warning itself carries; later Stops refresh the inventory without repeating the warning. PreCompact inventories separately and warns on watcher evidence or scan failure; print spared pids, never kill, and preserve wave lifetime (solo included).

v0.3.0 adds these enforced contracts:

- **Five conditional phase rows.** `[UIA]` user-intent criteria (0.5) and `[ES]`
  empty-state scan (4.2) run when the wave introduces new vocabulary; `[BEN]` the
  benefit contract (0.8) runs when it changes existing behaviour; `[BF-ES]` (4.3)
  runs when `[ES]` found something; `[BEN-CLOSE]` the benefit verdict (12.5) runs
  when `[BEN]` ran. All five are full-mode only; demo keeps its five phases.
- **Two scope answers before the first dispatch.** A full-mode wave answers
  `vocabulary` and `behaviour-change` before anything is dispatched, because
  `[AC]` now follows `[UIA]` and `[BEN]`. `ui` and `cr` may still wait until
  `[TDE-RED]`. An unanswered flag is never read as `false`.
- **A wave closes when it is complete,** not when its dashboard runs: every
  `when=phase` row of the mode is done, or skipped by mode or by a condition
  answered false. An unanswered condition, a done scan whose findings file is
  missing or cannot be measured, and a failed, artifact-missing or redo row are
  not settled. `anytime` rows never count, and only a `when=phase` row's stop
  triggers the close, so an `AD` stop never closes a wave. Full mode closes on
  `VB`, `COMMIT`, `CL` and `CCP`; demo on `TEET`.
- **One close-time announcement.** The closing SubagentStop announces only after
  it reads the state back as closed: `W-LEFTOVER` when leftovers were found and
  not warned before (it names the scorecard), then `W-UNDELIVERED` when the
  verdict calls for it, then `W-SCORECARD` unless `W-LEFTOVER` already pointed
  there. A verdict never goes out without a pointer in the same call, and each
  warning fires at most once per wave. A close that fails gets `W-STATE` alone,
  marks nothing, and the next closing stop retries.
- **A Stop never closes a wave.** In full and demo mode a Stop on a wave that is
  complete but still active refreshes the leftover inventory and prints only
  `W-STATE` naming `scripts/wave-close.sh`, on every Stop until the wave is
  closed. Solo has no close: a non-empty ledger still gets the once-per-wave
  pointer.
- **W-UNDELIVERED:** the close records a delivery verdict — `delivered`,
  `undelivered`, `unverified` or `not-applicable` — read from `.wave/ben-close.md`,
  and warns once for the two that are not a pass. It is `not-applicable` in solo
  and in demo, where `[BEN]` does not run. The verdict never blocks the close;
  `scripts/wave-scorecard.sh` prints it under `## Delivery`. A hard block would
  only invite weakening the Benefit AC to get out of it.
- **`wave-close.sh` decides under the lock.** It re-reads the state under the
  wave lock and closes only the active wave it first saw; the bare form exits 1
  when the wave changed or closed while it waited.
- **One attribution-trailer pattern.** The commit guard and the installed
  `commit-msg` hook read the same `WV_TRAILER_ERE` from `scripts/hooks/lib.sh`,
  so both refuse the same five trailer forms.

PreCompact now writes `.wave/checkpoints/<ts>-precompact.md` automatically;
`/wave-orchestrator:wave-checkpoint` is the manual form. The checkpoint is enforced, the stop is
advised: the host CLI cannot block compaction through this hook. Start a fresh
terminal from the recorded resume instructions.

These gates check evidence files and markers, not the truth of test results.
Reviewers still verify the evidence. A Bash source write is outside the edit
guard; the build/test filter does not interpret shell indirection or aliases.
Main-session edit/read/build restrictions do not apply inside worktree
subagents, where the commit guard still inspects the worktree's index.

The plugin auto-loads `hooks/hooks.json`; **do not add `hooks` to the plugin
manifest**, because duplicate registration can drop all hooks. See the
[hook reference](framework/references/11-hooks-and-automation.md) for wiring,
stdin fields, every rule id and remedy, approval paths, load verification and rollback.

Release gates, from the repository root:

```bash
bash tests/run.sh
bash tests/run.sh --coverage
WV_PINNED_NOW=2026-11-01T00:00:00Z bash tests/run.sh --coverage
bash tests/clean-clone-check.sh
bash tests/tools/mutants-all.sh
bash tests/tools/reason-corpus.sh
bash tests/e2e.sh
```

The first runs the cases; `--coverage` also fails missing positive/negative rule
controls. The **pinned-clock run** is the time-bomb gate: every case reads the clock
through one injectable source (`WV_NOW`, pinned once per run by
`tests/lib/assert.sh`), so moving that pin to any instant must leave the suite green.
It must be run at a pin far past the fixtures' own timestamps — a wall-clock-dependent
case reds there and nowhere else, months before the calendar would find it, with no
commit to blame. The clean-clone check covers the committed tree. `mutants-all.sh` runs
every mutation driver under `tests/tools/` — one per hook script plus the 93
phase-table tier cells — and fails on any surviving mutant or failed restore; a
green suite over a rule no mutant can break has proved nothing about that rule.
`reason-corpus.sh` drives every rule id in `hooks/reasons.tsv` to its positive
case and checks the reason a user actually reads: one rule token, a remedy, a
length bound, no unrendered placeholder, and template arity matching every call
site. The end-to-end gate verifies an actual plugin load and headless wave; it
reports a skip when `claude` is unavailable. A filtered pass, skipped live test or
successful manifest validation alone is not a release gate.

## The 10 invariants (verbatim from v1, preserved in v2)

1. Lean context per unit — no "just in case" dumps.
2. Strict TDD — tests first, watch them fail, then implement.
3. Strict build order — build → app startup → tests.
4. Never assume on bugs — present **options**, user decides.
5. Save learnings globally after every bug fix (no duplicates, enhance existing).
6. Planning docs never committed to the code repo.
7. Auto-compact = STOP. Fresh terminal. Resume from checkpoint.
8. No team self-declares success — internal reviewer signs off first.
9. No hanging the system — teams must not deadlock or block indefinitely.
10. The orchestrator is the single throat to choke — all decisions and user interactions flow through it.

For where the learnings of invariant 5 go, see section "Lessons" of the pipeline reference.

Invariant 6 is hook-enforced in v0.2.0. Invariant 7’s checkpoint is enforced;
its fresh-terminal stop is advised because PreCompact cannot block compaction. See [`framework/references/11-hooks-and-automation.md`](https://github.com/Harshvardhan86/claude-wave-plugin/blob/main/framework/references/11-hooks-and-automation.md).

## The 5 hard-won rules the demo skills add on top

These complement the invariants for UI work specifically:

1. **Verify before scan.** Never run BC/SEA/BSEA scanners on un-verified GREEN. Live stack + full test suite + screenshot first; *then* scan.
2. **Visual effect over DOM presence.** `toBeVisible()` returns true for a 0×0 element. Assert `getComputedStyle().backgroundColor`, `boundingBox` dimensions, and effective CSS bytes.
3. **Visual vocabulary grounding.** Never invent a color or token the app doesn't already render. Audit compiled CSS, not theoretical class names.
4. **Never implement without wiring.** Trace config → runner → handler end-to-end. A "catalog without dispatch" is a lie.
5. **Permissions once, upfront.** Ask for all permissions in a single consolidated request at session start. Never again.

Each rule prevents a failure seen in real work.

## Repository structure

```
wave-orchestrator/
├── .claude-plugin/
│   ├── plugin.json                              # plugin manifest (no hooks field)
│   └── marketplace.json                         # marketplace listing
├── README.md                                    # you are here
├── LICENSE                                      # MIT
├── CHANGELOG.md                                 # release history
├── CONTRIBUTING.md                              # PR / issue norms
├── .gitignore
│
├── docs/
│   ├── design/                                  # implementation contracts
│   └── releases/                                # per-release notes
│
├── framework/                                   # full Wave Execution Framework v2
│   ├── SKILL.md                                 # canonical pipeline + 10 invariants
│   ├── references/                              # 12 load-on-demand reference docs
│   │   ├── 01-architecture.md
│   │   ├── 02-standing-teams.md
│   │   ├── 03-wave-pipeline.md
│   │   ├── 04-meta-orchestration.md
│   │   ├── 05-language-binding-rules.md
│   │   ├── 06-team-quick-reference.md
│   │   ├── 07-invariant-rules.md
│   │   ├── 08-worktree-strategy.md
│   │   ├── 09-platform-deltas.md
│   │   ├── 10-model-routing.md
│   │   ├── 11-hooks-and-automation.md
│   │   └── 12-mcp-and-plugins.md
│   └── lessons/                                 # lessons catalogue
│       ├── README.md                            # how to add, change or retire a lesson
│       ├── topics/                              # one file per topic
│       ├── topics.tsv                           # the question that selects each topic
│       ├── retired.tsv                          # where a retired id leads
│       ├── project-lessons-template.md          # format of a project's own lessons file
│       └── check.py                             # checker (Python, optional)
│
├── skills/                                      # demo on-ramps + orchestrator
│   ├── wave-orchestrator/SKILL.md
│   ├── benefit-contract/SKILL.md
│   ├── ac-writer/SKILL.md
│   ├── design-reviewer/SKILL.md
│   ├── red-tests/SKILL.md
│   ├── green-impl/SKILL.md
│   └── teet-verify/SKILL.md
│
├── commands/
│   ├── wave-start.md                            # /wave-orchestrator:wave-start [--demo|--solo] "<feature>"
│   └── wave-checkpoint.md                       # /wave-orchestrator:wave-checkpoint
│
├── hooks/                                       # auto-loaded wiring + rule data
│   ├── hooks.json                              # events, matchers, command timeouts
│   ├── phases.tsv                              # order, tiers, artifacts, markers
│   ├── models.tsv
│   ├── roles.tsv
│   ├── budgets.tsv
│   ├── planning-paths.tsv
│   ├── orchestrator-writable.tsv
│   ├── reasons.tsv                             # rule ids, precedence, remedies
│   └── released/                               # commit-message hook as 0.2.1 installed it, kept to recognise it
│
├── scripts/
│   ├── hooks/                                  # 13 event scripts + shared lib.sh
│   ├── wave-init.sh                            # state, local exclude, commit-msg guard
│   ├── wave-set.sh                             # scope answers
│   ├── wave-close.sh                           # wave lifetime
│   ├── wave-checkpoint.sh                      # writes the checkpoint file
│   ├── wave-scorecard.sh                       # ledger report
│   └── qr.html                                 # parametric QR-code generator
│
└── tests/
    ├── run.sh                                  # cases; --coverage release gate
    ├── clean-clone-check.sh                     # committed-tree verification
    ├── e2e.sh                                   # plugin load + live headless checks
    ├── cases/                                  # JSON fixtures and shell cases
    ├── fixtures/                               # payloads, state and transcripts
    ├── golden/                                 # independent phase/tier and budget data
    ├── generated/                              # word list of the lessons catalogue
    ├── lib/                                    # harness assertions
    └── tools/mutants-*.sh                       # focused mutation drivers
```

## Community

- **X / Twitter:** [@Anim1986](https://x.com/Anim1986) — DM open for questions, suggestions, war stories
- **Issues & ideas:** Open an issue with the `.wave/<phase>.md` excerpt that surfaced the question
- **Discussions:** [GitHub Discussions](https://github.com/Harshvardhan86/claude-wave-plugin/discussions) for design questions and patterns

## Listed on

- [Flowy](https://www.flowy.sh/listings/harshvardhan86-claude-wave-plugin) — plugin directory entry listing skills, commands, and repo
- [Vibed Lab Plugins](https://plugins.vibed-lab.com/plugin/harshvardhan86-claude-wave-plugin) — curated plugin directory
- [MCP Market](https://mcpmarket.com/tools/skills/wave-orchestrator) — lists all seven skills individually, e.g. ac-writer as "Brutal Acceptance Criteria Writer"
- [Skills Directory](https://www.skillsdirectory.com/skills?author=Harshvardhan86) — all seven skills listed with `npx skills add` install commands
- [SkillsMP](https://skillsmp.com/creators/harshvardhan86) — creator page listing the plugin's seven skills
- [Code Insights](https://zhoux77899.github.io/claude-code-insights/) — daily-updated tracker of active plugin repositories
- [Agensi](https://www.agensi.io/skills/claude-wave-plugin-evidence-first-engineering-waves) — free listing of the full plugin: seven skills, both commands and the hooks

## Used in production by

This plugin is in early public release. If you're using this plugin in a real engineering org, [open an issue](https://github.com/Harshvardhan86/claude-wave-plugin/issues/new) or DM [@Anim1986](https://x.com/Anim1986) — I'll add your team here and would love to hear what's working, what's not, and what's missing.

## Talks & writing

- 🎤 **[Beyond Vibe Coding — Delhi NCR builders meetup, May 2026](https://www.linkedin.com/posts/harshvardhan-chouhan_claude-delhi-event-recap-ugcPost-7459117381680881664-tJ1q)** — the talk that introduced this framework. Recap with photos and the core thesis.
- ✍️ **[The Two Birthday Cakes: Why 483,000 Tokens Is the Cheap Part of Shipping to Production](https://www.linkedin.com/pulse/two-birthday-cakes-why-483000-tokens-cheap-part-shipping-chouhan-mpk8c)** — the token-cost question, answered as a bedtime story.

## Status

**v0.4.0** — a catalogue of lessons for the agents of a wave, and a new wave that
no longer inherits the approvals or the token count of the one before it. v0.3.1
added checks to the phases where they are cheapest; v0.3.0 added
the benefit contract and the wave-complete close. See the contract and declared bounds above.
Issues and PRs are welcome.

## Contributing

See [CONTRIBUTING.md](https://github.com/Harshvardhan86/claude-wave-plugin/blob/main/CONTRIBUTING.md). Short version:

- Bug reports and rule clarifications: open an issue with the `.wave/<phase>.md` excerpt that surfaced the problem
- New rules to the framework: state the general problem they prevent
- Skill changes: include a before/after showing the new guidance in action

## Author

**Harshvardhan Singh Chouhan**

- X: [@Anim1986](https://x.com/Anim1986)
- LinkedIn: [harshvardhan-chouhan](https://www.linkedin.com/in/harshvardhan-chouhan)
- Email: harshvardhanc.1986@gmail.com / proharsh@gmail.com

## License

[MIT](https://github.com/Harshvardhan86/claude-wave-plugin/blob/main/LICENSE) — fork it, ship it, mutate it.
