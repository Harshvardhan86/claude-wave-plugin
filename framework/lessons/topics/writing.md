# writing
Question: Is a document the main result of the wave, such as a specification, instruction file, report or spreadsheet?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0701 must When a rules file, instruction text or specification is shortened, restructured or rewritten
- Check: Save the old version first, then list each of its statements as kept, moved (with its new place) or removed on purpose. A separate reviewer confirms that each has a verdict, and gaps are restored before the work is called done.
- Why: Additions are easy to see and deletions are not, so a rewrite that reads well can silently drop or soften a rule.

### L-0702 must Before a generator writes over a file that was already handed over
- Check: Compare the hash of the current file with the hash of the generator's last output, and refuse to overwrite when they differ. An edited file is the master: change it in place or write to a new name.
- Why: A rebuild silently erases a person's corrections and brings back content that they removed.

### L-0703 must When you write an example payload, mock response or sample table in a design or report
- Check: Use only values that nobody can take for real data, such as named tokens or impossible values. The reviewer sends back any illustrative figure that looks plausible.
- Why: The next reader takes a believable sample number for the result of a real analysis.

### L-0704 should When you add an entry to an index or instruction file that is loaded automatically
- Check: Write the full text in another file first, then one short index line that links to it, and move surplus text unchanged to a dated archive. A script fails on a line without full text or a file close to its size limit.
- Why: Text past the load limit is dropped without warning, and a rule that exists only as an index line has lost its reasoning.

### L-0705 should When a document, finding, comment or brief names a file, a symbol or a place in the code
- Check: Cite symbol, path and commit, not a line number alone, and find the symbol again before anyone edits there. A script extracts every cited name and fails on one that is neither in the source nor labelled as proposed.
- Why: Invented names look right and pass a reading review, and any edit above a cited line makes the number point at other code.

### L-0706 should When a recorded rule, claim, decision or measurement is refuted or replaced
- Check: Keep the old entry and mark it with the date, what is withdrawn, what still holds, why, and a link to the replacement. Search notes, hand-offs and comments until no unmarked copy is left, and tell everyone who received it.
- Why: A reader acts on whichever copy they find first, and a silent edit hides the change from those who relied on the old text.

### L-0707 should Before you edit in place a lasting document that is not under version control
- Check: Save a dated copy before the first edit and record its path. At the end, compare the two versions and list every removed statement with a reason.
- Why: Without the untouched copy nobody can prove that correct content survived, and a bad rewrite of the only record cannot be undone.

### L-0708 should When a generated page, guide, report or package file needs a correction
- Check: Change the source or template and build again; a rebuild reproduces the delivered file. The output carries a "generated from" note, and the hand-off names the source files and the build command.
- Why: The next build silently discards an edit made to the output, or the output and its source stay in disagreement.

### L-0709 should Before a spreadsheet or other formatted document is handed over
- Check: Render it with its own display formats and look at every page or sheet. Confirm that all links and dependencies between rows still point to the right place and that a before-and-after comparison shows only the intended changes.
- Why: A comparison of stored values does not show what the reader sees, such as a number shown in the wrong format.

### L-0710 should When a change ships or extends a feature, alters a rule or setting, or removes a known blocker
- Check: Search documents, comments, warnings, error messages and banners for text that describes the old state, and correct it in the same change. The report lists the search terms and each place corrected.
- Why: One stale sentence tells people that a shipped feature does not exist, or sends them after a problem that is already solved.

### L-0711 should When a script edits text in which blank lines or indentation have meaning
- Check: Keep the blank lines, because they end blocks. Run a sample with a table next to a paragraph, in both orders, through the script and the real parser, and compare the record counts before and after.
- Why: Neighbouring blocks merge, and a correct parser then reads ordinary text as extra table rows.

### L-0712 should Before you sweep documents in bulk for one kind of reference
- Check: List every form in which the reference is written, each with a real sample that the detector finds. Run the detector on known-good and known-bad samples before you trust its count, whether it reports defects or none.
- Why: A sweep that misses one written form reports a clean result while defects remain, and an untested detector reports false ones.

### L-0713 should When you are about to write "only", "all", "never", "complete" or "fully swept"
- Check: Put beside the claim the search or two-way comparison that proves it, with its scope and its count of matches or missing items. Otherwise narrow the wording to what was checked.
- Why: A completeness claim stops the next reader from looking and turns into a design assumption.

### L-0714 should When a page or report is published through a hosting tool
- Check: When you publish, also save a full standalone document, not the fragment given to the tool, with all styles, scripts, images and data inside. Confirm that it opens correctly from disk with no account or network, and give its full path.
- Why: Readers without an account cannot open the link, and no usable copy is left if the host goes away.

### L-0715 should Before a document, web page, slide deck or message goes to readers outside the team
- Check: An independent, critical reader traces every fact to its source, even if automated checks pass, and findings are fixed. Read browser screenshots at about 1920 and 400 pixels wide, light and dark; scan for secrets; say who can open the link.
- Why: Authors repeat their own assumptions, and layout faults or closed links stay hidden when only the existence of the file is checked.

### L-0716 should When a reply, brief or hand-off names a local file or folder
- Check: Write the complete absolute path every time. Before sending, search the text for relative or shortened paths and replace each one found.
- Why: A short path can match several folders, and the reader cannot tell which one is meant.
