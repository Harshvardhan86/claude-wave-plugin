# Contributing to wave-orchestrator

Thanks for taking a look. Contributions are welcome — especially:

- Bug reports for cases where a wave produces wrong output despite the rules being followed
- Improvements to demo on-ramp skills (clarity, additional anti-patterns, banned-assertion entries)
- Reference doc fixes / clarifications
- Additional language-binding rules for stacks not yet covered (Rust FFI, Python C extensions, JNI, Swift bridging…)

## Filing an issue

Open a GitHub issue with:

- A clear title naming the affected skill, phase, or reference file
- The wave goal and the dispatch that produced the issue
- Expected vs actual artifact — paste the relevant `.wave/<phase>.md` excerpt
- Your environment: host CLI version, OS, the project's stack

## Submitting a pull request

1. Fork the repo
2. Create a topic branch: `feat/<short-name>` or `fix/<short-name>`
3. For framework changes (`framework/SKILL.md` or any reference): include a short rationale in the PR description: the general problem the change prevents, without naming a company, product, person or event. Framework rules are non-negotiable; new ones earn their place by surviving real production work.
4. For demo on-ramp skill changes: include a before/after example showing the new guidance in action
5. Sign off your commit (`git commit -s`)
6. One PR per logical change

## Proposing a lesson

A lesson is one entry of the catalogue in `framework/lessons/topics/`: a trigger the reader can see before the mistake, a check that someone else can tell was done, and the reason. `framework/lessons/README.md` gives the format, the limits and the steps to add, change, move or retire one.

- A lesson goes in if a team with a different product can act on it as it stands, the plugin does not say it already, and a competent agent would plausibly get it wrong without it. What holds for one project only belongs in that project's own lessons file.
- Write the entry in your own words. Name the kind of tool, not the product, and state a general effect.
- An entry holds no detail of a particular project: no name of an organisation, product, person, machine or place, no date and no event. Several entries from one project, read side by side, can still describe that project; read your new entries together before you propose them.
- Run `python3 -I framework/lessons/check.py words --write` and put its output into the pull request. Every word not seen before shows up as one new line in a sorted file, so a reviewer sees new vocabulary at a glance.
- Two readers look at a proposal. One who does not know your project reads the new entries and should not be able to tell what kind of project they come from. A second tries to choose lessons for a realistic task from the headings alone.

## Running the tests

- `bash tests/run.sh` runs every case; `--filter '<glob>'` narrows a run while you work, and the release gates are listed in the README.
- Write the failing case first. Case schema, `expect.rule` / `expect.rules` / `expect.stderr_rules` and the self-checks are documented in `tests/cases/README.md`.
- A green run removes its scratch directory; a failed run, or one with `WV_KEEP_TMP=1`, keeps it and prints its path so the case logs stay readable.
- A case that needs a cleanup registers it with `wv_on_exit '<command>'` from `tests/lib/assert.sh`; never install a `trap ... EXIT` in a case, which would replace the scratch cleanup.

## Style

- Markdown files: hard-wrap not required; prefer one sentence per line for clean diffs in long-form prose
- ASCII diagrams use box-drawing characters (`├ ─ │ └ ┌ ┐ ┘`)
- Skill `description:` frontmatter stays under 200 characters
- No AI-attribution boilerplate in commits, file headers, or docstrings
- Lean prose: rules and contracts stated directly, not buried in motivation

## What we will not merge

- Changes that soften the invariants (lean context, strict TDD, fresh-eyes hardening, user-decides-on-bugs)
- New phases without a clear gate definition and hand-off contract
- Examples that endorse one specific design system over another (keep on-ramps stack-agnostic)
- Co-authored trailers naming AI tools
