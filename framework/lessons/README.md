# The lessons catalogue

For anyone who adds, changes, moves or retires a lesson.

## What a lesson must be

A lesson goes in if a team with a different product can act on it as it stands, and all five answers are yes:

- Does the plugin not say it already?
- Can the reader see the trigger before the mistake?
- Can someone else tell whether the check was done?
- Is it true beyond one project, or at least for a family of technology?
- Would a competent agent plausibly get it wrong without it?

A lesson that would make a good row contract or rule is proposed as one. What holds for one project only belongs in that project's lessons file; so does a preference, unless it can be put as a question to any user. Lessons with the same trigger and check are one entry.

An entry holds no detail of a particular project: no name of an organisation, product, person, machine or place, no date and no event. Several entries from one project, read side by side, can still describe that project; read your new entries together before you propose them.

Write each entry afresh, in your own words. Name the kind of tool, not the product. State a general effect.

## Format

```text
### L-<4 digits> <must|should> <trigger>
- Check: <what to do or verify>
- Why: <what goes wrong without it>
```

| Part | Rule |
|---|---|
| id | Names no topic. Never reused |
| weight | `must`: neglect is costly and hard to notice. Otherwise `should` |
| trigger | At most 100 characters. Starts with When, Before, After, While or If. Unique in the catalogue |
| Check | At most 240 characters, one or two sentences |
| Why | At most 160 characters, one sentence, no digits |

ASCII only, one line per field, one blank line between entries. `must` entries come first in a topic.

A topic file `topics/<topic>.md` starts with four lines: `# <topic>`; `Question: <the question of the map>`, or `Question: none; phase topic of <codes>`; `Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.`; an empty line. Without entries it says `No entries yet.`

Limits: 10 `must`, 60 entries and 33,000 bytes in a topic file; 50 topic files and 2,400 entries in all; 8,000 bytes for `topics.tsv`, 2,500 for the project lessons template and 6,000 for this file.

## The map

`topics.tsv` has the tab-separated columns `topic`, `kind`, `phases` and `question`. A `phase` topic lists the rows of `hooks/phases.tsv` it serves. A `subject` or `orchestrator` topic has a yes-or-no question that says when to read it. One `exempt` line holds the rows without a topic. A lesson lives in one place: the topic of the earliest phase that can act on it.

## Retired ids and the next free id

Line 1 of `retired.tsv` is `next` and the next free id. Each other line has three tab-separated columns: the id, the release and what became of it: `row:<code>`, `rule:<id>`, `lesson:<id>`, `text:<file>` or `dropped`. A `lesson:` chain ends in something that exists or in `dropped`.

A new entry takes the next free id. If two changes take the same id, the one merged second takes the next one.

## Changing and limiting

| Task | Steps |
|---|---|
| Add | Append the entry, raise the next free id, run `check.py words --write` |
| Change | Edit the entry. The id stays while the trigger means the same |
| Move | Cut and paste. The id stays |
| Retire | Delete the entry, add one line to `retired.tsv`, run `check.py words --write` |

- **A full topic** takes a new entry only when another is merged or retired in the same change. Entries are ranked by the cost of neglect, then by how hard the failure is to notice, then by how common the mistake is; the lowest gives way.
- **A full phase topic** is relieved by retiring entries, or by moving them into a subject topic, where they are read only when its question is answered yes.
- A topic file is never renamed or removed; entries leave it by moving or retiring.
- **A new topic** needs a file, a map line with its question and a higher limit of topic files, in `check.py` and in the test of the sizes; all 50 places are taken, so prefer an existing topic.
- **Promotion.** When a check becomes a row contract or a hook rule, the same change retires the entry.
- An entry of a project lessons file may be proposed after it is rewritten by the rules above. Nothing is sent automatically.

## Checking a change

From the plugin folder, with Python 3.8 or later:

```text
python3 -I framework/lessons/check.py all
python3 -I framework/lessons/check.py near <topic>
python3 -I framework/lessons/check.py words --write
```

`all` checks the catalogue. `near` lists the closest pairs of one topic, to find repeats. `words --write` regenerates `tests/generated/lesson-words.txt`: every word not seen before shows up as one new line in a sorted file, so a reviewer sees new vocabulary at a glance.

Two readers check a proposal. One, who does not know your project, reads the new entries and should not be able to tell what kind of project they come from. The other tries to choose lessons for a realistic task from the headings alone; if one that fits is not chosen, rewrite its trigger.
