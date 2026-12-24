---
description: Save wave state to disk so an auto-compact, session crash, or laptop battery death doesn't kill the run. Run this between phases or before any long operation.
allowed-tools: 'Bash("${CLAUDE_PLUGIN_ROOT}"/scripts/wave-checkpoint.sh:*), Bash(${CLAUDE_PLUGIN_ROOT}/scripts/wave-checkpoint.sh:*), Bash(bash "${CLAUDE_PLUGIN_ROOT}"/scripts/wave-checkpoint.sh:*), Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/wave-checkpoint.sh:*), Edit(//**/.wave/checkpoints/**)'
---

# Wave checkpoint

## The file

A script has just written this checkpoint. This is what it printed:

!`"${CLAUDE_PLUGIN_ROOT}"/scripts/wave-checkpoint.sh --render`

## Instructions

The last line above says whether there is a file: `CHECKPOINT: <path>` or `NOT SAVED: <reason>`.
If there is no such line, make this one plain call and read its last line instead, with nothing in front of it and nothing after it:

```
"${CLAUDE_PLUGIN_ROOT}"/scripts/wave-checkpoint.sh
```

The file has these six parts. The script filled in what the wave's folder and the repository can tell:

1. **Wave goal** - the original feature description from `/wave-orchestrator:wave-start`.
2. **Phase reached** - the code of the phase in progress (for example `TDE-GREEN`).
3. **Last verified evidence** - the most recent screenshot path, test output, or computed-style assertion result. NOT "tsc passes". Real evidence only; write "none yet" if there is none.
4. **Open questions** - anything the user still has to decide.
5. **Lessons** - the four lines of `.wave/lessons-brief.md`, the subjects chosen so far, every miss that has no answer yet, and the project lessons file if it is shared and has uncommitted entries. Without `.wave/lessons-brief.md`, the project lessons file is `.wave/lessons.md`.
6. **Resume instructions** - exact commands and prompts a fresh session would need to pick up where this one left off.

With `CHECKPOINT:`, add what only this session knows. Read that file once with the Read tool. Then replace each line that begins `(not filled in by the session:` with the text for its part, one call of the Edit tool for each line.

Use only what this session already knows and what the text above shows. Do not search the project, run no other command, and write no other file. In part 5, a subject or a miss that this session cannot tell about is not known, never none: say so and leave the lines the script printed to the next session. If an Edit is refused, leave that line as it is.

Then reply. First line, one of:

- `Checkpoint saved: <path>` - and, if a line was not replaced, which part is not filled in, with its text in the reply.
- `NO CHECKPOINT WAS SAVED: <reason>` - with the six parts written out in the reply, so that the user can keep them, and this command to run in a terminal in the project folder: `"${CLAUDE_PLUGIN_ROOT}"/scripts/wave-checkpoint.sh`

Then how to resume: in a fresh terminal, read that file and go on. Do not commit checkpoints.
