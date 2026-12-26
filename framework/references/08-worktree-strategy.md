# Part 8 — Git Worktree Strategy for Large Projects

Use git worktrees to isolate wave execution, enable safe experimentation, and provide clean rollback points for large, multi-wave projects.

**v2 addition:** the `Agent` tool now accepts `isolation: "worktree"`, which creates a temporary worktree automatically for a single dispatch and auto-cleans it if no changes were made. v2 distinguishes two layers:

- **Wave-level worktrees** (unchanged from v1) — one long-lived worktree per wave, branch `worktree/wave-N-<descriptor>`, merged after the wave passes all phases.
- **Dispatch-level worktrees** (new in v2) — `isolation: "worktree"` on each writing dispatch (Implementer, Bug Fix Executor) gives the orchestrator a disposable scratch space *inside* the wave worktree for individual attempts. Successful dispatches have their changes pulled into the wave worktree by the orchestrator; failed dispatches auto-clean.

## 8.1 When to Use Worktrees

Activate wave-level worktree mode when ANY of these apply:

- Multi-wave project with 3+ waves.
- Waves touch independent code paths that benefit from isolation.
- Bug fixes have uncertain outcomes requiring safe experimentation.
- Multiple teams need code isolation for parallel read/write operations.

Dispatch-level isolation is used **always** for any dispatch that writes code, regardless of project size. The agent that writes a phase's `.wave/` file runs without it.

**Prepare the worktree.** An agent working in a new worktree installs the dependencies from the lockfile before anything else and writes only inside that tree. It cannot write the main project's `.wave/` files, which is where the hooks look for them: it returns that text, and the phase's closing agent, dispatched without isolation, writes the file. If it reports that its checks could not run, its work is a draft: fix the environment and dispatch again. A new worktree starts from a commit and holds no uncommitted or staged files. Where there is a remote, the client by default starts it from the remote's default branch; without a remote, or with its setting `worktree.baseRef` set to `head`, from the commit checked out in the session's work tree. Before the implementer starts its work, have the failing tests committed on the wave's branch, if the user agreed to that commit, or have the implementer bring them in from the wave's work tree; name the commit or the folder in the brief. The implementer first checks that they are present in its own tree and brings them in if they are not. The same holds for other work the agent needs.

## 8.2 Worktree-Wave Mapping

- Main branch is SACRED — never write directly during wave execution.
- Each wave gets its own worktree: branch name `worktree/wave-N-<descriptor>`.
- Quality gate teams READ from the wave worktree (no separate worktree needed).
- Bug fix teams work in the wave worktree (fixes stay isolated until merged). Each Bug Fix Executor dispatch runs with `isolation: "worktree"` and first brings in the wave branch's commits (8.1).
- One writing team per worktree at a time — enforced by the orchestrator.

## 8.3 Merge Protocol

- Wave passes ALL phases (through Phase 12.1) → merge worktree to main.
- Wave fails a quality gate → fix in worktree, re-run the failed gate, then merge.
- Orchestrator resolves merge conflicts (never auto-resolved). *v2:* user is prompted via the orchestrator; the `PreToolUse` commit-guard hook also fires to block planning-doc paths.
- Post-merge: run quick smoke test on main before starting the next wave.
- Merge commits reference the wave number and descriptor for traceability.

## 8.4 Cleanup Protocol

- Successful merge → carry the project lessons over (last bullet), then delete the worktree and its branch.
- Failed wave → preserve worktree for user diagnosis, delete only after user review.
- Session end → list all active worktrees in the final checkpoint.
- Orphaned worktrees (from crashed sessions) are flagged on next session start.
- Dispatch-level worktrees are auto-cleaned by the `Agent` tool when the dispatch makes no changes.
- Before you delete a wave worktree, the orchestrator has the new entries, extended entries and lines under 'Covered by the catalogue' of its project lessons file that the main work tree's file lacks carried into that file; a new entry takes the next free id there, and an extended one replaces its older text; a new wave in a worktree starts with a copy of the main file.

## 8.5 Worktree Rules (NON-NEGOTIABLE)

1. One writing team per worktree at a time — read-only teams may share.
2. Quality gates can READ any worktree without restriction.
3. Checkpoint team saves worktree state (branch name, path, status) in every checkpoint.
4. Never force-push worktree branches.
5. Worktree creation/deletion is logged in the dashboard.
6. If a worktree merge introduces conflicts, the orchestrator escalates to the user before resolving — never auto-resolve merge conflicts.
7. Dispatch-level worktrees (`isolation: "worktree"` on a single `Agent` call) MUST NOT cross wave boundaries — every dispatch that isolates must build on the wave worktree's commits. A new tree does not do so by itself (8.1): name the wave branch's commit in the brief and have the agent check that its tree holds it and bring it in if it does not.
