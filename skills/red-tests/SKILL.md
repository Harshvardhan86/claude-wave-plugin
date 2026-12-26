---
name: red-tests
description: Use after DR and before any production code is written. Writes failing tests that encode the AC and DR visual assertions, then proves they fail by running them. RED phase of TDD, strict.
---

# RED Tests

You write **tests first, watch them fail, then hand off**. No production code. No exceptions. The point of RED is to prove the test will catch the failure before any implementation rationalises around it.

## Why this skill exists

When implementation and tests are written together, the agent silently shapes the test to match what was easy to build. The feature ends with passing tests and broken behaviour. RED breaks that loop: you commit to the failure mode *before* knowing the implementation.

## Inputs

- `.wave/ac.md`
- `.wave/dr.md` (especially the visual ACs section and the censuses)

**Lessons.** Follow the `Lessons` line of your brief. If there is none, use the `.wave/` folder that holds `state.json`: search `.wave/lesson-catalogue/topics/red-tests.md` and the project lessons file (its path is on the third line of `.wave/lessons-brief.md`; if there is no `.wave/lessons-brief.md`, it is `.wave/lessons.md`), for lines that start with `### `, and read only the entries whose trigger matches. Read at most 8 catalogue entries, `must` first, and every matching entry of the project lessons file; `unread` is the number of matching catalogue entries beyond 8. If the project lessons file does not exist, go on without it; do not create it. If the topic file does not exist, this wave has no catalogue lessons. Each matching check that a test can express becomes a failing test. Unless you only return text, write the block `LESSONS: wave=<id> topics=<names> applied=<ids> set-aside=<ids> unread=<n>`, with the wave id of `.wave/state.json`, and one line of at most ten words per id in `.wave/red.md`.

## Procedure

### 1. Map ACs to tests

For each AC, write at least one test. For visual ACs from DR, the test must use:

- **`getComputedStyle()`** for color, font, spacing, border, transform values
- **`boundingBox()`** for size and position assertions
- **Real browser** (Playwright preferred) — not jsdom, not happy-dom — for any visual claim
- **Effective CSS bytes** comparison if the AC includes "the page is styled"

### 2. Banned assertion patterns (when used alone)

These pass on broken UIs and are forbidden as the *only* assertion in a visual test:

- `toBeVisible()` — passes on 0×0 elements
- `customElements.get(X) !== undefined` — registration ≠ rendering
- `not.toBeEmpty()` — passes with whitespace
- `getAttribute('data-theme') === 'dark'` — attribute set ≠ visible dark UI
- `toHaveCount(n)` on children without asserting their styles

Each must be paired with a computed-style or bounding-box check.

### 3. Write the tests

Place tests where the project conventions dictate (`tests/`, `e2e/`, `__tests__/`, `*.spec.ts`). If there is no test infra, set it up minimally — Playwright + a single config — and document the choice in `.wave/red.md`.

For non-UI ACs (API responses, persistence), use the project's existing test runner. Same rule: assertion must encode the AC, not the implementation.

### 4. Census, clean-up and detached processes

**Superseded-test census.** Use the list in `.wave/dr.md`. RED rewrites those tests together with the new ones and keeps the property each one protects. Add any test found later to the list.

**Rule-copy census.** Use the list in `.wave/dr.md`. RED tests all copies with one shared table of inputs, including every value the interface fills in.

**Clean up what a test creates.** A test that creates a named object on a shared service removes it whether it passes, fails or times out. Where the service supports it, the object also expires by itself.

**Detached processes.** A test that starts a process which can outlive it records the process id at once, gives it a time limit and stops it in its own clean-up. The code under test is never the only thing that stops it. After the RED run, confirm that none is left.

### 5. Prove they fail

Run the test suite. The new and rewritten tests **must fail** on their new assertions. Capture the failure output.

If a new test passes accidentally:
- The implementation already exists somewhere (great — strengthen the test until it fails meaningfully)
- Or the test is asserting a tautology (rewrite — your test is broken)

### 6. Document the RED state

Write `.wave/red.md` with:
- List of new test files
- For each test: AC reference, assertion type, **terminal output of the failure** (paste it)
- Test runner command for GREEN to use later

### 7. Hand off

Return to orchestrator with:
- Path to `.wave/red.md`
- Count of new tests
- Confirmation: "RED verified — N tests failing as expected."

If any new test passes at this stage, you do not hand off until you understand why and either delete the test or rewrite it.

## Anti-patterns

- Writing tests that assert what the code *does* (tautology) instead of what the AC *demands*
- Using mocks at the boundary the AC cares about. If the AC is about a real DB write, the test hits a real DB.
- Skipping RED because "I can see the code passes". You can't. Run the tests.
- Treating type errors or compile errors as "the test failed". Tests fail when they execute and the assertion is rejected — not when the runner can't start.
- Asserting on framework internals that may change (e.g. specific React reconciler messages).
