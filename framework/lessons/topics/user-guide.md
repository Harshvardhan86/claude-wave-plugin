# user-guide
Question: Will this wave write or renew a guide, a release note, a tester pack or a runbook?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0694 must When a guide step relies on a cancel or a stop having taken effect
- Check: Start with the step that blocks any further run, confirmed by whoever is responsible for the system; name what can still run and the evidence that it cannot, never a screen state. A branch that says stop has no steps after it.
- Why: A queued job can still run after a cancel, so a reader who trusts the screen may go on too early and cause an effect that cannot be undone.

### L-0695 must When handing over a system that sends messages, starts jobs or changes data in other systems
- Check: Read the code that runs on a first connection or sign-in. Open the guide with the list of side effects that this alone causes, or with the statement that there are none.
- Why: Opening a screen can trigger side effects before the reader presses anything.

### L-0696 should After a deploy or a change to accounts or test data, where a tester guide or release note exists
- Check: Read the build id from the running server; regenerate the guide from that build, or update the release note. The document names that id and is newer than the change; the closing message says whether it is current and gives its full path.
- Why: Readers follow steps for a build that is no longer running and report defects against the wrong version.

### L-0697 should When carrying a tester guide forward to a newer build
- Check: Compare the code of the build the guide last described with the deployed one. Report both build ids and mark each guide step that the difference touches as confirmed or corrected.
- Why: A guide with only a new build label looks current while its steps describe the old behaviour.

### L-0698 should When you publish a report, guide or page to a hosted link
- Check: Also save one file with the same content and every style, script and image inline. Open it with no network connection, compare it with the hosted page, and give its full path beside the link.
- Why: A hosted page can be private, replaced or unreachable, and then readers have nothing to open or forward.

### L-0699 should When choosing a format or sections for the next edition of a recurring report, guide or release note
- Check: Name the newest edition by path in the brief. Keep its format and sections and add only what is new; compare the section headings of both editions before sending.
- Why: A new layout makes readers learn the document again, hides what changed and drops content they relied on.

### L-0700 should Before you send a tester pack, install bundle or runbook
- Check: Search the pack for phrases like 'your own', 'ask us' or 'if you have'; give each outside prerequisite a setup command, an included file or a named fallback, plus a named contact. A newcomer reads the exact files before sending.
- Why: The reader cannot obtain the credentials, services or tools that the pack silently assumes.
