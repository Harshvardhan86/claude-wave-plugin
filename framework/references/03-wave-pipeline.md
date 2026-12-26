# Part 3 — The Wave Execution Engine

Each wave follows a strict phased pipeline. ALL phases are SEQUENTIAL unless explicitly marked PARALLEL.

**v2 additions** (do not change the phase order): per-phase `model` routing on every `Agent` dispatch, `isolation: "worktree"` on all writing phases, `run_in_background: true` on Dashboard and long Playwright runs, an **optional** code-review gate `[CR]` at Phase 3.5 (enabled per-wave via the orchestrator's `cr_enabled` flag — see [`04-meta-orchestration.md`](04-meta-orchestration.md)), and a **conditional** Design Review gate `[DR]` at Phase 1.5 (mandatory whenever the wave ships UI — web, mobile, Storybook, or CLI-TUI — **or changes existing behaviour**; skipped only when it does neither).

**v0.3.0 additions** (five conditional rows, no change to the order of the rows that were already here): `[UIA]` at Phase 0.5 and `[ES]` at Phase 4.2 run when the wave introduces new vocabulary; `[BEN]` at Phase 0.8 runs when the wave changes existing behaviour; `[BF-ES]` at Phase 4.3 runs when `[ES]` reported findings; `[BEN-CLOSE]` at Phase 12.5 runs when `[BEN]` ran.
The table is 31 rows: 18 run in every full-mode wave, 7 are the `[BF-*]` rows that run only on findings, and 6 depend on the wave's scope answers or on whether `[BEN]` ran.
Because `[AC]` now names `[UIA]` and `[BEN]` as predecessors, a full-mode wave must answer `vocabulary` and `behaviour-change` before its first dispatch; `ui` and `cr` may still be answered any time before `[TDE-RED]`.
Demo mode is unchanged — the same five phases, the same gates.

## 3.1 Wave Pipeline

```
WAVE N START
│
├─ Phase 0.5:  [UIA]       User-Intent Criteria ─────────────────────── (E)
│  CONDITIONAL: runs ONLY when `vocabulary` is true — the wave introduces a new kind
│  of record, or a new value of an existing classification (a status, a category, a
│  role), that a user will see. No predecessors; this is the wave's first row.
│  Team: User-Intent Team — Lead (Opus) + Executor (Sonnet) + Reviewer (Opus)
│  Pattern: SDT-seq (Reviewer is a separate dispatch)
│    - Lead states, in the user's words, what the new vocabulary is for
│    - Executor writes one block per criterion in the user's voice, never the builder's:
│        "As a <role>, when I <action> against <data state>, I expect <observable outcome>."
│      Each criterion names one of the three pinned data states (empty / partial / full,
│      see Phase 1). A criterion naming a symbol the wave introduces is not a user-intent
│      criterion and is sent back.
│    - Reviewer confirms every criterion is in the user's voice and names a data state
│    GATE: `[AC]` receives `uia.md`, and every `UIA-n` must be covered by at least one
│    `AC-n`. `[OA]` maps both sets to evidence; either failing is a gap in the
│    alignment percentage.
│    Output: `.wave/uia.md`, one block per criterion, each heading matching `^UIA-[0-9]+`
│    Lessons: `benefit`.
│
├─ Phase 0.8:  [BEN]       Benefit Contract ─────────────────────────── (E)
│  CONDITIONAL: runs ONLY when `behaviour_change` is true. After `[UIA]`.
│  Team: Benefit Contract Team — Lead (Opus) + 2 Executors (Sonnet) + Reviewer (Opus)
│  Pattern: SDT-seq. Exists because a wave that verifies its module has not verified
│  its feature: the build can be correct and the outcome still not happen.
│    - Lead names the decision the feature influences
│    - Executor 1 writes the three artifacts of `.wave/ben.md`:
│        * The Benefit AC — exactly one sentence, whose grammatical subject is NOT the
│          new component and whose verb is what the user or the surrounding system does
│          differently once the feature exists. It may not name any symbol the wave
│          introduces; the reviewer checks that mechanically by searching the sentence
│          for the new identifiers.
│        * The authority census — every existing component that already decides the same
│          outcome, read from code: location, how it decides, its input, what happens
│          when it and the new feature disagree, and how that disagreement resolves. It
│          must include the authority that produces the outcome the Benefit AC names.
│        * The integration count, sign inverted — the number of files the wave expects to
│          change outside the feature's own directory. A count of 0 or 1 on a
│          behaviour-changing wave means the feature has been hosted, not integrated: a
│          finding that needs a written justification naming the existing mechanism that
│          will carry the behaviour. "Untouched" is not a score; every row of the
│          blast-radius table answers "must this change, and why not?".
│    - Executor 2 writes and runs the named test that backs the Benefit AC, and proves
│      it fails for the right reason
│    - Reviewer signs off that the Benefit AC names no new symbol, that the census
│      covers the Benefit AC's own authority, and that the red test is the right test
│    GATE: `[AC]`, `[ACB]` and `[DR]` receive `ben.md`. If the benefit can only be
│    observed end to end, `ben.md` says so and names the command; `[TEET]` runs it.
│    Output: `.wave/ben.md` with `BEN-VERIFIED red=<n> authorities=<n>`, both ≥ 1
│    Lessons: `benefit`. Use the matching checks in the census.
│
├─ Phase 1:    [AC]        Acceptance Criteria ─────────────────────── (E)
│  Team: AC Team — Lead (Opus) + 2 Executors (Sonnet) + Reviewer (Opus)
│  Pattern: SDT-seq (Lead briefs Executors; Reviewer is a separate dispatch)
│  Inputs: `.wave/uia.md` and `.wave/ben.md` when those phases ran
│    - Executor 1: Writes functional acceptance criteria against the plan
│    - Executor 2: Writes non-functional criteria (perf, security, edge cases)
│    - Reviewer: Challenges every criterion — "is this testable? is this complete?"
│    A rejected verdict of the Reviewer does not stop the next phase by itself:
│    `[AC]`, like `[UIA]`, counts as done once the file holds a numbered criterion. After a rejection,
│    repair and review again, and do not dispatch the next phase on a rejected file.
│    DATA-STATE MATRIX: every criterion that asserts on a user-visible surface carries a
│    `**Data states:**` line and must hold in all three pinned states —
│      * empty:   no records at all
│      * partial: only records that existed before the wave, none of the new kind.
│                 This is what every installation looks like on the day of the deploy.
│      * full:    records in every value the wave introduces
│  - **Two situational data states.** When one of these applies, add its outcome to the same
│    `**Data states:**` line; the three pinned states stay required. *Untouched default:*
│    the user submits a value the interface filled in; state whether it is accepted and, if
│    not, which message appears. *Person unavailable:* a step waits for one named person who
│    is away; state who else can act, or record the user's decision that nobody can.
│    Lessons: `criteria`. Turn each matching check into a criterion or a negative case.
│    Cover each case on the `Siblings:` line of a matching project
│    entry, or write why it does not apply.
│    The brief of the first dispatch adds these sentences, with the absolute path of the file:
│    Answer the questions in `.wave/lesson-catalogue/topics.tsv` and return
│    `Subjects: <topic>, ...` with your block, at most three.
│    Leave out `ci-parity`, `deploy` and `live-walk`.
│    If more than three answers are yes, take the three whose topic files have the most entry headings (lines that start with `### `) that match the goal.
│
├─ Phase 1.2:  [ACB]       Brutal AC Review ────────────────────────── (E)
│  Team: AC Hardening Team (SEPARATE from AC Team — fresh eyes)
│  Models: Lead (Opus) + Adversarial Writer (Opus) + Reviewer (Opus)
│  Pattern: SDT-seq — Reviewer sees only the hardened AC, not the adversarial reasoning
│    - Lead identifies gaps, missing edge cases, implicit assumptions
│    - Adversarial Writer adds: what if null? concurrent? 2GB? timeout? partial failure?
│    - Adversarial Writer hunts absent-data gaps explicitly: for every user-visible
│      surface in scope, what does the partial state and the empty state look like?
│    - Reviewer confirms AC set is now "brutal" — no happy-path-only criteria survive
│    REJECT: a criterion conditional on data being present ("when a hold exists, …") is
│    rejected unless the same criterion also states the absent-data outcome.
│  - **Refusals name a way forward.** Every refusal message a criterion specifies tells the
│    user what to do next. If the user can fix it on that screen, the control is enabled in
│    the state where the message appears. If not, the message says who can.
│  - **Lists reach their last item.** A list or picker that loads a limited number of items
│    either loads them all or says that more exist. A test selects an item beyond the limit.
│  - **Failures keep their cause.** A failure shown to the user carries its own code, which
│    every system between the server and the user passes on unchanged. It advises a retry
│    only when a retry can work. The server records every refused action.
│    Lessons: `criteria`. Cover each case on the `Siblings:` line of a matching project
│    entry, or write why it does not apply.
│
├─ Phase 1.5:  [DR]        Design Review (UI or behaviour-changing waves) ─ (E)
│  CONDITIONAL GATE: runs when the wave ships UI (web, mobile, Storybook, CLI-TUI)
│  OR changes existing behaviour. Skipped silently only when it does neither.
│  On a behaviour-changing wave with no UI, the review is of the changed behaviour's
│  surface and topology rather than its pixels.
│  Team: Design Review Team (SEPARATE from AC and ACB — different inputs, different outputs)
│  Models: Lead (Opus) + Component API Auditor (Sonnet) + Mockup Writer (Sonnet) + Reviewer (Opus)
│  Pattern: SDT-seq — Reviewer sees only the produced artifacts, not the audit reasoning
│    - Lead scopes which design-system components, routes, and visual states the wave touches
│    - Component API Auditor reads installed dist files (`node_modules/<ds>/dist/...`) directly
│      and extracts: attribute names, slot names, events, shadow-DOM constraints, default styles.
│      NEVER assumes API based on docs or training data. NEVER trusts theoretical class names —
│      audits the project's COMPILED CSS (e.g. `dist/`, `.next/static/css/`, live `<style>`).
│    - Mockup Writer produces:
│        * per-route markdown mockup (which component goes where, which attribute, which slot)
│        * concrete computed-style visual ACs (getComputedStyle background, fontFamily,
│          boundingBox dimensions; effective CSS bytes threshold)
│        * design-system gaps flagged as OPEN items with proposed fallbacks
│    - Reviewer (Opus) confirms:
│        * every component API claim is grounded in a dist-file read
│        * every visual AC uses computed-style or boundingBox (no toBeVisible-only)
│        * no token / color invented that the app doesn't already render
│        * every OPEN item carries a user-facing decision request
│  - **Superseded-test census.** Changing what existing tests assert is a behaviour change:
│    answer that scope question yes, so this review runs. Search the whole test tree for the
│    old meaning and list each test in `.wave/dr.md`: what it asserts today, the criterion
│    that replaces it, and the new assertion. RED rewrites those tests together with the new
│    ones and keeps the property each one protects. A test found only later is added to the
│    list and handled as an outdated test.
│  - **Rule-copy census.** When a validation or refusal rule changes, list every copy of it
│    in `.wave/dr.md`: server, client pre-checks, inline messages, disabled-button
│    conditions, form schemas and default values. RED tests all copies with one shared table
│    of inputs. The table includes every value the interface fills in without the user
│    typing it. Copies already listed in `.wave/ben.md` are referenced, not repeated.
│  - **Entry-point census.** List in `.wave/dr.md` every place where a user can start each
│    changed action: what it offers today and what it must offer after the wave. A new way
│    to do something is offered at each of them, or the row says why not.
│    GATE: [TDE-RED] does NOT begin while any DR OPEN item is unresolved by the user.
│    Output: `.wave/dr.md` (component API audit, mockup, visual ACs, OPEN items)
│    Lessons: `design`. Change the design to meet a matching check, or put it under set-aside with the
│    reason. Write an OPEN item only when the choice belongs to the user.
│    Cover each case on the `Siblings:` line of a matching project
│    entry, or write why it does not apply.
│
├─ Phase 2:    [TDE-RED]   Write Tests, Verify FAIL ────────────────── (SA)
│  Team: TDD-RED Team — Lead (Sonnet) + Test Writer (Sonnet) + Verifier (Sonnet)
│  Pattern: SDT-seq. Cross-language waves escalate Reviewer to Opus — see 05-language-binding-rules.md
│    - Test Writer writes ALL tests derived from AC (unit, integration, contract)
│    - Verifier runs every new and rewritten test and confirms each fails on its new assertion (RED state)
│    - Lead reports RED state with test count and coverage map
│  - **Superseded-test census.** Use the list in `.wave/dr.md`. RED rewrites those tests
│    together with the new ones and keeps the property each one protects. Add any test found
│    later to the list.
│  - **Clean up what a test creates.** A test that creates a named object on a shared
│    service removes it whether it passes, fails or times out. Where the service supports
│    it, the object also expires by itself.
│  - **Detached processes.** A test that starts a process which can outlive it records the
│    process id at once, gives it a time limit and stops it in its own clean-up. The code
│    under test is never the only thing that stops it. After the RED run, confirm that none
│    is left.
│    WARNING: AC is the guiding principle — every AC maps to at least 1 test
│    Lessons: `red-tests`. Each matching check that a test can express becomes a failing test.
│
├─ Phase 3:    [TDE-GREEN] Implement, Verify PASS ──────────────────── (SA)
│  Team: TDD-GREEN Team — Lead (Sonnet) + Implementer (Sonnet) + Reviewer (Opus)
│  Pattern: SDT-seq, isolation: "worktree" on the Implementer dispatch
│    - Implementer writes minimum code to make tests pass
│    - Verifier runs ALL tests, confirms ALL pass (GREEN state)
│    - Reviewer (Opus) signs off that the implementation is minimal and complete
│  - **Long test runs are scarce.** Before a run longer than about ten minutes, run the
│    quick checks first and confirm that the machine is idle, the disk has room and every
│    download the run needs still works. If the long run fails, let it finish, collect every
│    failure and fix them in one round. Then start it again once; a second failure goes to
│    the user. Start no fix while it runs, and if the code under test changes anyway, stop
│    it and count what it did not reach as unproven.
│  - **When an existing test fails.** Decide from the criteria and `.wave/dr.md` whether it
│    is a regression, an outdated test or an unstable environment, and write the reason in
│    `.wave/green.md`. Fix a regression in the code. Rewrite an outdated test to the new
│    behaviour without weakening it, and look for the same old expectation elsewhere. Never
│    delete or skip a test to make a run pass.
│  - **Repeat the shared journeys.** After an interface change in code that several pages
│    use, walk each main user journey that uses it from a new session with browser storage
│    cleared. List the journeys in `.wave/green.md`.
│    WARNING: Strict sequential: build → app startup → tests (NO shortcuts)
│    Lessons: `implementation`. Apply the matching checks before you write code.
│
├─ Phase 3.5:  [CR]        Code Review Gate — OPTIONAL ─────────────── (QG)
│  Active only when orchestrator's `cr_enabled` flag is true.
│  Team: CodeRabbit Plugin (managed by the CodeRabbit MCP)
│  Pattern: single plugin invocation; findings fed into Bug Fix Team loop
│  If cr_enabled is false, pipeline jumps straight to Phase 4.
│  Lessons: none.
│
│  ┌─ SEQUENTIAL QUALITY GATE PIPELINE ─────────────────────────────────┐
│  │ Each gate scans, then findings are fixed before the next gate.     │
│  │ BF sub-phases run ONLY if bugs are found. User approves each fix.  │
│  │                                                                    │
├─ Phase 4:    [BC]        Bug Capture ─────────────────────────────── (QG)
│  │  Team: Bug Capture Team (standing team — see 02-standing-teams.md §2.5)
│  │  Models: PDT scanners on Sonnet; Reviewer on Opus
│  │    Lessons: `bug-scan`.
│  │
├─ Phase 4.1:  [BF-BC]    Bug Fix for BC findings ─────────────────── (SA)
│  │  Team: Bug Fix Team (standing team — see 02-standing-teams.md §2.5)
│  │  Models: Lead (Opus) → user decision → Executor (Sonnet, isolation: worktree) → Reviewer (Opus)
│  │  GATE: Requires user approval for each fix strategy
│  │    Lessons: `fix-rounds`.
│  │
├─ Phase 4.2:  [ES]        Empty-State Scan ────────────────────────── (QG)
│  │  CONDITIONAL: runs ONLY when `vocabulary` is true. After `[BF-BC]`.
│  │  Team: Empty-State Team — Scanner (Sonnet) only; no lead, no reviewer, like `[SEA]`
│  │    - Reads the data-state matrix in `.wave/ac.md`
│  │    - For each user-visible surface in scope, simulates the partial state (no records
│  │      of the new kind) and the empty state (no records at all)
│  │    - Reports any element whose visibility, presence or rendering depends on a count
│  │      being non-zero, with file and line, unless a criterion explicitly accepts
│  │      hiding it
│  │  Output: `.wave/findings/ES.md`, first matching line `FINDINGS: <n>`
│  │    Lessons: `silent-scan`.
│  │
├─ Phase 4.3:  [BF-ES]    Bug Fix for ES findings ─────────────────── (SA)
│  │  Team: Bug Fix Team (standing). Runs only when `[ES]` reported `n >= 1`.
│  │  GATE: user approval per fix, recorded in `.wave/approvals/bf-ES.md`.
│  │  When `[ES]` does not run at all there is nothing for `[BF-ES]` to fix and it is
│  │  skipped too; `[SEA]` follows `[BF-ES]` and is reached either way.
│  │    Lessons: `fix-rounds`.
│  │
├─ Phase 5:    [SEA]       Silent Error Scan ───────────────────────── (QG)
│  │  Team: Silent Error Team — Lead + Scanner + Reviewer, all Sonnet, Pattern: SDT
│  │    - Scanner checks: swallowed exceptions, empty catches, unchecked return values,
│  │      fire-and-forget promises, ignored error callbacks
│  │    - Reviewer validates each finding is a real risk
│  │  - **Timeouts keep their name.** Report every handler that shows a timeout as "service
│  │    unavailable" or as any other cause.
│  │    Lessons: `silent-scan`.
│  │
├─ Phase 5.1:  [BF-SEA]   Bug Fix for SEA findings ────────────────── (SA)
│  │  Team: Bug Fix Team (standing). GATE: user approval per fix.
│  │    Lessons: `fix-rounds`.
│  │
├─ Phase 6:    [DS]        Dependency Validation ───────────────────── (QG)
│  │  Team: Dependency Audit Team — Lead + Auditor + Reviewer, all Sonnet, Pattern: SDT
│  │    - Auditor checks: versions, CVEs, license compatibility, lockfile integrity,
│  │      dependabot standards
│  │    - Reviewer confirms no vulnerable/outdated deps ship
│  │  - **Limits census.** For each request path the wave touches, list every time limit
│  │    from the outermost to the innermost; each inner limit is shorter than the one around
│  │    it. A limit on a transfer grows with the size of the data, measured on the largest
│  │    real example. A step that writes more than one gigabyte states its peak disk use and
│  │    runs alone on that disk.
│  │  - **Room in automated jobs.** Where the project has automated test jobs, compare each
│  │    job's usual duration with its time limit. Above 75 % is a finding; offer splitting
│  │    the job or caching before a longer limit.
│  │  - **External-service census.** List every database, queue, stand-in service or
│  │    connection the tests need. The repository starts each one, or the tests stop at once
│  │    and print the command that does. A service that someone has to remember to start is
│  │    a finding.
│  │    Lessons: `dependency-scan`.
│  │
├─ Phase 6.1:  [BF-DS]    Bug Fix for DS findings ─────────────────── (SA)
│  │  Team: Bug Fix Team (standing). GATE: user approval per fix.
│  │    Lessons: `fix-rounds`.
│  │
├─ Phase 7:    [BSEA]      Brutal Silent Error Scan ────────────────── (QG)
│  │  Team: SEA Hardening Team (SEPARATE from SEA team — fresh eyes)
│  │  Models: Lead (Opus) + Adversarial Scanner (Opus) + Reviewer (Opus)
│  │  Pattern: SDT-seq — the hardening scanner dispatch never sees SEA's output
│  │    - Adversarial scanner injects fault scenarios mentally, traces error paths
│  │    - Checks: What if DB is down? API returns 500? Disk full? Network partition?
│  │    - Reviewer confirms no silent failure path remains
│  │    Lessons: `silent-scan`.
│  │
├─ Phase 7.1:  [BF-BSEA]  Bug Fix for BSEA findings ──────────────── (SA)
│  │  Team: Bug Fix Team (standing). GATE: user approval per fix.
│  │    Lessons: `fix-rounds`.
│  └────────────────────────────────────────────────────────────────────┘
│
├─ Phase 8:    [OA]        Output Alignment Check ──────────────────── (E)
│  Team: Output Alignment Team — Lead (Opus) + Comparator (Opus) + Reviewer (Opus)
│  Pattern: SDT-seq
│    - Comparator diffs actual output against every AC line item
│    - Reviewer flags any AC not demonstrably met
│    - Lead reports alignment percentage and gaps
│    Lessons: `alignment`.
│
│  ┌─ E2E TESTING PIPELINE ─────────────────────────────────────────────┐
│  │                                                                    │
├─ Phase 9:    [TEET-TC]   E2E Test Case Design ────────────────────── (E)
│  │  Team: TEET Test Design Team — Lead (Opus) + 3 Writers (Sonnet) + Reviewer (Opus)
│  │  Pattern: PDT for writers, then Reviewer dispatch
│  │    - Lead derives E2E scenarios from AC + implementation
│  │    - Writer 1 (Sonnet): Backend/API test cases (contracts, DB state, service interactions)
│  │    - Writer 2 (Sonnet): Frontend/UI test cases (flows, screenshots, browser scenarios)
│  │      → If Storybook exists: include Storybook E2E scenarios
│  │      → If browser app: include Playwright E2E scenarios (Playwright MCP, see 12-mcp-and-plugins.md)
│  │    - Writer 3 (Sonnet): Integration test cases (cross-service, message queues, event chains)
│  │    - Reviewer (Opus) validates coverage against AC — no untested AC item survives
│  │    Lessons: `e2e-design`.
│  │
├─ Phase 10:   [TEET]      True End-to-End Testing ─────────────────── (SA)
│  │  Team: E2E Team — Lead + Backend Tester + Frontend Tester + Integration Tester, all Sonnet
│  │  Pattern: PDT for testers; long screenshot/recording runs use run_in_background + Monitor
│  │    - Executes test cases designed in [TEET-TC]
│  │    - Backend Tester: API contracts, DB state, service interactions
│  │    - Frontend Tester: UI flows with Playwright screenshots if UI involved
│  │    - Integration Tester: Cross-service flows, message queues, event chains
│  │    - Lead reports E2E pass/fail with evidence
│  │  - **Long test runs are scarce.** Before a run longer than about ten minutes, run
│  │    the quick checks first and confirm that the machine is idle, the disk has room and
│  │    every download the run needs still works. If the long run fails, let it finish and
│  │    report every failure together, so that they are fixed in one round. If the code
│  │    under test changes while it runs, stop it and count what it did not reach as
│  │    unproven.
│  │  - **When an existing test fails.** Report whether it is a regression, an outdated test
│  │    or an unstable environment, with the evidence. Do not fix it in this phase: the user
│  │    decides, and in a full wave the bug-fix phase makes the change.
│  │  - **Real inputs.** Take at least half of the end-to-end inputs from real data, with
│  │    personal details removed. If there is no real data yet, say so in `.wave/teet.md`.
│  │  - **Look at the evidence.** Open every screenshot, and every video the run recorded,
│  │    before you report a result.
│  │    Lessons: `e2e-run`. Add the matching checks to the walk.
│  │
├─ Phase 10.1: [BF-TEET]   Bug Fix for TEET findings ──────────────── (SA)
│  │  Team: Bug Fix Team (standing). GATE: user approval per fix.
│  │    Lessons: `fix-rounds`.
│  │
├─ Phase 11:   [BTEET]     Brutal E2E Test Hardening ───────────────── (QG)
│  │  Team: E2E Hardening Team (SEPARATE from TEET — fresh eyes)
│  │  Models: Lead (Opus) + Adversarial Executor (Opus) + Reviewer (Opus)
│  │  Pattern: SDT-seq
│  │    - Lead identifies gaps in E2E coverage from [TEET-TC]
│  │    - Adversarial Executor adds brutal test cases:
│  │      What if 10K concurrent users? DB drops mid-transaction? Network partitions during
│  │      E2E flow? Race conditions? Data corruption? Partial failures mid-sequence?
│  │    - Reviewer confirms no happy-path-only E2E tests survive
│  │    Lessons: `e2e-design`.
│  │
├─ Phase 12:   [BTEET-X]   Execute Brutalized E2E Tests ────────────── (SA)
│  │  Team: E2E Execution Team — Lead + Backend Executor + Frontend Executor + Reviewer, all Sonnet
│  │  Pattern: PDT for executors; long runs use run_in_background + Monitor
│  │    - Runs the hardened test suite from [BTEET]
│  │    - Frontend with Playwright screenshots. All evidence collected.
│  │    - Reviewer validates all brutal tests executed with evidence
│  │    Lessons: `e2e-run`.
│  │
├─ Phase 12.1: [BF-BTEET]  Bug Fix for BTEET findings ─────────────── (SA)
│  │  Team: Bug Fix Team (standing). GATE: user approval per fix.
│  │    Lessons: `fix-rounds`.
│  └────────────────────────────────────────────────────────────────────┘
│
├─ Phase 12.5: [BEN-CLOSE] Benefit Verdict ──────────────────────────── (E)
│  CONDITIONAL: runs when `[BEN]` ran. After `[BTEET-X]` and `[BF-BTEET]`, before the
│  version bump and the commit.
│  Team: Benefit Verdict Team (SEPARATE from the Benefit Contract Team — fresh eyes)
│  Models: Lead (Opus) + Executor (Sonnet) + Reviewer (Opus)
│  Pattern: SDT-seq
│    - Executor runs the named benefit test and records the command, the exit status and
│      the tail of the output. Where that test is part of the unit run it has been green
│      since `[TDE-GREEN]` and this is a regression check; where it is end to end, this
│      is its decisive run.
│    - Executor runs the ORPHAN-STATE SWEEP: for every new class, table, flag or state
│      the wave introduced, searches for production readers outside the feature's own
│      directory. Zero external readers means the rest of the system cannot see it —
│      name the reader that should exist, or justify its absence.
│    - Executor writes the DEFEAT LIST: any statement in the wave's own new comments and
│      documents saying the existing system undoes, ignores or overrides the feature.
│      Each is a requirement unless a named test guards it.
│    - Reviewer signs off the verdict line
│    VERDICT: `BENEFIT: DELIVERED` only if the benefit test passed AND neither list holds
│    an unjustified item; otherwise `BENEFIT: UNDELIVERED`, followed by the reasons.
│    Both verdicts satisfy the marker, so an undelivered wave still commits and closes —
│    a hard block here would only invite weakening the Benefit AC to get out. What is
│    guaranteed is that the verdict cannot be silent: it is recorded in wave state, the
│    scorecard prints it, and `W-UNDELIVERED` announces it at the close.
│    Output: `.wave/ben-close.md` with `BENEFIT: DELIVERED` or `BENEFIT: UNDELIVERED`
│    Lessons: `benefit`.
│
│  ┌─ PARALLEL FINALIZATION ────────────────────────────────────────────┐
├─ Phase 13:   Version Bump ─────────────────── (Standalone, model: Haiku) │
│    Lessons: `version-commit`.
├─ Phase 14:   Git Commit (specific files only, model: Sonnet) ────────── │
│                 PreToolUse hook blocks any planning-docs path in the commit
│                 - **Commit only what passed.** The commit agent compares the tree with the
│                   one that last passed the tests, types and build. If anything except the
│                   version number changed since, it runs them again and commits only when
│                   they pass.
│    Lessons: `version-commit`. Include `docs/wave-lessons.md` when the project uses it.
│    An entry added after the last passing test run is a change for 'Commit only what passed'.
│  └────────────────────────────────────────────────────────────────────┘
│
├─ Phase 15:   [CL]        Cleanup ─────────────────────────────────── (P)
│  Team: Cleanup Team (standing team — see 02-standing-teams.md §2.6), model: Sonnet
│  - **Cleanup report.** Dispatch `[CL]` after the version bump and the commit have stopped,
│    and `[CCP]` after `[CL]`. The report names each process stopped, each test object
│    removed from a shared service, and the free disk space before and after cleanup. Stop a
│    process only by its recorded id or its exact working directory, never by a name
│    pattern.
│    Lessons: `cleanup`.
│
├─ Phase 16:   [CCP]       Save Checkpoint ─────────────────────────── (P)
│  Team: Checkpoint Team (standing team — see 02-standing-teams.md §2.4), model: Sonnet
│  - **Deferral check.** The wave closes by itself when its last phase stops, so dispatch
│    `[CCP]` last, after `[AD]`, and check first. Search `.wave/` for anything deferred, not started or
│    left for later. Leave out `.wave/lesson-catalogue/`, `.wave/lessons.md`,
│    `.wave/lessons-brief.md`, `.wave/reports/*-lessons.md` and `.wave/archive/*-lessons.md`.
│    Each item needs a backlog entry named for what a user would notice, or
│    a recorded user decision to drop it; until then, do not dispatch `[CCP]`. A defect is
│    never deferred this way: the user rules on it in its bug-fix phase.
│  - **External services.** The checkpoint names every external service the tests need and
│    the command that starts it.
│    Lessons: `checkpoint`. Name the project lessons file, and say so if it is shared and has
│    uncommitted entries.
│
├─ Phase 17:   [AD]        Dashboard Update ────────────────────────── (P)
│  Team: Dashboard Team (standing team — see 02-standing-teams.md §2.3), model: Haiku, run_in_background
│  Lessons: none.
│
WAVE N COMPLETE (every `when=phase` row of the mode settled — done, or skipped by mode or a false
           condition; `[AD]` is `anytime` and never counts — closed by the closing stop that completes it)
           → Orchestrator evaluates → WAVE N+1 or DONE
```

## 3.2 Execution Rules

**Teams CAN run in parallel when:**

- They are all READ-ONLY on the codebase (the pipeline uses PDT for Bug Capture scanners, TEET-TC writers, TEET/BTEET-X executors; Phase 13+14 also parallelize).
- They have no data dependencies on each other's output.
- They are explicitly marked as PARALLEL / PDT in the pipeline above.

**Teams MUST run sequentially when:**

- One team's output is another team's input (UIA → BEN → AC → TDE-RED → TDE-GREEN).
- A team writes code (only ONE writing team active at a time; `isolation: "worktree"` per dispatch enforces it at the repo level).
- A phase is a gate that blocks downstream (each QG blocks until its BF completes).

## 3.3 Team Communication Protocol

1. Teams communicate ONLY through their leads.
2. Team leads communicate ONLY with the orchestrator.
3. Cross-team data passes through the orchestrator's shared state (never direct).
4. If Team B needs Team A's output, the orchestrator passes it — teams never reach into each other's context.
5. User decisions are ALWAYS routed through the orchestrator — no team contacts the user directly.

## 3.4 Per-Phase Tool Scoping (v2)

Every dispatch receives only the deferred tools it needs, via `ToolSearch`:

| Phase | Tools loaded |
|-------|--------------|
| `[UIA]` | Read, Grep |
| `[BEN]` | Read, Grep, Edit, Write, Bash (the benefit test is written and run here) |
| `[AC]`, `[ACB]`, `[OA]` | Read, Grep, WebFetch (for spec lookups) |
| `[DR]` (UI or behaviour-changing waves) | Read (esp. `node_modules/<ds>/dist/`, compiled CSS), Grep, Bash (CSS inspection), WebFetch (DS docs) |
| `[TDE-RED]`, `[TDE-GREEN]` | Edit, Write, Bash, Read, Grep |
| `[CR]` (optional) | CodeRabbit MCP tools only |
| `[BC]`, `[SEA]`, `[BSEA]`, `[DS]`, `[ES]` | Read, Grep, Bash (static + runtime scanners); DS also gets WebFetch for CVE lookups |
| `[BEN-CLOSE]` | Read, Grep, Bash (runs the benefit test and the orphan-state sweep) |
| `[TEET-TC]` | Read, Grep, WebFetch |
| `[TEET]`, `[BTEET-X]` | Bash, Playwright MCP (when UI in scope), Monitor |
| Version Bump / Git Commit | Bash |
| `[CL]`, `[CCP]`, `[AD]` | Bash, Write |

Every dispatch whose brief has a `Lessons` line also gets Read and Grep. If that line names a file to write, it also gets Write.

Each Agent dispatch expresses its tool needs via a `ToolSearch` select in its prompt, so tools not relevant to the phase remain deferred and do not pollute context (Invariant 1).

## 3.5 Lessons

`framework/lessons/topics/` holds the lessons, one file per topic; `wave-init.sh` copies them to `.wave/lesson-catalogue/` when a wave starts, and agents read the copy. The `Lessons:` line of a phase entry names the topic of that phase and, where it matters, what a matching check becomes. No agent reads the whole folder.

**The brief carries the lookup.** No dispatched agent reads this file, so what the brief leaves out does not happen. Every duty of an agent therefore has a fixed line. Put the lines into the prompt, not into the description, with absolute paths and the wave id filled in. Square brackets mark a part that is left out where it does not apply.

```text
Lessons, first reader: search <topic file> [<topic file>] [<topic file>] <project lessons file> for lines that start with "### ", one file per search or with the file-name prefix switched off, so that every hit starts with "### ". Read only the entries whose trigger matches this work, must first: at most 8 from the catalogue, and every matching entry of the project lessons file. If <project lessons file> does not exist, go on without it; do not create it. <Sentences of the phase entry.> Return `LESSONS: wave=<id> topics=<names> applied=<ids> set-aside=<ids> unread=<n>`[, then one line `<id>: <at most ten words>` for each applied entry and each matching must entry you set aside]. Write `none` for an empty list. `unread` counts matching entries beyond the 8. A criterion, a gate, an invariant or a decision of the user wins over a lesson: report the conflict. Keep your whole message within 2,000 characters[; longer reasons go into <saved block file>].
Lessons, later role: read entries <applied ids>[, and <set-aside ids>, which were set aside,] in <topics folder> and <project lessons file>; give that folder as the path of your search. If <project lessons file> does not exist, go on without it; do not create it. If an `L-` id has no entry in <topics folder>, look the id up in the file `retired.tsv`, which stands next to that folder. If the last column of its line there says `lesson:<id>`, read that entry instead, and follow further retired ids the same way; any other target needs no check from you: name the id and the target in your report. Check the work against each applied entry. A set-aside entry is not a defect; name it only if you find that it applies.
Lessons, closing agent: copy every block whose first line says `wave=<id>` from <saved block file, or your own block> into <phase file>[, above its verdict line][, and write `Subjects: <names>` as the last line of that file]. Report any block with another wave id and do not copy it.[ You review this phase, so open the saved block only after your review.]
Lessons, recorder: after your review, give every miss of this phase one answer and write it down yourself; no later agent does it for you. A miss is a confirmed defect that this wave's own failing-first tests did not catch. The answers are a new entry or an extended entry in <project lessons file>, `covered by <L-id>` with one line under "Covered by the catalogue" in that file, or `single` with a reason. First search that file, <topic file of the phase that found the defect> and <subject topic files>. The header of <template path> holds the format and the rules. Describe the kind of defect, not the one case. Write `MISSES: total=<n> new=<n> known=<n> covered=<n> single=<n>` into <phase file>: known counts extended entries, and the last four add up to the first. Write each `single` answer with its reason into <phase file>.
Lessons, cleanup: write down the answers listed here, which no other agent has written: <each miss with its answer>. The new, extended and covered answers go into <project lessons file>, and each `single` answer with its reason goes into <path of .wave/cl.md>. The header of <template path> holds the format and the rules. Write <path of .wave/cl.md> anew; its first line is `CLEANUP wave=<id>`. End that file with one line for these answers, `MISSES: total=<n> new=<n> known=<n> covered=<n> single=<n>`: known counts extended entries, and the last four add up to the first. Never remove <project lessons file> or `.wave/lesson-catalogue/`.
```

**Who gets which.** Every dispatch gets the first or the second line, except `[CR]` and an `[AD]` dispatch that only redraws the dashboard or takes counts. The first dispatch of a phase gets the first line, whatever its role. Agents that start a phase in parallel each get the phase topic and one subject topic, each a different one, also in `[AC]`, `[DR]` and `[TDE-RED]`, without the bracket for longer reasons. Every other role gets the second line, with the applied and the set-aside ids from the block. The agent that closes the phase gets the third line as well, if the row has a file: the reviewer if the row has one, otherwise the lead, otherwise the executor. In a row with one role that is the first reader, and it copies its own block; a phase file then holds one block for each agent that worked in parallel. The reviewer of each `[BF-*]` row also gets the fourth line, and the executor of `[CL]` the fifth. A dispatch that reproduces a reported defect gets the first line with the project lessons file only.

**The LESSONS block.** The first reader returns it with its report:

```text
LESSONS: wave=<id> topics=<names> applied=<ids> set-aside=<ids> unread=<n>
<id>: <what was done, or why it does not apply, in at most ten words>
```

Every applied entry and every matching `must` entry that was set aside gets its own line. `unread` counts matching entries beyond the limit of 8. The version bump, the commit, `[CL]`, `[CCP]` and a dispatch that reproduces a defect return the first line only.

**The return stays short.** Report and block together keep within the 2,000 characters that `W-LONG-RETURN` allows. An agent that can write to the saved block file puts longer reasons there. If that rule stopped an agent and its shortened return has no block, search `.wave/reports/<PHASE>-<ROLE>-<agent_id>.md` for `LESSONS:`.

**From the block to the file.** Save the returned block as `.wave/reports/<PHASE>-lessons.md`, above any longer reasons that are already there. Blocks of agents that started in parallel stand one after the other in that file, each with its own first line. The block of a later agent that got the first line for a third subject is added the same way. When a phase runs again and its file is written anew, the closing agent of that round copies the saved block again. Later roles get the ids of all blocks. The first line of the file carries the wave id, and a block with another wave id is never copied or counted. Pass the ids on without the reasons. The closing agent copies the block into the phase's file. If it is also the reviewer, it opens the saved block only after its review, because it judges the work and not the reasons for it. `[CL]` writes its line into `.wave/cl.md`. The version bump, the commit and a dispatch that reproduces a defect have no file, so they leave the line in their return, and nothing is saved for them. No hook checks the LESSONS block. Where the row has a reviewer, the reviewer confirms each applied entry in the work. A set-aside entry is not a defect.

**A lesson is advice.** A criterion, a gate, an invariant or a decision of the user wins over it. Report the conflict.

**Subject topics.** The brief of the first `[AC]` agent names `.wave/lesson-catalogue/topics.tsv` by its absolute path. That agent answers its questions and returns `Subjects: <topic>, ...` with its block, at most three. The closing agent makes it the last line of `.wave/ac.md`. A name that is not in the map is ignored and reported. If that map does not exist, the line is left out. If no answer is yes, the line reads `Subjects: none`, which is not reported, and the first readers search the phase topic only. The first readers of `[AC]`, `[DR]` and `[TDE-RED]` search two of the subjects. If there are three, one later agent of the phase gets the first line as well, with the third subject as its only topic. If the phase has no later agent, the third subject is not searched in that phase. Every other first reader searches one. When the wave has more subjects than a first reader searches, name those whose questions in `topics.tsv` fit the work of its dispatch best, in a `[BF-*]` row the defect; if two fit equally well, take the one that stands higher in `topics.tsv`.

**Pushing, deploying, checking.** `ci-parity`, `deploy` and `live-walk` never stand on the `Subjects:` line. When this wave is about to push, to deploy or to check a running release, put the matching topic into the first line for the agent that does it, or search it yourself if no agent does.

**The project lessons file** holds this project's own misses. It is `docs/wave-lessons.md` of the folder the wave runs in if its first line is `# Project lessons`, otherwise `.wave/lessons.md` of the wave's own folder. `wave-init.sh` decides this and writes the path to the third line of `.wave/lessons-brief.md`. The brief always gives the path. If the project lessons file does not exist when a miss is recorded, create it from the template named in `.wave/lessons-brief.md`. With `template: none`, create it with the first line `# Project lessons` and the second line `Next id: P-0001`. A brief that then asks for an entry also gives its form, because there is no header to read: a heading `### P-<4 digits> <must|should> <trigger>` and the five lines `- Check:`, `- Why:`, `- Siblings:`, `- Seen:` and `- Guard:`, in this order. An empty file counts as one that does not exist. The third line of `.wave/lessons-brief.md` gives the path of the project lessons file and the fourth line the template, whatever wave that file names. If there is no `.wave/lessons-brief.md`, the project lessons file is `.wave/lessons.md` and `template: none` applies. Where the fourth or the fifth line names <project lessons file>, give the path of the third line of the brief file, followed by `(if it does not exist, create it from <template path>)` with the path of the fourth line; if that line says `none`, by `(if it does not exist, create it with the lines "# Project lessons" and "Next id: P-0001")`. In every other line give the path alone. The template is `.wave/lesson-catalogue/project-lessons-template.md`, and its header holds the format and the upkeep rules. An entry that matches always counts, beyond the limit of 8. `[AC]`, `[ACB]` and `[DR]` cover each case on its `Siblings:` line or write why it does not apply; the sentences of their phase entries say so. The deferral check leaves out `.wave/lesson-catalogue/`, `.wave/lessons.md`, `.wave/lessons-brief.md`, `.wave/reports/*-lessons.md` and `.wave/archive/*-lessons.md`.

**A shared file is part of the wave.** `[COMMIT]` includes `docs/wave-lessons.md` when the project uses it; the sentence of its phase entry says so. An entry added after the last passing test run is a change for "Commit only what passed". Entries added at `[CL]` are committed first in the next wave.

**Record a miss.** A miss is a confirmed defect that the wave's own failing-first tests did not catch. The reviewer of each `[BF-*]` row gives every miss one answer: a new entry in the project lessons file, an extended entry, `covered by <L-id>` when a catalogue lesson already says it, with one line under "Covered by the catalogue" in that file, or `single` with a reason. The fourth line tells it so, and names the topics to search first: the topic of the phase that found the defect, and the wave's subject topics. `covered` and `new` are relative to those topics. An entry describes the kind of defect, not the one case. `.wave/bf-<X>.md` then carries `MISSES: total=<n> new=<n> known=<n> covered=<n> single=<n>`. `new` counts new entries and `known` counts extended ones. The last four add up to the first.

**Account for the rest.** Before you dispatch `[CL]`, list every miss that no bug-fix file counts, such as a defect the user reported, and give each its answer. The list goes into the fifth line. The reviewer of a bug-fix row writes down the misses of its row itself, so the list for `[CL]` holds only the misses that no `.wave/bf-*.md` file counts. The executor writes the entries and adds one `MISSES:` line for them at the end of `.wave/cl.md`, whose first line is `CLEANUP wave=<id>`.
