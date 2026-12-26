# version-commit
Question: none; phase topic of VB,COMMIT
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0391 must Before the first commit or push from a new clone, worktree, agent or automation
- Check: Set the author name and address this repository expects in the clone itself; a hook checks the effective author and committer of each commit. Before a push, confirm that the credential in use belongs to the account this remote expects.
- Why: Environment variables and shared settings silently override the configured author, and a wrong one is hard to remove from shared history.

### L-0392 must When a clone, fetch or push of a private repository needs a token
- Check: Use a credential helper or pass the token to that one command. Scan the remote addresses and settings of every clone, worktree and submodule with redacted output; revoke each token found, then scan again.
- Why: A token in a remote address sits in plain text, travels with copies and shows up in logs and error messages.

### L-0393 must Before a push, merge or release whose commits may contain secrets or personal data
- Check: Scan the message and full patch of every commit the remote lacks, plus all tags, and refuse the push on an unexplained hit. Bring cleaned work in as one new commit without the old ancestors, and push only named branches.
- Why: A push or merge carries the whole history, so data that a later commit removed is still published.

### L-0394 must When a scan, review or test report is offered as proof that a commit can ship
- Check: Each report names the full commit id it covers. Compare that id with the commit to be released; if any product file differs, repeat the step on the difference before calling the release ready.
- Why: Passing reports for an older commit are accepted while nobody has examined the later changes.

### L-0395 must When added text is checked for personal data or against a list of refused words
- Check: Include fixtures and test titles, and match refused words as whole tokens. Read each hit: keep a needed identifier as a named exception, reword prose, remove real data; then prove one text the check must block and one it must pass.
- Why: A blind replacement breaks needed identifiers, and a check that blocks legitimate terms teaches people to work around it.

### L-0396 must Before the merge command is run on an approved change request
- Check: Pass the full id of the tested and approved commit, so that the merge refuses if the branch has moved. Quote base, commit count and file count from the hosting service; stop if the base is not the real trunk or a count exceeds your own.
- Why: A late commit or a stale base otherwise lands changes that nobody tested or reviewed.

### L-0397 must When a required review blocks a merge and your account could bypass it
- Check: Ask another qualified reviewer, or get the user's recorded approval for that one merge, naming the change and the bypassed rule. Report a bypassed merge as 'not reviewed'.
- Why: A standing right to bypass turns a required review into an optional one, and the history hides it.

### L-0398 should When you commit files copied from a live system
- Check: Compare them with the main branch first, list every file with net removed lines and explain each removal by feature. Run the whole suite before the commit.
- Why: The live copy may be older than the repository, so the capture can revert finished features without any conflict.

### L-0399 should Before a merge or revert that must include or leave out specific changes
- Check: Save the current tip under a name and compute the result without touching the working tree. Go on only if the files that change against the target branch match the written list of intended files exactly.
- Why: A branch's own difference does not show what the merge will change on the target.

### L-0400 should When a deployment definition, environment file or test helper needs a credential
- Check: Read it from the environment or from an ignored file that only its owner can read, and let a secret scan of the staged files block the commit on a hit. A credential that was already committed is rotated first, then removed.
- Why: A committed secret stays in the history and is open to everyone who can read the repository.

### L-0401 should When a commit or push guard blocks your work, whether the refusal looks right or wrong
- Check: Fix what it reports; never use a skip option in any form or redirect the hooks folder. If the refusal looks wrong, ask the user, then add a named exception for that exact case to every copy of the guard and test it both ways.
- Why: One bypass silently removes every check at once, and the next person meets the same wrong refusal.

### L-0402 should When a shared feature branch is proposed for release
- Check: List every commit it holds that the release branch lacks, with author and subject. If any belongs to other work, replay only the intended commits onto a fresh branch from the release branch and run the full gate there.
- Why: A shared branch carries other people's unreviewed commits into the release.

### L-0403 should Before pushing a branch that has held back or unrelated earlier work on it
- Check: List all commits that the push will publish and name the approval or work item each one belongs to. Report any extra commit before the push.
- Why: Work that was held back on the same branch goes out together with the approved change.

### L-0404 should Before a release of a project whose fixes may sit in forks, other clones or unmerged branches
- Check: Make a table with one row per known fix: present in the code to be released, replaced, or missing and to be ported. Judge by a distinctive line or the fix's regression test, not by commit ancestry.
- Why: A finished fix can stay in a fork or branch and be missing from several later releases.

### L-0405 should When a merge reports no conflict but both branches changed the same file
- Check: List every file changed on both sides since the common ancestor and read each merged result function by function. Then run the full gate on the merge commit itself and cite its id.
- Why: An automatic merge can place a line in the wrong function and report nothing.

### L-0406 should When a runbook or note written earlier gives a merge, deployment or revert step to follow
- Check: Resolve each branch name or relative reference again and print it beside any commit id the document records. Stop on any difference until the intended commit is confirmed.
- Why: A stale reference raises no error, so following the text exactly can deliver the wrong change.

### L-0407 should When writing a merge, cherry-pick or deploy step that will run later
- Check: Name each commit by its full id. Refuse a step that names a branch tip or a position relative to one until the full id is filled in.
- Why: After the next fetch a relative reference points to another commit, possibly the one meant to be left out.

### L-0408 should When a commit message would skip automatic checks on pipeline, sign-in or deployment files
- Check: Refuse the skip marker on such files, and require at least one review before the merge. List past merges that used the marker on them and check those again.
- Why: These changes affect every later build, and the marker removes the only evidence that they work.

### L-0409 should Before you commit or back up a folder of files collected as evidence
- Check: Run a secret scan on exactly the files in that commit or backup, and refuse it without a clean result. Where the content is not needed, store the path and checksum instead of the file.
- Why: Collected files can include keys, and leaving them out of the report does not remove the stored copies.

### L-0410 should After two or more branches are merged into one integration commit, before its gate starts
- Check: Compare the integration diff file by file with the reviewed diff of each branch. A table lists each file with its source branch, and every missing or added edit has a written reason.
- Why: A merge can silently drop work or add changes that nobody reviewed.

### L-0411 should When you propose to merge a change that someone else prepared
- Check: Read their hand-off note to its end and ask them about holds and unpushed commits. Put the answers in the approval request; any 'do not merge' note stops it.
- Why: Approval is given without knowing about the hold, and an unfinished change is merged.

### L-0412 should When a web address with a signature or key parameter appears in code, logs or evidence
- Check: Treat it as a secret: redact it at once, in evidence copies too. Search all branches and related repositories for the same value, and list each place found with the person informed.
- Why: Anyone who reads the notes or an old branch can use the address without any login.

### L-0413 should When you are about to stage files for a commit
- Check: Stage each intended file by its path, or by hunk where it also holds other work; never a folder or all changes. Show that the staged list equals the written list of intended files.
- Why: A blanket add puts secrets, private notes and other agents' unfinished work into permanent history.

### L-0414 should Before a branch reset, deletion or rollback drops commits
- Check: Create a named reference for every tip that would disappear and record its id, the reason and the recovery command. On a shared branch, push the references and read each one back from the remote first.
- Why: A reset removes the last easy way back to work that may be wanted again soon.

### L-0415 should Before a tool rewrites the past commits of a clone, for example to remove a large file
- Check: Commit or copy aside every modified file, make a backup bundle and verify it, then do the rewrite in a separate clone. Refuse to start while the status listing shows changes.
- Why: Such a tool can end with a fresh checkout that discards uncommitted edits without a warning.

### L-0416 should When a clone has several remotes, or a push names a new repository or branch
- Check: List the allowed repositories and branches in a file that a push guard reads, and refuse every other target. Record separately whether approval to push is standing or for one push only.
- Why: Valid credentials also work for a wrong target, and an allowed target is not yet permission to push.

### L-0417 should When a push is rejected, a branch is behind its base, or someone suggests a force-push
- Check: List the commits and tags that only the remote has, merge them or the base in, and push normally. Force, lease-checked or not, only with the user's recorded consent for that one time, naming the branch and the commits to be discarded.
- Why: Forcing or rewriting published history erases commits, tags and reviews that other people rely on.

### L-0418 should Before a commit or change request in a project with rules for commit messages
- Check: Keep the rules, with every required and forbidden line, as a project setting that outranks any tool's default text. Check messages, staged files, branch names, tags and change descriptions against them, and fix each breach before the push.
- Why: Tools add their own default lines, and a line that reaches shared history is hard to change.

### L-0419 should Before the first commit in a new clone or worktree, or when work resumes in one
- Check: Install the project's commit and push guards as a setup step and put the installer's status output in the report. Attempt one violation per rule and see it refused, and one valid commit accepted.
- Why: Hooks do not travel with a clone, so a missing guard gives no message and every bad commit passes.

### L-0420 should Before a push that names no destination branch, or a report that a push has arrived
- Check: Name the remote, the source commit and the destination branch in the push. Then read that branch's full commit id from the server and report it beside the local id; the two must be equal.
- Why: A bare push can go to another branch or nowhere, and a blocked push can be reported as delivered.

### L-0421 should When a release or integration branch could receive a commit whose exact content was never tested
- Check: Run the verifier on the staged tree so that it writes a pass record named by the tree hash. A commit hook hashes the staged tree and refuses the commit when no passing record matches.
- Why: Under time pressure a tree that nobody has run gets committed.

### L-0422 should When a change adds new files that version control does not track yet
- Check: After staging, compare the untracked files with the change's file list: none on the list may remain untracked. Then build the committed tree from a clean checkout.
- Why: An update-only staging option skips new files silently, so the change works only in the author's checkout.

### L-0423 should When a new or repaired guard is ready while other clones or worktrees are still in use
- Check: List every clone and worktree in use with its guard version and install the new one in each the same day. Prove in each that it blocks a planted violation and lets a clean commit pass.
- Why: Bad commits keep passing through the old gap in every copy that lacks the new guard.

### L-0424 should When a fix to shared code would live only on a temporary branch
- Check: Open the change request against the trunk, with the temporary branch only as an extra target. A linked issue with a named reviewer stays open until the fix is merged there.
- Why: A fix that lives only on a short-lived branch disappears with it and leaves nothing open to follow up.

### L-0425 should Before pushing to a branch whose change request may already be approved
- Check: Read the approval state and refuse the push when an approval exists; put later work in a new request. If the approved branch must move, batch the fixes into one push and ask at once for a new approval of the new head.
- Why: A late push cancels the approval and stalls the merge, or leaves an approval on commits nobody reviewed.

### L-0426 should When another agent reports its files as finished and you are about to commit them
- Check: Run the tests, type check and build yourself on that exact tree, and record command, exit status and tree id. Read the final status line of the agent's report again at that moment.
- Why: An early success report can change to blocked later, so a commit based on it can be red.

### L-0427 should When the remote answers a push with a notice that a protection rule was bypassed
- Check: Stop pushing to that branch, tell the user which rule and branch were involved, and add it to the release record. Continue through the reviewed route.
- Why: Unreviewed work lands on a protected line, and the same rules may then block its removal.

### L-0428 should Before merging a change to a shared pipeline, package store or deployment configuration
- Check: Look up who must be told about that path, tell them, and record who was told and when. The merge waits until that record exists, even when the review is already approved.
- Why: Every team that ships through the same path is affected, and a review approval does not warn them.

### L-0429 should When the report on a branch to be merged says that some checks were not run or are pending
- Check: Search the report for words such as 'not run', 'pending' and 'owed'. Every hit needs a recorded result, from a host that can run the check, before the merge.
- Why: Checks that were never run come in with the merge and surface as a flood of failures at the final gate.

### L-0430 should When a change the user already approved for merging by name has needed further fixes
- Check: Merge without asking again once the review approval names the current head commit; the merge note cites the user's earlier approval. Every other change needs its own approval.
- Why: Asking twice wastes attention, and stretching one approval to other changes merges unapproved work.

### L-0431 should When uncommitted work is found in a clone that is not at its recorded revision
- Check: Save the changes as a patch file and as a stash, check out the recorded revision, then reapply them. The report shows branch, current revision, recorded revision and the path of the patch.
- Why: The commit can land on a stale branch and revert other people's work.

### L-0432 should When more than one change is ready to merge into the main branch
- Check: Test each change combined with the current base, merge it, and start the next only when the full pipeline that runs after the merge is green. Record that result for each merge.
- Why: When the main branch turns red after several merges, nobody can tell which of them caused it.

### L-0433 should When your own change is approved and only a standing permission covers its merge
- Check: Read approval, check results and mergeability for the current head commit and record all three with its id. If all hold, merge without asking again; if one is missing, do not merge.
- Why: A finished change that waits for a second permission goes stale and starts to conflict.
