---
name: teet-verify
description: Use only after the user approves the GREEN screenshot. Runs True End-to-End Testing across backend, frontend, DB and external services with computed-style and boundingBox assertions.
---

# TEET — True End-to-End Testing

TEET is the final phase. It is the **independent re-verification** of the wave: a fresh agent (you) runs the full app stack and asserts every AC with the strictest possible evidence — computed styles, bounding boxes, real network calls, real persistence.

## Why this is its own phase

GREEN's job is to make tests pass. TEET's job is to **distrust GREEN** and re-verify against the original AC. The same agent that wrote the implementation cannot reliably grade it. Lean, dedicated context per phase is the rule.

## Pre-condition

The orchestrator only invokes you **after the user typed approval of the GREEN screenshot.** If you're invoked without that, refuse and tell the orchestrator to gate.

## Inputs

- `.wave/ac.md`
- `.wave/dr.md`
- `.wave/green.md`
- `.wave/screenshots/green-*.png`

**Lessons.** Follow the `Lessons` line of your brief. If there is none, use the `.wave/` folder that holds `state.json`: search `.wave/lesson-catalogue/topics/e2e-run.md` and the project lessons file (its path is on the third line of `.wave/lessons-brief.md`; if there is no `.wave/lessons-brief.md`, it is `.wave/lessons.md`), for lines that start with `### `, and read only the entries whose trigger matches. Read at most 8 catalogue entries, `must` first, and every matching entry of the project lessons file; `unread` is the number of matching catalogue entries beyond 8. If the project lessons file does not exist, go on without it; do not create it. If the topic file does not exist, this wave has no catalogue lessons. Add the matching checks to the walk. Unless you only return text, write the block `LESSONS: wave=<id> topics=<names> applied=<ids> set-aside=<ids> unread=<n>`, with the wave id of `.wave/state.json`, and one line of at most ten words per id in `.wave/teet.md`.

In a demo wave, record each miss in the project lessons file. A miss is a confirmed defect that the wave's own failing-first tests did not catch. Give each miss one answer: a new or an extended entry, `covered by <L-id>` when a catalogue lesson already says it, with one line under "Covered by the catalogue" in that file, or `single` with a reason. Write each `single` answer with its reason into `.wave/teet.md`. If the project lessons file does not exist when a miss is recorded, create it from the template named in `.wave/lessons-brief.md`; its header holds the format. With `template: none`, create it with the first line `# Project lessons` and the second line `Next id: P-0001`; each entry has a heading `### P-<4 digits> <must|should> <trigger>` and the five lines `- Check:`, `- Why:`, `- Siblings:`, `- Seen:` and `- Guard:`, in this order. An empty file counts as one that does not exist, and without the brief file `template: none` applies. Describe the kind of defect as far as it is known. Then write `MISSES: total=<n> new=<n> known=<n> covered=<n> single=<n>` in `.wave/teet.md`. `known` counts extended entries, and the last four add up to the first.

## Procedure

### 1. Bring up the entire stack

- Frontend, backend, DB, queues, external service emulators if used
- Use the project's documented startup procedure (do not invent one)
- Wait until every service reports healthy

### 2. Walk every route, click every interactive element

For multi-step flows (wizards, onboarding, dashboards):

- Click through the *entire* flow end-to-end with Playwright
- Take a screenshot at every step, save to `.wave/screenshots/teet-step-N-<route>.png`
- Verify the final state is fully correct, not just "mostly done"
- **Reload the page mid-flow** — does state persist correctly?
- Click every button, link, toggle and verify its observable effect

### 3. Computed-style and boundingBox assertions

For every visual AC from DR:

- Assert with `getComputedStyle()` not `toBeVisible()`
- Assert with `boundingBox()` for sizes and positions
- Compute total effective CSS bytes for the route — if below a project-set threshold, flag (the page is unstyled)
- Compare each route screenshot against a known-good reference if one exists (e.g., the previous successful wave's screenshot)

### 4. Cross-system assertions

For ACs that span systems (e.g., "toggle dark mode → persisted in DB → visible after fresh login"):

- Drive the action through the UI
- Verify the side effect via direct DB query / API call / log inspection
- Log evidence in `.wave/teet.md`

### 5. Negative cases

For each AC's "rejects" clause, attempt the failure scenario and prove it does fail:

- Disable the toggle while persistence is in flight — does the optimistic state revert correctly?
- Rapid-fire-click — no double-fire?
- Keyboard-only navigation — fully operable?

### 6. Diff vs original AC

Read `.wave/ac.md`. For each AC, mark in `.wave/teet.md`:
- ✅ verified, with evidence reference (screenshot path / log line / DB query result)
- ⚠️ partial, with what's missing
- ❌ failed, with screenshot of the failure

### 7. Run discipline

**Long test runs are scarce.** Before a run longer than about ten minutes, run the quick checks first and confirm that the machine is idle, the disk has room and every download the run needs still works. If the long run fails, let it finish and report every failure together, so that they are fixed in one round. If the code under test changes while it runs, stop it and count what it did not reach as unproven.

**When an existing test fails.** Report whether it is a regression, an outdated test or an unstable environment, with the evidence. Do not fix it in this phase: the user decides, and in a full wave the bug-fix phase makes the change.

**Real inputs.** Take at least half of the end-to-end inputs from real data, with personal details removed. If there is no real data yet, say so in `.wave/teet.md`.

**Look at the evidence.** Open every screenshot, and every video the run recorded, before you report a result.

### 8. Output

Write `.wave/teet.md`:

```markdown
# TEET Report — <feature>

## Stack health
<services up, response times, etc.>

## AC-by-AC verification
- AC-1: ✅ — see screenshots/teet-step-1-settings.png + getComputedStyle assertion log
- AC-2: ⚠️ — persistence works but takes 800ms (AC said <500ms)
- AC-3: ❌ — keyboard navigation skips the toggle; see screenshots/teet-keyboard-fail.png

## Evidence
- Screenshots: <list>
- DB queries run: <list>
- Network requests captured: <list>

## Recommendation
- PASS / PARTIAL PASS / FAIL
```

Return to orchestrator with this verdict. The orchestrator escalates any ⚠️ or ❌ to the user as a P0 — not "minor", not "follow-up".

## Hard rules

- **All bugs are P0.** A ⚠️ is a bug. There is no "we'll get to it later".
- **No `toBeVisible()`-only assertions.** Always pair with computed-style or boundingBox.
- **No mock infrastructure for TEET.** Real services, real DB, real network.
- **Visual baselines must be user-approved before commit.** If you create a new golden screenshot, surface it for user approval — don't lock a broken state in as the reference.

## Anti-patterns

- Re-running GREEN's tests and calling that "TEET" — TEET writes new assertions
- Inferring success from log absence ("no errors logged, must be working")
- Skipping the reload-mid-flow check because "state persistence isn't part of this AC" — it always is
- Reporting PASS with any ⚠️ unaddressed
