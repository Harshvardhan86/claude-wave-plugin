# Project lessons
Next id: P-0001

This file holds the misses of this project, so that later work does not repeat them. It is the project's own text: the wording rules of the public catalogue do not apply.

An entry has a heading and five lines, in this order, each on one line. They stand at the start of the line; the sample is indented only so that a search for entries does not find it.

    ### P-0001 must When a list gains a status and a screen filters by status
    - Check: Open every screen that filters on it, with one record in it.
    - Why: The record is saved but appears on no screen.
    - Siblings: exports; scheduled reports
    - Seen: wave 12 SEA; wave 15 TEET
    - Guard: test new-status-is-visible

- The weight is `must` (costly and hard to notice) or `should`.
- The trigger names what can be seen before the mistake.
- `Siblings`: other places where the same omission can occur.
- `Seen`: the waves and phases where it occurred, separated by `;`.
- `Guard`: what now catches it by running (a test, a lint rule or a build check), or `none`.

Misses for which the catalogue already has a lesson go in a section at the end, not indented:

    ## Covered by the catalogue
    - L-<4 digits>: wave 9 BC

Upkeep:

- Search before adding.
- Raise the next id with every new entry. An id is never reused. If two entries have one id, the later one takes the next free id.
- A repeat extends `Seen` and raises the entry to `must`.
- An entry seen twice needs a guard that runs.
- A lesson listed in that section for the second time gets its own `P-` entry, in the project's words.
- At most 50 entries. Before adding entry 51, merge two, or remove one whose guard runs.
- `Siblings` and `Guard` are at most 200 characters each.
- `Seen` keeps the first and the last four sightings, never more than five.
