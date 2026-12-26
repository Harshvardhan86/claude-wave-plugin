# deploy
Question: Will this wave's result be deployed to a running environment that people or other systems use?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0467 must Before a release goes live behind a content cache
- Check: Read new assets from the local build or directly from the server behind the cache, never through the public address. Search deploy scripts, smoke tests and negative checks for public requests that run before the swap.
- Why: The cache can store the fallback answer under the new address and keep serving it after the release.

### L-0468 must When a deploy, restart, publish or merge job has just reported success
- Check: Ask each target itself for its version, or for a string that exists only in this change, and compare it with the build; any difference fails the release. Confirm beforehand which location each target pulls from.
- Why: A job can succeed while the old process keeps serving, or publish to a place that no target reads.

### L-0469 must When a release candidate is put forward for approval
- Check: List the commits in both directions between the live build and the candidate. The approver sees what is added, what is dropped and which settings change, with a written reason for each dropped commit.
- Why: A candidate from another line of history can silently withdraw live features and fixes.

### L-0470 must Before code, a container, a service definition, configuration or a command changes production
- Check: Use only the approved deploy script: it takes files from one full commit id on the protected main branch and refuses a working copy, branch name or unmerged branch. Nobody runs ad hoc write commands on a live host; reading is allowed.
- Why: An unmerged source can remove earlier fixes from the live system, and an ad hoc change is neither reviewed nor repeatable.

### L-0471 must When a web server has a catch-all route or fallback page behind a cache
- Check: Exclude asset paths from the fallback. Request an invented asset name on the server itself and expect 404 with no-store; an unknown page route still gets the fallback page.
- Why: A fallback page returned for a script can be cached as that script, and browsers then receive a page instead of code.

### L-0472 must When checking that a deployed page, asset or interface document is reachable
- Check: For a file, compare its hash; for a page, request it without following redirects, then check content type and known rendered text in a real browser. Include a made-up address that must fail the same check.
- Why: A fallback route or a redirect answers with a success code and the wrong page, so a missing file counts as deployed.

### L-0473 must When you change a file or a setting directly on a server
- Check: Commit the same change to the main branch at once and compare the deployed file with that commit. The next deploy is blocked while an unmerged difference remains.
- Why: The next deploy silently restores the old version, and the fault returns.

### L-0474 must Before you deploy to a host that others can change or edit by hand
- Check: Hash each deployed file and name the commit it matches, searching all branches. Stop on a file that matches no commit or an unexpected one, and record its content in the main branch first.
- Why: A normal deploy can undo live work that was never merged.

### L-0475 must When a build has passed staging and is about to be promoted to production
- Check: On staging, restart that exact build, walk every documented user flow as a first-time user, and record each outcome with the digest. The production deploy needs this record and refuses any other digest, even a rebuild of the same commit.
- Why: A rebuilt artefact is untested, and a walk done only after the release finds its defects in front of users.

### L-0476 must When a deploy mirrors a folder with deletion or replaces the whole target
- Check: List the paths that exist only on the target, such as logs and runtime data, and exclude them in a preserve list covered by a test. Read the planned deletions in a dry run before publishing.
- Why: A wipe-and-copy removes data and hand-placed content without a warning, and the service may not start again.

### L-0477 should When you write the last step of a deploy script
- Check: After the health check the script itself writes the full live commit id to every record that later steps read, such as the deploy log or a comparison baseline. A failed deploy leaves all of them untouched.
- Why: A stale or hand-kept record makes later comparisons and test selection start from the wrong version.

### L-0478 should When you add or edit a post-deploy check that reads a log, a metric or a query result
- Check: Confirm that the source it reads exists in the live configuration, and show the check passing on a healthy system and failing on a deliberately broken one. Empty or unreadable output counts as a failure.
- Why: A check that never received its input looks like a clean result, and one that fails on a healthy release gets ignored.

### L-0479 should Before a deploy replaces a live service or web application of which no baseline is recorded
- Check: Record the live version, key file hashes and, if it holds data, record counts per key table. Afterwards show the new commit, hashes that match the verified build and an explanation for every changed count.
- Why: A release can report healthy while it serves the old files or after it has lost records.

### L-0480 should Before a release or a risky data step that relies on a backup
- Check: Restore that exact file into a throwaway instance and compare the row count of every table with the live data. Remove one row from the copy to show that the comparison can fail.
- Why: A file with a checksum does not prove that the data can be recovered.

### L-0481 should When a release plan or script says how to roll back, in words or as a command
- Check: Name the exact build id to return to, never a generic undo; confirm that it still exists and when it expires. On a copy, apply, roll back and compare with a snapshot; a refused restore request must be reported.
- Why: A rollback that is not a true inverse, or whose target is gone, adds a second fault during an incident.

### L-0482 should When a release completes while other release requests still wait for approval
- Check: Compare the version each waiting request would install with the live version. Reject or expire every older one, unless the request states that a rollback is intended.
- Why: An old request left in the queue becomes an unintended rollback the moment someone approves it.

### L-0483 should When an upgrade keeps the existing configuration file or skips releases
- Check: Generate the list of required settings from the code of the target version and compare it with the live file. The deploy script exits non-zero and names each missing setting.
- Why: A newly required setting never reaches the host, and a feature or restriction fails with little or no warning.

### L-0484 should When a deploy copies selected files or services instead of the whole build
- Check: Generate the list from the imports of every entry point, scheduled jobs included, and compare it with the target. Deploy a missing module before or together with the files that load it.
- Why: A list kept by hand misses a new shared module, and a background job stops at its next run without an alert.

### L-0485 should When a release step takes a change-request number, commit, tag, version or run id as input
- Check: Read it back at its source before acting: state, base and head of the change request, and that the merged tree equals the reviewed tree. A correct format is not proof.
- Why: A mistyped but well-formed value passes a format check and releases something nobody checked.

### L-0486 should When a dry run of a release script is offered as evidence
- Check: Confirm that it ran on the final commit and executed every precondition, stopping only before the irreversible call. Find the line where it exits and list the steps it did not exercise.
- Why: A dry run that exits before the checks gives confidence although nothing was evaluated.

### L-0487 should When a feature works only after a data load, an import, a job or a switch
- Check: List each enabling action as a numbered release step: dry run, apply, count the live successes. Keep the release open until every step has a recorded result and the count is above zero.
- Why: The code is live and the release is called complete, but users have nothing because the feature was never enabled.

### L-0488 should When a deploy or a signed-in check needs a production credential
- Check: Read it from one file that version control ignores, on the computer that runs the deploy; never put it in a pipeline, commit or message. Afterwards search logs, reports and staged files for the value and find no copy.
- Why: Each extra copy of a powerful credential widens the group that can use it.

### L-0489 should When a guard is meant to stop writes to production, or a new route to production is added
- Check: Try one test write through each route and client, scripts and indirect connections included, and see each one refused. Also run one harmless command that only mentions production and must pass.
- Why: An indirect route can make production look like a local address, so real writes pass while the guard stays silent.

### L-0490 should When an urgent fix must ship outside the normal release path
- Check: Start from the current trunk, or from the live version if trunk holds uncleared work. Show that the difference from that base is only the fix, test that exact copy, and merge the fix afterwards.
- Why: A stale base replaces newer production code, and an uncleared one publishes work that is on hold.

### L-0491 should When a deploy script needs to know the previous release
- Check: The script reads the running version from the live system just before its first change and saves it as the rollback target. A second run after a partial swap leaves that record unchanged.
- Why: A target kept by hand or worked out late can point to something other than the last good release.

### L-0492 should When a release report says that no live commit or fix will be dropped
- Check: Check that the baseline id in the report equals the version id read from the target itself. Refuse the approval when they differ.
- Why: A wrong baseline gives a false all-clear, which is worse than a report that lists too much.

### L-0493 should Before you deploy or configure an environment that has external connections
- Check: A deploy guard compares every external endpoint with the list allowed for that environment and stops on a mismatch. Prove it with a wrong endpoint in each direction: test to live and live to test.
- Why: One wrong endpoint writes test data into a live system or sends real work to a test system.

### L-0494 should When a deploy changes a route, a service or an access rule
- Check: Map each shipped change to a named post-deploy probe of that surface. Record the probe failing on the old build and passing on the new one; report a change without a probe as unverified.
- Why: A check that does not touch the changed surface passes equally for a deploy that silently did not apply.

### L-0495 should When a new container image has been rolled out
- Check: Confirm that every running instance has the new tag and a recent start, that its environment variables match what the new version expects, and that the logs since the restart show no new errors.
- Why: A finished rollout command proves none of these, so an old or misconfigured instance can keep serving.

### L-0496 should When a deployed service depends on a native library
- Check: Make the smoke test perform a real call through that library and block the deploy on a loading error. A health endpoint or a list of installed modules is not proof.
- Why: Health checks and module listings stay green while the library cannot load, so a broken build is released.

### L-0497 should When you hand over an approval, merge or deploy script for someone else to run later
- Check: Before its first action the script confirms that the item is open, is at the expected full commit id and has passing checks. Otherwise, or when no checks are reported, it exits non-zero and changes nothing.
- Why: A delayed run can approve or merge a commit that nobody reviewed.

### L-0498 should When a release may go out although some checks failed and the failures were waived
- Check: Accept the check result only if the set of actual failures equals the set of waived ones and every other job passed. Print each waiver at deploy time.
- Why: A loose match lets new failures ship under an old permission.

### L-0499 should Before publishing a build made with a flag that changes the layout of its output files
- Check: Check the built files for the property the flag should produce, such as the expected file layout, and refuse the deploy when it does not match.
- Why: A flag that was not set still gives a successful build, so the wrong output is published.

### L-0500 should When someone states that a merge or other action cannot affect the running system
- Check: List everything that could react: schedulers, services, automated jobs and scripts that read the repository. For each, give the branch or reference it reads and why it does not react.
- Why: One hidden scheduled job can turn a supposedly harmless merge into an unplanned release.

### L-0501 should When many live records must be corrected, above all records that a scheduled job writes
- Check: If a job caused it, release its fix first; then freeze a reviewed list and a snapshot. With the narrowest existing call correct and verify one record, then the rest; a trial run and the next real run of the job must leave them alone.
- Why: A broad correction has unrelated side effects, and an unfixed job silently restores the damage at its next run.

### L-0502 should Before a new or changed job writes, publishes, migrates or messages many real items
- Check: Go in stages and record each result: local proof, dry run on real input, one real item, then the rest. Start the batch only after reading the one item back at its destination.
- Why: A dry run that skips the writes cannot show an effect that appears only on writing, so a small error hits every record.

### L-0503 should Before a deploy starts that needs a login or token, for itself or for its rollback
- Check: Make one harmless signed-in call with each credential the deploy needs, including the one a rollback would use. Stop before any change if a call fails.
- Why: An expired login found halfway leaves a deploy that can be neither finished nor reversed.

### L-0504 should Before you restart, redeploy or bulk-delete in an environment that people are using
- Check: Save the running build and a data backup, with the restore command; announce the start and restart only what changed. If it is not healthy in about 30 seconds, roll back, do not debug live; then watch the logs for about five minutes.
- Why: Without a saved state and a deadline, a small fault becomes a long outage while people investigate on the live system.

### L-0505 should Before running a new or edited script that publishes, moves the main branch or pushes a tag
- Check: Someone other than the author reviews it and tries it with deliberately wrong inputs. The review record names the checksum of the script, and any later edit, even a filled-in value, needs a new review.
- Why: The faults of a release script show only in the run that cannot be undone.

### L-0506 should When release or deployment tooling that is already installed needs a change
- Check: Edit a versioned copy, test it, have it reviewed and do a trial run at the live commit; only then install it. The checksum of the installed file equals that of the reviewed revision.
- Why: An edit in place is live at once and skips every check, so a release can silently omit a required step.

### L-0507 should When a release has just gone live behind a content cache
- Check: Fetch a new asset through the public address and check its content type as well as its hash. If the type is wrong, report a cache fault that needs a purge, separately from a failed release.
- Why: A general mismatch message makes a cache fault look like a broken release and leads to the wrong repair.

### L-0508 should Before you ask for approval of a manual release step
- Check: Walk the step from start to end on a copy at the version that is really deployed. Attach the record of that trial, with the deployed commit and the result, to the request.
- Why: The live version may not allow the step at all, so an approved decision fails during the release.

### L-0509 should When a release needs or waits for the approval of a person
- Check: Name an approver before the start who is not the person who starts it. Automation supplies the evidence, a recommendation and a ready-to-paste comment, never approves or rejects, and reports that nothing was approved.
- Why: Self-approval or approval by automation removes the independent control that the gate exists to provide.

### L-0510 should When an unexpected result appears during or after a production change
- Check: Make no further change except a rollback agreed beforehand. Collect a read-only report of the measured state and the affected records, and present it before you propose a fix.
- Why: A hurried second fix on an unclear state adds a second fault before the first is understood.

### L-0511 should Before deploying to a service that has an unfixed data-loss or outage hazard
- Check: Compare the trigger of that hazard with every deployment step, including the restart and the first run, and write one line per step. Where a step matches, protect the data first or hold the deploy.
- Why: The act of deploying a repair can cause the very damage it was meant to prevent.

### L-0512 should Before you change production settings by hand, above all ones that can send messages
- Check: Get a table approved first: old value, new value, whether the change sends messages. Limit who can receive messages, then make each change and record the verified value.
- Why: A message sent during setup reaches real people and cannot be recalled.

### L-0513 should When a release goes live with a known defect that a user action can trigger
- Check: Tell the people concerned to avoid that exact action, and record who was told, when, and what ends the hold. Keep the hold as an open item until the fix is proven live.
- Why: A backlog entry does not protect live data from the next click.

### L-0514 should When you type the expected status, text or field names into a post-deploy check
- Check: Take them from a captured real response, cite it, and match parsed fields instead of lines of text. When the check says no-go, diagnose the check before you roll back.
- Why: Patterns guessed from the code fail on a healthy service, and a false failure can trigger a harmful rollback.

### L-0515 should When a deployment or admin step on a remote host lasts longer than about a minute
- Check: Run it in a session on that host that outlives the connection. Prove it once: drop the connection, see the step keep running, and see that a second start attaches to it and starts nothing twice.
- Why: A lost connection kills the step half-way and leaves the remote system partly changed.
