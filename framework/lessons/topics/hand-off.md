# hand-off
Question: Are you about to pause, close or resume a session, or to write or use a hand-off note?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-1361 must Before you call a hand-off or final checkpoint complete
- Check: Have a separate read-only reader compare it with the session record and the live state. Merge each confirmed gap, and record in the hand-off how many were found and merged.
- Why: Authors do not see their own omissions, so the next session starts without known work, decisions and warnings.

### L-1362 must Before you pause or close a session while any work exists in only one place
- Check: List by command the uncommitted, untracked and ignored authored files, stashes and unpushed commits of every worktree. Copy them outside the repository, restore each copy once, and write its path and checksum in the resume note.
- Why: A clean current branch hides other work with no second copy, and one crash or clean command destroys it.

### L-1363 must When a new hand-off, resume note or status page replaces an older one
- Check: Mark each open item, promise, risk and step of the old one as carried, fixed, in the backlog or closed by a named decision. Put a banner on the old one that names its replacement, so only one is marked current.
- Why: An item left only in the old note is dropped without a decision, and two notes that both look current send the reader down an old path.

### L-1364 must When you add to or shorten a shared notes index that is read at the start of all work
- Check: Check its size against the reading limit on every write and fail before the limit. Before shortening, copy the full text to a dated, linked archive; the entry counts before and after match.
- Why: Text past the limit can be lost without a message, and a hasty summary loses the detail that makes a lesson usable.

### L-1365 must When you take a backup before a pause or a risky step
- Check: Extract it to an empty folder and compare every file with the original. Print the folder that was compared, the number of files and the mismatches; only zero mismatches is a pass.
- Why: A listing shows names and not usable data, so a damaged or partial backup is found only when it is needed.

### L-1366 must When you back up local commits as a repository bundle
- Check: Test whether the clone is shallow; if it is, save a full archive or patches instead. Restore the backup in an empty directory and record that the commit or tree id is equal.
- Why: A bundle from a shallow clone can pass its own verification and still be impossible to restore alone.

### L-1367 must When a hand-off, runbook or script needs access to a protected system
- Check: Write only where the secret is stored and pass it through the environment. Scan notes, scripts and repository configuration for secret patterns before saving; remove each hit and open a task to revoke it.
- Why: A secret written once stays readable in notes and configuration long after people believe it was removed.

### L-1368 must When you set up a backup or move project content to a new location
- Check: Keep a list of the paths that matter, including the resume document and files that others only point to. The restore check looks for each one in the copy and fails when any is absent.
- Why: A check that tests one sample file stays green while the file needed to resume was never copied.

### L-1369 must When work resumes in a clone that has been idle
- Check: Fetch first and record the ahead and behind counts and the common ancestor. Publish nothing until the clone holds every upstream commit; answer a rejected push with a comparison, never directly with a forced push.
- Why: An old clone looks clean and complete, and a forced push from it erases newer commits and tags.

### L-1370 must When you write a record id in a hand-off, runbook or cleanup step
- Check: Write each id with the environment it belongs to. Each cleanup or deactivation step confirms the record's name in the target environment before it acts.
- Why: Environments number their records independently, so a step meant for one environment can change an unrelated record in another.

### L-1371 should When a hand-off, runbook or task instruction names a commit to merge, build or deploy later
- Check: Resolve it to its full commit id when you write the note. A search of the runnable steps finds no branch name and no parent-relative reference as the target.
- Why: A relative reference can point to something else after the next fetch, so unreviewed work gets merged.

### L-1372 should When a hand-off note or status message says that something was verified
- Check: Open the record it cites and confirm that it exists and states a clear result. Read the state of branches and change requests fresh, not from the note.
- Why: The claim can outlive its evidence or come before it, and the cited report may never have existed.

### L-1373 should Before you package project history, notes, logs or evidence for another person
- Check: Scan the contents for live secrets, inside archives too, and redact them. A different reader rescans the final package, and every secret found has a rotation item.
- Why: Working notes collect passwords, and a single pass misses some of them, above all inside archives.

### L-1374 should When you write the open items of a hand-off or checkpoint
- Check: Write an entry or the word none for each: keys to rotate, logs to delete, unverified cases, promises to others, procedures about to run for the first time, stale branches, remote leftovers.
- Why: No test brings back a security follow-up or a promise to another person, so it is forgotten.

### L-1375 should When a session starts or resumes on a product that depends on scheduled jobs
- Check: For each job the product depends on, compare the output of its last runs with what was expected. Put this in the first status note; a failing job comes before other work.
- Why: An important job can keep failing unnoticed while effort goes into less important work.

### L-1376 should When a hand-off contains deployment scripts or running services
- Check: Include two tables: each script marked safe or unsafe to run a second time, and each externally reachable service with whether it still uses default credentials.
- Why: Authors tend to leave both out, so the next person reruns an unsafe script or an exposed service stays open to anyone.

### L-1377 should When a decision, commit, deployment, measurement, test result or worker's report has just arrived
- Check: Before the next action, add a dated line to one running log on disk with exact ids, paths and source. During active work, refresh a short block with goal, position, running work and next command at a fixed short interval.
- Why: A session can end without warning, and whatever lived only in the conversation must be worked out again.

### L-1378 should When a worker, script or test run writes a result or log to a temporary folder
- Check: Copy reports, raw logs, prompts, scripts and full results to a durable folder as each appears. At a checkpoint a script finds them without a fixed run id, prints the count, and fails if it finds none or a cited path is temporary or missing.
- Why: Temporary folders are cleared without warning, so conclusions lose their evidence and checks cannot be run again.

### L-1379 should When you resume work from a written hand-off or checkpoint
- Check: Before starting work, compare the recorded branch tips, version and uncommitted files with a fresh fetch, and correct the note. Re-check any other recorded fact only if the next decision depends on it and it may have changed.
- Why: Recorded state goes stale and leads to work on the wrong base, while re-checking everything delays the work without changing a decision.

### L-1380 should When one task of a long run is finished and the next is about to start
- Check: Make one commit per finished task on the working branch and push at each safe point. Save a snapshot of unfinished work; the resume note names the newest commit and the newest snapshot.
- Why: Work held only in a working tree is destroyed when the session or the computer crashes.

### L-1381 should When you write a resume note while work stays uncommitted or a process must stay up
- Check: Open the resume note with each tree, its commit id, its counts of staged and modified paths, the commands that must not run there (hard reset, clean, whole-tree checkout), the protected processes and the backup path.
- Why: One routine cleanup command in the next session can erase a large amount of unsaved work.

### L-1382 should When you are told to pause or stop, or the session must end while work is still running
- Check: In order: read each worker's progress from disk, stop it, look for leftover processes, commit unfinished work marked unverified, back up local commits, write the resume note, report. End with none of your local processes running.
- Why: A partial stop leaves work running unnoticed or leaves uncommitted work unprotected.

### L-1383 should When the user makes a decision, or you choose between alternatives
- Check: Before the next action, add a numbered entry to one decisions file: date, exact words or options, choice, reason, and the entry it replaces. Any task instruction that relies on the decision names its entry.
- Why: A decision kept only in a conversation is lost to the next session, which contradicts it or asks again.

### L-1384 should When a review, investigation, incident or merged change establishes a lasting fact
- Check: Add it to the shared project reference at once, dated and with a source pinned to a commit, and mark what it supersedes. The closing checkpoint lists the entries updated or says nothing new.
- Why: Knowledge left in one session's report is not seen by the next session, which has to discover it again.

### L-1385 should When an index or another file still points to an older resume note, revision or project state
- Check: Keep a list of the files that point to the resume note, and update the log, the note, the index and every pointer in one step. A search for the old name or revision then finds only text marked as history.
- Why: A new session may enter through any pointer, and a missed one sends it back to outdated work.

### L-1386 should When work stops or moves to another session and must be resumed from a written note
- Check: Write one resume file from a fixed template: environment state, running work, stopped workers, limits, access steps, open user decisions and actions, and resume steps with exact commands and success checks. Put none in any empty section.
- Why: The next session sees only what is written and takes a missing section to mean that nothing is open.

### L-1387 should When a plan relies on a note that says something is live, running, locked or blocked
- Check: Check the claim with a read-only probe or the current code, and put the dated reading beside it in the plan. Correct an outdated note where it stands, and mark any statement you could not verify.
- Why: Notes keep sounding current after the facts change, so work is planned around blockers that are gone.

### L-1388 should When a pause or hand-off interrupts workers or leaves changed files unfinished or untested
- Check: Give each changed file and worker task one state: not started, written but not run, compiled, run with its test count, or committed. Save partial worker output marked unreviewed, and list the test suites that were not run.
- Why: The word written is easily read as working, so code that never compiled is taken as done.

### L-1389 should When you store or repeat a figure, a status or a restriction that rests on a measurement
- Check: Store it with its date and its commit or source. Before you repeat it, measure again on the current revision and show the new value; keep the old one only as history.
- Why: The data behind a fact changes underneath it, and the old figure or restriction keeps being repeated as current.

### L-1390 should Before you follow an instruction, choice or permission that appears only in your own notes
- Check: Trace it to the words of the person who decided it or to a decision record. In a hand-off, mark every such item as a decision or an assumption and give its source.
- Why: An assumption that is copied from note to note starts to look like a decision.

### L-1391 should When a hand-off states a commit, version, port or service state that the next reader will rely on
- Check: Start with a table of about ten commands and the result each should give: commit, clean tree, artefact hashes, versions, ports, services. Run every line exactly as written before you close.
- Why: A hand-off can become false soon after it is written, and only running commands shows it.

### L-1392 should When you rely on a tool's automatic snapshot of branch and file state to save your work
- Check: Before the current phase of work ends, add by hand what it does not capture: the reasoning, decisions between workers, checks made in person and steps held back on purpose.
- Why: Partial coverage reads as complete coverage, and a decision can then exist nowhere on disk.

### L-1393 should Before you edit a shared knowledge file that no version control tracks
- Check: Copy it under a dated name first. After the edit, compare the two versions and keep the copy until only the intended lines differ.
- Why: A bad edit misleads every later session, and there may be no earlier version to restore.

### L-1394 should When you are about to stop after changing files or state
- Check: Compare the times of the last changing command, the last log entry and the last hand-off update. If the log or the hand-off is behind, an automatic check blocks the close once until it is updated.
- Why: Upkeep that depends on memory slips, and the next session resumes from a record without the newest changes.

### L-1395 should When work pauses while a remote job is running or queued
- Check: Leave the job only if it has its own time limit, cleanup and saved output, and the resume note says where it runs and the exact command that collects the result. Stop any other job.
- Why: Killing a bounded job wastes its progress, and the result of an unrecorded one is lost.

### L-1396 should Before the first action of a new or resumed session, above all a push, review or deployment
- Check: Complete a start checklist: current date and time, newest resume note, project context, and the full text, not a summary, of each rule that applies to the step.
- Why: A session that acts before reading publishes changes that break rules already written down.

### L-1397 should When work spread over several branches pauses or is handed over
- Check: Give each open branch one line in the resume document: its revision, what is proven and what is not. Add the merge order.
- Why: Proof state across many branches cannot be rebuilt from memory, so work is repeated or trusted without evidence.

### L-1398 should When work pauses while later steps still wait for an earlier step that is not finished
- Check: Open the resume section with a table of each unfinished prerequisite: status, what depends on it and when it expires. Every later step names the prerequisite it waits for.
- Why: A later step cannot start while an earlier one is unfinished, and the next session waits for it without knowing why.

### L-1399 should When a hand-off relies on a schedule, temporary folder or id that disappears with the session
- Check: Move each one into the project, or record the exact command that creates it again. From a fresh session, every listed path opens and every listed command runs.
- Why: Things tied to a session disappear with it, and the resume then fails.
