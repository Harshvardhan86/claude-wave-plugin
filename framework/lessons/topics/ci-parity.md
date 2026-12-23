# ci-parity
Question: Will this wave push commits to a remote that runs automated checks or a deploy?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0434 must Before you push a commit to a shared branch or report that work is done or a codebase is green
- Check: Install and build the exact commit in an empty folder with only the pipeline's own steps; run unfiltered every suite found in the pipeline definition, package scripts and test projects. Attach a tally per suite; a gap or failure blocks.
- Why: Leftover files and suites that nobody listed let one computer report a pass while the main branch is broken for everyone else.

### L-0435 must When you add a test runner or suite, change which jobs run, or find a suite that no gate starts
- Check: Compare the test files on disk with those each automatic gate executes, in a table of suites against gates. Attach every suite without a gate and fix its failures in the same change, or retire it by a recorded user decision.
- Why: A suite that runs only when someone remembers goes red unnoticed, and part of the product is verified by nothing.

### L-0436 must When a plan relies on hosted checks to protect the main branch or a release branch
- Check: Query the live branch rules and attach the list of required checks and who can bypass them. For each check record its start events, last pass and runs on the head commit; no passes, no runs or not required is a finding.
- Why: A check that never starts or is not required blocks nothing, so a failing change can be merged.

### L-0437 must When the user accepts a known failure or a skipped step
- Check: Store the decision in a file that names the test or step, the commit and the purpose. A script refuses it for any other commit or failure and derives a separate verdict, passed with waivers; nobody writes a pass by hand.
- Why: A pass written by hand hides the exception, and an open-ended waiver silently covers later code.

### L-0438 must When a gate or pipeline stopped at a failing step, so that the steps behind it did not run
- Check: Mark every step passed, failed or not reached. Run each unreached step on its own before the result is accepted or waived, and after the repair complete one run from the first step to the last.
- Why: A step that always fails early hides that the steps behind it have never run, so a defect they would catch can ship.

### L-0439 must After a merge or a re-assembled branch, before you rely on it or merge the next one
- Check: Compare the tree id of the merged result with the tree id that passed the gate and record both. If they differ, rebuild, run the whole suite on the merged commit and assign each new failure to the merge that caused it.
- Why: A merge can combine code that no gate ever ran, while the report still quotes the result of the branch.

### L-0440 must When a green check or pipeline run is cited as proof for a merge, release, publication or deployment
- Check: For the exact commit, list each required job, what starts it, the suites its log shows and its own result; skipped or tolerated means not passed. Run missing suites locally and confirm a delivery at its destination, for example by checksum.
- Why: A green result can hide skipped jobs, missing suites or a delivery that never took place.

### L-0441 must Before re-running only the failed jobs of a hosted pipeline run
- Check: Start a complete new run on the same commit instead, and quote the error that made it necessary. The accepted evidence is one run whose jobs and input artefacts all belong to the same attempt.
- Why: A partial re-run mixes results and artefacts from several attempts, so it can pass on output of another build.

### L-0442 should When a gate relies on tests or a development build, or a merged candidate is called ready
- Check: Delete the old output and run the exact release build from a clean tree at the candidate commit. It passes only with exit code zero, no errors and new output of plausible size; keep the log with the commit id.
- Why: Tests can stay green while the release build fails or writes nothing.

### L-0443 should When one repository pins a commit of another repository
- Check: Push the dependency first and confirm that the pinned commit exists on its remote. Only then push the repository that points to it, and run the certifying gate from a fresh clone of both.
- Why: The gate is green because the local clone holds the missing commit, while nobody else can build what was shipped.

### L-0444 should When only tests picked from changed files have run before a merge, push, release or final sign-off
- Check: Run every part of the suite and the full end-to-end run, and confirm that a full-run record exists for the exact tree. A change to test infrastructure, build settings or dependencies always needs the full run.
- Why: A selection is an estimate, so tests broken by an indirect change in behaviour go unnoticed.

### L-0445 should When a release waits for approval
- Check: Compare the commit id of the release with the one in the finished gate result, and refuse when they differ or the gate still runs. An earlier approval is a dated exception that lists everything not yet run.
- Why: The release otherwise gets approved on the result of its parent commit, or while its own tests are still running.

### L-0446 should When a plan says which branches or commits a release candidate must contain
- Check: Before the push, test by command that each planned commit is an ancestor of the candidate and that the merge order matches the plan. One missing commit stops the push.
- Why: A green gate cannot tell anyone that an intended change was never merged.

### L-0447 should When test shards are defined or changed, or test files are added
- Check: Match every test file against the shard patterns with a script kept in the repository. The script fails when any file is unmatched or assigned to more than one shard.
- Why: Files outside every shard never run while the gate stays green.

### L-0448 should When a gate tool records a pass that a later release step will trust
- Check: Write the pass record only after a complete run, with the tree id and the checksum of the gate script in it; a filtered run gets none. The release step compares both values and accepts no other evidence.
- Why: A partial or outdated run can otherwise unlock a release.

### L-0449 should When a script works out which tests a release needs from the changed files
- Check: Use the version that runs in the target environment as the base, not the previous commit. Accept test results only from a green gate on the same tree id, and reject records from any other source.
- Why: With the previous commit as the base, a small follow-up commit hides all the untested changes behind it.

### L-0450 should When a build or release script prints one overall verdict
- Check: Make the script compare the gates it ran with the gates found in the repository and print the difference. It reports a full pass only when nothing is missing; otherwise it fails or names the skipped gates.
- Why: A gate that did not run looks the same as one that passed, so the defect it would have caught ships.

### L-0451 should Before a push to a remote that runs hosted checks or a deployment
- Check: Commit first, then run every hosted job and the deployment assembly locally on that commit, on real input and not only fixtures. Push only with a stored pass record that names the commit id and every job; add no commits during the run.
- Why: Faults are otherwise found one slow hosted run at a time, and an untested push can go straight to a deployment.

### L-0452 should When two or more open branches overlap or will merge close together
- Check: Build one combined tree from the latest commit of each branch and run the full gate on it. Merge only the commits that run covered, and confirm that the final tree id equals the tested one.
- Why: Branches that pass alone and merge without conflict can still fail together, and nobody sees it until all are merged.

### L-0453 should When a required check blocks a merge and the check itself seems broken
- Check: Show the user why it fails and what was proven locally, then wait for a recorded decision; never force the merge or grant yourself that right. At the second override of the same check, repair it before the next merge.
- Why: Forcing the merge removes the protection exactly when it reports something, and real failures hide behind the excuse.

### L-0454 should When a check runs only on the version tag or after publishing
- Check: List all checks that the tag or the publication triggers and give each a dry run on the release commit first. Refuse to publish while any of them fails.
- Why: A check that first runs on the tag can only report a failure that is already public.

### L-0455 should When you write, change or rely on the local equivalent of the hosted pipeline
- Check: Map every hosted job and step to its local counterpart, packaging included, and run each with the same tools present and missing. The local script fails when a hosted step has neither an entry nor a written reason.
- Why: Each gate can miss checks that the other runs, so a pass on one does not mean a pass on the other.

### L-0456 should When a local run is offered as proof that a gate, hosted job or hosted build will pass
- Check: Run the gate's own command with the same options, exclusions, splits and worker count, in the pipeline's build image or with equal tool versions. Record command, versions, tally and exit code, judge by the exit code and list differences.
- Why: A different command can skip the very check that fails, and a newer local toolchain accepts code that the pipeline rejects.

### L-0457 should When a clean lint, type or repository-wide check is cited, or a folder or package is added
- Check: Compare the file list each tool resolves with the tracked source files of every package, tests included. Add each uncovered folder to a check, or list it as an exception with a reason.
- Why: An excluded folder or a package missing from a list makes a check exit clean while it reads nothing there.

### L-0458 should When a release changes behaviour and some test suites run only on a schedule
- Check: List the suites that no release gate runs and search them for the changed behaviour. Run the matches, or the whole scheduled job, on the candidate commit before you publish, and record the result.
- Why: The release passes every gate, and the next scheduled run fails on tests that still expect the old behaviour.

### L-0459 should When only a repository hook stops people from merging a branch without a recorded test pass
- Check: Run a guard command that refuses the merge without a valid pass record for the exact branch head, and put its output in the merge report. Keep the hook as the second line of defence.
- Why: Fast-forward and squash merges can skip the merge hook, so a hook alone lets unproven work through.

### L-0460 should When a gate script sets a variable or flag that turns off a build step, such as post-build tests
- Check: Skip a step only through an explicit, named option, never as a side effect of another setting. Keep one mandatory run, on the commit that ships, in which every step is active.
- Why: A trick that silently disables a step also hides its failures, so the people who receive the build meet them first.

### L-0461 should Before you start a gate run, above all when an earlier run was stopped
- Check: Confirm that no child process of the earlier run remains. Then run in a separate checkout at an exact commit, with old build output removed, and write to a log whose name is unique to the run.
- Why: A leftover process can write into the log of the next run and show a failure the tested commit cannot contain.

### L-0462 should Before a feature branch merges into a release or integration branch
- Check: Require a recorded pass of the whole suite whose tree id equals the tree of the branch head; refuse a filtered run. Start that run beside the review phases, as soon as the code and fix commits have landed.
- Why: The failures of the branch otherwise appear first in the release gate, where they block everyone.

### L-0463 should When a split test suite runs both locally and on a hosted service
- Check: Generate the split from one test list and one part count, and read it in both places. A test proves that both plans are identical and complete; a run with another part count never writes a pass record.
- Why: Tests that share state depend on their neighbours, so a local pass with another grouping predicts little.

### L-0464 should Before a push, if any test fails, even one that looks older than your change
- Check: Record for each failure its cause and whether it is new or older, then fix the code or the outdated test. A pre-push check reads the results for that commit and refuses the push until the count is zero.
- Why: A recorded failure that blocks nothing is postponed, hides real regressions and keeps the shared branch red.

### L-0465 should Before an integration branch enters its full gate, or when tests are picked by affected files
- Check: Keep a named list of every check that reads the whole tree: complete lists, guards, pinned values, test timing tables and job maps. Run the list on the merged commit at each integration and record the pass for that commit.
- Why: A filter by affected files skips the tests that read the whole tree, so gaps appear only in the full gate.

### L-0466 should When a commit or merge request says that a platform, variant or package was not built or run
- Check: Add a compile check for it, or a backlog entry with a named person, before the merge. Search commit messages and merge descriptions for 'not covered', 'not built' and 'not run'; each hit has a check or an entry id.
- Why: The main branch stops building on that platform, and later changes show failures they did not cause.
