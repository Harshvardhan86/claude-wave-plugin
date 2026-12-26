# dependency-scan
Question: none; phase topic of DS
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0275 must When an indirect dependency has a known vulnerability and its parent has not adopted the patch
- Check: Propose the narrowest override at the repository root, not a new direct dependency. Once approved, show that the lockfile resolves to the patched version and a second audit is clean, and record when the override can go.
- Why: Waiting for the parent leaves the exposure open, and an override that never took effect looks like a fix.

### L-0276 must When you scan, set up or hand over a repository, or a fetch is refused though the login works
- Check: Check every remote and submodule address and the local version-control settings for an embedded token. Report the place, never the value; switch to a credential helper and open a rotation item for each token.
- Why: A scan of files and commits misses these tokens, and a failed fetch prints the address with the token in it.

### L-0277 must When a build uses a shared pipeline, a third-party action or a base image
- Check: Pin each to a full commit hash or image digest, with the readable version in a comment. Report every tag, branch or range reference, every archived action, and every shared pipeline you own whose tags are not protected.
- Why: A moved tag changes privileged build code without a review.

### L-0278 must When a secret or compliance scan reports nothing, or still runs on its default rules only
- Check: Add rules for the formats your files really hold, such as simple passwords and internal host names. Every run also scans a sample known to hold secrets, which must give findings, and a cleaned copy, which must give none.
- Why: Default rules can report nothing on files that hold working credentials, and the silence is read as proof.

### L-0279 must When a build uses an image or package published from an account the project does not control
- Check: Mirror it by digest to a registry the project controls and point the build there. Scan all image layers; if they hold data that must not be published, scan that account's other public items and record each result.
- Why: Published items can carry source code, data or credentials in layers that the build file does not show.

### L-0280 must Before a first production release, or when a feature starts to depend on an outside provider
- Check: List every deployed setting that still equals its development default, points to a test-only destination or holds a placeholder. Clear each one or record it as a release blocker.
- Why: A leftover test setting gives no error until the first real user needs the feature.

### L-0281 must When a time limit is set as a plain number and the code does not say which unit it is in
- Check: Record the unit that the receiving function expects for each limit. A test with a fake clock shows each limit firing at its configured value.
- Why: Functions with the same name can assume different units, so a limit fires far too early, far too late or never.

### L-0282 must When a pipeline has a flag that skips static analysis, the dependency audit or image scanning
- Check: Show from a recent run that the scans ran by default and that a skip without a recorded reason is rejected. High and critical image findings fail the run unless a documented allow-list names them.
- Why: Where skipping is the default, no scan ever runs and nobody is told.

### L-0283 should When you list what the tests need from outside, or after a restart or change of the test computer
- Check: List listening ports, environment variables read by fixtures and outside paths, and who starts each; compare with the recorded list. The repository starts each one, or the gate refuses and prints the start command.
- Why: A service started by hand looks permanent until a restart, and then nothing brings it back.

### L-0284 should When you fix a timeout or an unavailable error in one step of a user action
- Check: First list every external step and layer of that action with its limit, largest payload, timeout behaviour and message; inner limits stay below outer ones. Fix them in one change, or give each remaining step a named backlog entry.
- Why: The step left alone fails next, often with the same misleading message.

### L-0285 should When calls share one reply limit, or a call that timed out is shown as refused or unavailable
- Check: Give each kind of request to a worker, child process or service its own limit, set from its measured worst case. Report a call that ran out of time as unknown, never as refused, and test a reply that arrives late.
- Why: Work that succeeded is reported as failed, and the state shown no longer matches the real one.

### L-0286 should When you choose, change or review a time limit, including the limit of a watchdog
- Check: Write beside the value the longest normal duration measured in that mode, serial or parallel, the margin added to it, and how many normal runs exceed the present limit.
- Why: A guessed or default limit can cut off normal operations and kill a healthy job that only needed more time.

### L-0287 should When the time a transfer takes grows with its size
- Check: Set the limit as a base plus an allowance per megabyte, with a hard cap, all derived from measured production payload sizes and link speed. A file over the size limit is refused where the user attaches it.
- Why: One fixed limit fails every large payload even when the receiving service is healthy.

### L-0288 should When you add or upgrade a dependency, accept an update-bot proposal or refresh a lockfile
- Check: Pin the newest stable version read from the registry, not a cache; record advisories and licence. Refresh in lock-only mode, revert unrelated manifest or lock changes, pass a frozen clean install, and call the package in the real runtime.
- Why: A stale version, an unrelated package move or a dropped module format can pass unnoticed until start-up.

### L-0289 should When tests create named objects on a shared service such as a queue, database or bucket
- Check: Tabulate each kind of object with the test that creates it, its clean-up on pass, fail and timeout, and the expiry the service enforces. An object with no clean-up is a finding.
- Why: A killed run never reaches its clean-up, so objects pile up on the shared service.

### L-0290 should Before you call a suite green when it uses fixed ports or a shared service
- Check: Run the whole suite once in a clean environment that has only the loopback interface. Store the list of reachable services beside the log; it holds only what the suite started itself.
- Why: A test can pass only because a service happens to run nearby, and then hang or fail elsewhere.

### L-0291 should When a release pins a commit in another repository
- Check: Check that the pinned commit can be reached from the protected main branch or a protected tag of that repository. Refuse a pin that lives only on a side branch.
- Why: A forced push on a side branch can make the commit impossible to fetch, and every later build fails.
