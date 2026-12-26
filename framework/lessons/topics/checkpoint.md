# checkpoint
Question: none; phase topic of CCP
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0569 must Before a session pauses, hands off or moves to another computer while commits may exist only locally
- Check: Ask the remote which heads it holds. Put every commit and stash it lacks in a bundle outside the repository and scratch space, verify the bundle, and record its path, branch, commit and base in the resume notes.
- Why: Unpushed work has one copy, and a stale tracking reference can make it look as if it was pushed.

### L-0570 must When writing a script that collects or backs up logs, transcripts or evidence
- Check: The script finds its sources at run time, prints the list before copying and exits with an error when the list is empty. No generated session, run or container identifier is written into it.
- Why: A fixed identifier goes stale, and the script reports success while it saves the wrong thing or nothing.

### L-0571 must When a script or scheduled job that saves backups, logs or evidence reports success
- Check: Print how many files the run added or changed and compare that with the source. Expected files exist, are not empty and are newer than the last run; no new files after real work is a failure, whatever the exit code.
- Why: A copy step can exit cleanly while saving nothing, and the loss is found only when the copy is needed.

### L-0572 must When a decision or an accepted fix needs a change in code or settings
- Check: Record it in a register with the commit that implements it. Every status prints the entries without a commit, and the wave does not close while one has neither a commit nor a place in the next scope.
- Why: Approval looks like progress, so the change can be dropped while the old behaviour keeps running.

### L-0573 must When a checkpoint, hand-off, log or report has to mention access
- Check: Name the place where the credential is kept, never its value, and mask any code or token in quoted text as it is recorded. Scan the notes for credential shapes before each save and refuse the save on a match.
- Why: Notes are copied, backed up and read by later sessions, so a credential written there stays readable.

### L-0574 must Before the last checkpoint of a wave is dispatched
- Check: Search every worker report, progress file and returned message for deferred, later, not started, follow-up, out of scope and to-do. Each hit has a backlog id named for its effect on the user, or a recorded decision to drop it.
- Why: A deferral that stands only in a worker message is missed, and the work is presented as finished.

### L-0575 must When a repository has no remote configured
- Check: Back it up to another disk or computer after each new commit and while it holds uncommitted work, and restore-test each backup. Report any repository without a remote that the backup list does not name.
- Why: Work that exists on only one disk is lost with that disk.

### L-0576 must When a secret has appeared in a conversation, log or file
- Check: Open a tracked item for its replacement with a deadline and a responsible person, never quoting the value. It blocks the next release that uses the secret and closes only on recorded proof that the old value is refused.
- Why: A reminder is easily carried from one hand-off to the next while the exposed secret stays in use.

### L-0577 must When another team must act before a known expiry or risk date
- Check: Record the request with the responsible team, the risk date and an earlier follow-up date. Close it only after checking the effect at the target, and name that check.
- Why: Sending a request changes nothing by itself, and one that is never acted on becomes an outage.

### L-0578 should When work runs for hours or pauses while the working tree holds uncommitted changes
- Check: Save tracked edits as a patch and new files as an archive outside the repository, and check that both together match the version control status. The checkpoint names the newest copy and its base commit.
- Why: One ordinary command or an unexpected shutdown can destroy unfinished work, and a patch alone misses new files.

### L-0579 should When a closing report or hand-off says untested, not verified, unknown or could not prove
- Check: Link each such statement to a backlog item with a responsible person and a date, to a named check that blocks the release, or to a recorded acceptance by the user. Do not close while one has no link.
- Why: A caveat that nobody is responsible for is never resolved, and a serious defect ships behind it.

### L-0580 should When you write a checkpoint, hand-off, status line or table of workers
- Check: Copy each changeable fact from a command output or result file read in the same step, not from memory: full commit ids, the status of every working tree, open requests and runs, test results, and the state of each worker.
- Why: Notes written from memory name an old commit or call finished work pending, and the next session acts on it.

### L-0581 should When work that used personal data or raw data with credentials is closed or handed off
- Check: List every folder that still holds such data with its path, kind of content, responsible person and expiry date. Ask before deleting, and record a decision to keep or delete for each row.
- Why: Sensitive leftovers are forgotten and stay on disk with nobody responsible for them.

### L-0582 should When writing the opening of a hand-off or checkpoint that a new session will start from
- Check: Open them with read-only commands, each beside its expected value: branch, head, unpushed commits, tree state, test count, services. Tell the reader to stop on any difference, then list the files to read in order and the one next step.
- Why: Without expected values, a new session continues from the wrong branch, build or services and misreads results.

### L-0583 should When a worker or phase finishes with logs, pictures or scripts in temporary storage
- Check: Copy them to the evidence folder of the wave before the report, and cite only durable paths. The copy script runs at the end of each phase and prints what is still missing from the durable folder.
- Why: A cleanup or restart wipes temporary storage, and only the conclusions survive without their evidence.

### L-0584 should When a wave closes and its resume notes are written
- Check: The wave stays open until its completion report exists and the resume notes are checked against the current tree: no step calls finished work open, and each resume command would run as written.
- Why: People trust a resume note, so an outdated one repeats finished work or gives a command that fails.

### L-0585 should When a finding will not be fixed in the wave that found it
- Check: Give its backlog entry an id, the evidence, the agreed action, the target wave and the date it was raised. The wave does not close while an entry lacks one of these fields.
- Why: A deferral without a target is indefinite, and one without a date cannot be aged.
