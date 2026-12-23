# cleanup
Question: none; phase topic of CL
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0536 must When a cleanup tool calls container storage dangling, unused or reclaimable
- Check: List each unattached volume by name, contents and project, and never run a blanket volume or system-wide prune. Remove a named volume only on a recorded decision and after a verified backup.
- Why: Reclaimable only means not attached now, so a blanket prune can destroy the databases of stopped environments.

### L-0537 must When a password, key or token appears in a log, recording, report, chat or file
- Check: Treat it as exposed even if it has expired. Delete local copies, have its owner revoke it at once, and keep a closing item with a named person open until a harmless live request with the old credential is refused.
- Why: A postponed rotation is put off again and again while anyone who can read the record can use the credential.

### L-0538 must When the original of archived or copied files is to be deleted, or is reported as deleted
- Check: In the same run, test the archive and compare it with the source: a checksum per file, equal entry counts, nothing found only at the source; stop on any mismatch. If the original is gone, compare with its stated checksums and counts.
- Why: A broken, partial or outdated archive is discovered only when the original is already gone.

### L-0539 must When a cleanup script uses a keep-list or an in-use check to decide what to spare
- Check: A missing, unreadable or blank keep-list stops the run (only a marker means none), and an unreadable in-use source spares all it covers. Paths are resolved before comparing: a dotted path or link to a kept folder is spared.
- Why: A lost list or a path written differently makes the run delete exactly what it was told to keep.

### L-0540 must When someone lends you a password or access token for one task
- Check: Keep it in an owner-only file outside the repository, never on a command line, and record its location, purpose, expiry and owner, not its value. The work closes only when it is revoked, rotated or narrowed and its file is deleted.
- Why: A reminder in a note is copied forward while the credential stays active in files, logs and process lists.

### L-0541 must When you make, or are about to restore, a snapshot or backup of work that is still changing
- Check: Label it with its commit or time, contents and layout. At the close and before any restore, compare the label with the live state; regenerate, delete or mark as never to be restored each one that is outdated.
- Why: Restoring an outdated snapshot silently removes later fixes or destroys current data.

### L-0542 must When work is reported as stopped, paused, closed or saved, with nothing left running
- Check: Sweep by process tree, session id and exact working directory, worktrees and scratch space included, until none of yours is left. Attach the listing, locks held and commits that exist only here; the receiver repeats the sweep.
- Why: A clean working tree says nothing about processes, and background helpers can outlive the work that started them.

### L-0543 must Before you delete a folder because a survey shows nothing uncommitted in it
- Check: Show three separate results per folder: it is a valid repository, it is clean, and its commits exist somewhere else. Refuse to delete when any check fails or returns an error.
- Why: A status command that fails also shows no changes, so unsaved work is deleted as if it were backed up.

### L-0544 must Before you delete a branch, even when a hand-off or cleanup note recommends it
- Check: Count the commits that the trunk does not contain and list their authors. Refuse while the count is above zero unless the user decides otherwise; record the count or the decision.
- Why: The advice may have been written without looking, and following it can delete a large body of unmerged work.

### L-0545 must When a fork, side clone or older working copy of the project is found or about to be retired
- Check: Compare it with the main repository by content, not only by commit id. List every change found only in the copy with a port or drop decision, and add a backlog entry for each port.
- Why: A fix left in a side copy looks finished while the shipped product still has the defect.

### L-0546 should When a checkout or a key file was set up on any computer during the work
- Check: At the close scan the remote address of every checkout and the download folders for credentials. Move each key to the protected secret store, take tokens out of remote addresses, and revoke any credential left in the open.
- Why: Forgotten copies of a credential stay valid long after the task that needed them has ended.

### L-0547 should When work copies real configuration or production samples for its tests
- Check: Keep the copy only in temporary scratch space, never commit it, and register its folder when it is created. The cleanup report lists every registered folder and shows that it no longer exists.
- Why: Such copies often hold live credentials that stay on disk after the work has ended.

### L-0548 should Before you list or run old tests whose saved results are kept as evidence
- Check: Point the test reporters at a scratch folder through a copied configuration, even for a run that only lists tests. The stored evidence was made read-only when its work closed.
- Why: Some test tools write output even when they only list tests, and overwrite saved evidence that cannot be recovered.

### L-0549 should Before you delete the folder of a test run, build or remote job
- Check: Read its status in the same minute: if it finished, copy its logs and result back and check the completion marker in the copy; if not, confirm that no driver process is alive. Delete in a separate, later command.
- Why: The folder may hold the only copy of a fresh result, and a combined command destroys it before anyone reads it.

### L-0550 should When you write or review a cleaner that decides by itself which leftovers to delete
- Check: Judge each item alone: keep it if pinned, in the latest hand-off, tied to a release, in use, recently used or newest of its kind. List first, recheck before each delete, and log each reason and the bytes each rule spares.
- Why: Weak checks delete work that is only paused, while too broad ones spare exactly the kinds of leftover that grow.

### L-0551 should Before you ask the user whether your own leftovers may be removed, or remove them unasked
- Check: Remove without asking only your own work that is merged or saved as a verified patch, or a rebuildable cache not in use; report what went and the space freed. Ask first about data volumes, unmerged work and anything made by others.
- Why: Needless questions slow the work, while one wrong deletion of data or unmerged work cannot be undone.

### L-0552 should Before you clear storage on a computer shared by several projects or users
- Check: List every item with its size, creator and last use before the first delete. Delete only items that carry your own mark or a recorded release from their creator.
- Why: Unused does not mean unneeded: an idle-looking folder or volume can be the only copy another project has.

### L-0553 should Before you run a clean command that also removes ignored files
- Check: Run its listing mode and put the output in the cleanup report. Copy every ignored file that cannot be rebuilt outside the repository, check the copy's size and content, and exclude those files from the real run.
- Why: The clean removes live configuration and records of which the working folder may hold the only copy.

### L-0554 should Before you stop or restart a local service stack that is meant to last
- Check: Stop it without the option that removes data volumes, or restart only the one service. Remove volumes only for stacks labelled as made for one run.
- Why: Seeded data can be impossible to rebuild, and one extra flag in a routine stop command deletes it.

### L-0555 should When a script walks a folder and deletes old files by age or name
- Check: Test it with a link that points outside its folder and a foreign file in a shared folder: both survive. It acts on regular files only, never follows a link, and enters subfolders only if it is meant to walk a tree.
- Why: A link or a broad pattern leads the sweep to files that it has no right to remove.

### L-0556 should When a delete command takes its target from a variable, a wildcard or another command
- Check: Resolve the target first and write its full literal path or name in the delete command, with no variable, wildcard or computed part. List the target again and report the removal only when the listing is empty.
- Why: An empty or wrong variable removes the wrong folder, and a refused delete is reported as done.

### L-0557 should Before you delete a scratch, workspace or cache folder that you did not create
- Check: Delete only if no file in it is open, no process works in it or names it, and nothing in it has changed for the agreed idle period; if any test fails, refuse. Always keep each owner's newest folder.
- Why: An idle but live session passes every process check while it still needs its folder.

### L-0558 should Before you purge a queue or delete shared records that others may still use
- Check: Record the data owner's approval, check for active users or consumers immediately before each single deletion, and skip and report every item that has some.
- Why: Data can come back into use between the first review and the deletion, and then it is lost for good.

### L-0559 should When a step or script is about to write files that will remain after the work ends
- Check: Register that kind of file in one project retention list with owner, purpose, location pattern, keep rule and expiry, or send the output to scratch space. A write of an unregistered kind is a finding.
- Why: Files that nobody owns are never deleted, and they pile up until the disk is full.

### L-0560 should When work that wrote temporary trees, container data or build caches closes or pauses
- Check: Remove its temporary trees, container stacks with their volumes and image-build caches; report free disk before and after and each path kept. Then remove expired leftovers of the whole project and report unregistered or over-budget ones.
- Why: Cleaning up only processes, or only the latest work, leaves data that belongs to nobody until the disk fills.

### L-0561 should When disk use keeps growing although cleanups run
- Check: List each step that creates leftovers and give its output an owner and an expiry. Then create one sample of every folder shape the project produces, hidden and nested ones included, and confirm that the cleaner removes them all.
- Why: A cleaner that skips some folder shapes never catches up with the steps that create the leftovers.

### L-0562 should Before you stop a leftover or unexplained process
- Check: Record its id, exact working directory, full command line, age, parent and whether its owner is alive. Stop that exact process or group by id, prove that it is gone, and print the processes you spared.
- Why: A loose match stops the work of someone else and can still miss the process it was aimed at.

### L-0563 should When a test run or container stack is reported as stopped or torn down
- Check: Count everything that carries its name, by label and by name prefix: containers, volumes, networks, images and listening ports. The report shows the count before and after, and the count after is zero.
- Why: The end of the main process says nothing about what it created, and a surviving stack holds ports the next run needs.

### L-0564 should When cleanup meets a server, tunnel or daemon that may be meant to keep running
- Check: Check it against a register of services meant to keep running, and check whether a service manager owns it. Mark each candidate in the report as leftover, registered or managed, and stop only leftovers.
- Why: A process list alone cannot tell a leftover from a service that other work needs.

### L-0565 should When a project creates checkouts, dependency folders or test output for each parallel task
- Check: Clean them with a script that runs on a schedule and when work starts. It lists by default, skips active and protected work, archives and verifies unlanded branches before deleting them, and keeps a log.
- Why: Checkouts grow until they fill the disk when cleanup depends on someone remembering it.

### L-0566 should Before a cleanup rule deletes, shortens or summarises a folder of kept output
- Check: Give each kind of folder a default retention period and list every tool that reads it. Cleanup reports any folder that has no entry and changes none whose readers are unknown.
- Why: Without a list of readers, cleanup breaks a tool that relies on old results; without defaults, output grows without limit.

### L-0567 should When a cleanup rule exists only as text, or the same kind of leftover keeps coming back
- Check: Cover each returning kind with automation: a warning when it is written, a report when work starts, a record when work ends, and a scheduled sweep as backstop that has a listing mode and spares files in use.
- Why: People who follow the written step still leave behind every kind of leftover that the step did not name.

### L-0568 should Before an automated cleanup deletes caches or build output
- Check: Find the working folder of every live process, map it to its project root and skip that project. Test it with a server started through a wrapper: its cache stays, and the log lists skipped and cleaned paths.
- Why: A tool started through a wrapper is invisible to a match on process names, so its cache is deleted while it runs.
