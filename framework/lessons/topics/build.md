# build
Question: Does the wave publish compiled or bundled code, or change a build, its inputs, dependencies or generated files?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0890 must Before end-to-end tests, a docs check or another package reads compiled output, an image or archive
- Check: Delete the old output and rebuild it and its sibling packages in dependency order; a type check is not a build. The start script compares the fingerprint of the build really served with the current source and stops on a difference.
- Why: Stale output is well formed, so the run judges old code and both its passes and its failures are worthless.

### L-0891 must When an image build installs a native driver or plugin and later removes packages
- Check: Install each library the driver needs by name. After the last clean-up, a build step loads the driver and fails if anything is unresolved, and a smoke test makes real use of it; a driver list or a health page is no proof.
- Why: Clean-up can remove a library that came with a build tool, so the image deploys cleanly but every use of the driver fails.

### L-0892 must Before releasing compiled or bundled code, or after its build settings or start command change
- Check: Make a fresh build, start it with the documented production command and call the same endpoints there and in development mode. Record one result per endpoint and mode, and block the merge until all pass.
- Why: Development tools and source tests skip the compiled output, so a broken production start stays hidden until the release.

### L-0893 must When a branch that has long not been updated from trunk fails to build or feeds a release
- Check: List the trunk commits it lacks that touch pipeline, image, deployment or dependency files. Look there for a known fix before you diagnose a failure, and refuse to build a release image until they are merged in.
- Why: The branch builds with its own outdated copies, so solved failures look new and a release can ship without known fixes.

### L-0894 must When a dependency is stubbed or patched locally to get a build to pass
- Check: Record the patch in a tracked list with every caller of each stubbed function. The release build refuses a dependency tree that differs from its locked or committed state.
- Why: A stubbed function compiles and returns success but does nothing when it is needed.

### L-0895 must When a container build needs a credential
- Check: Pass it through the builder's secret mechanism. Refuse a credential file in the build context, in a copy instruction or in version control; rotate any credential that was ever committed or built into an image.
- Why: A copied file leaves the live credential in the image layers, and often in version control as well.

### L-0896 must When a published file is built from an intermediate file that an earlier step generated
- Check: One command runs every step in order, with no manual 'run this only if that changed' step. Each generated file records the hash of its inputs, not just a file time, and its consumer refuses a mismatch.
- Why: A freshly written output can still come from an outdated intermediate file while every check passes.

### L-0897 must When a generator or extraction step writes output or a success marker that later steps trust
- Check: The generator itself checks the expected item count and a list of named items that must appear. If one is missing it stops with an error and emits neither the output nor the marker.
- Why: A success marker proves that a step ran, not that its output contains the most important item.

### L-0898 should When bundled code makes calls only for their side effects or finds files relative to itself
- Check: Search the built output for calls made only for their side effects and for file paths worked out at run time. Then run the built file through the code path that reads its data files.
- Why: A bundler can drop a call or turn a file reference into inline data, and the shipped program then fails on every start.

### L-0899 should When you add a source or test file, or copy or switch commits over an old build folder
- Check: Run the configure step again, and refresh the times of changed files only. Confirm that each new or changed file was compiled (log or object file) and that the number of tests run matches the source tree; a difference fails the run.
- Why: A build that finds files by pattern or compares file times can skip new or changed files and report green on old code.

### L-0900 should After a scripted dependency install exits zero, or before a long run reuses a dependency folder
- Check: Compare the installed packages with the lockfile, and the package manager version that wrote the tree with the pinned one. Stop on any difference; a zero exit code alone is not proof.
- Why: A mismatched package manager can install nothing and still report success, so a later step fails for a misleading reason.

### L-0901 should When a deployment copies or mounts files from a working tree, or a service reads an untracked file
- Check: Compare the files that are mounted, copied or read with the tracked files, and run the full tests once in a fresh clone. A file that must stay local has a tracked template and a start-up check that names it.
- Why: An untracked file, or a stale tracked copy beside it, makes a fresh checkout behave differently.

### L-0902 should Before an implementation phase is closed or a checkpoint declares the work complete
- Check: Delete the build output, then configure, build and test from nothing. Record the command, the test count and the pass rate.
- Why: Incremental builds reuse old objects and old test commands, so a regression passes every check until the next clean build.

### L-0903 should When a container build uses a rolling base image tag or a live package mirror
- Check: Pin the image by digest and its system packages to a dated snapshot. A scheduled job proposes the next digest, and the shipped image is scanned for vulnerabilities.
- Why: A rolling base changes the shipped runtime with no code change, while a pin that nobody bumps collects known vulnerabilities.

### L-0904 should Before a build or test run on a computer that can hold several versions of the language runtime
- Check: Pin the version the pipeline uses in the repository and state it in every brief for a delegated run. The first command prints the path and version of the runtime and package manager that really run and stops if they differ.
- Why: Another copy can win the search path, even after a version switcher reports success, and cause a flood of false failures.

### L-0905 should When a build gains a step before the main compile, or code or a test starts to need a generated file
- Check: Run the step from every command that starts a build (set-up, watch, tests, packaging, images, pipeline), each proven in a fresh clone. Each generated file is ignored and rebuilt, committed with a drift check, or made an inline value.
- Why: Output left on one computer hides the missing step or file, so work passes for its author and fails on every fresh clone.

### L-0906 should When generated or wrapping code is wrong or needs a change
- Check: Trace the fault to the first stage that contains it, fix it there and regenerate every target; no generated file has a hand edit. If one is excluded to unblock a build, a backlog item names the generator and an owner.
- Why: A hand edit helps one consumer and is lost at the next generation.

### L-0907 should When a build, test or set-up step uses an ignored, forked, vendored, downloaded or cached input
- Check: A preflight derives the needed files and symbols from the source code, not from a hand-kept list. It runs before compiling and stops with the exact command that restores a missing input.
- Why: Maintainers' computers already hold the input, so a new computer fails deep in the compiler with an error that hides the cause.

### L-0908 should Before you commit a generated file, or when the source of a committed one changes
- Check: Regenerate it in the same commit as its source. A check mode of the generator fails on any difference and runs before every build and test command; where the generator cannot run, compare with fresh output before each commit.
- Why: A tracked copy goes stale without notice, and the first check to see it often runs long after the change that caused it.

### L-0909 should After an install, update, lockfile or version command in a project that holds compiled modules
- Check: Compare a checksum of each compiled module from before and after the command, and load each one once before the tests. Rebuild any that is missing, changed or does not fit the runtime, and report it; never repair it silently.
- Why: Even a lockfile-only command can delete or replace a compiled module, and a self-repairing test set-up hides it.

### L-0910 should When a test needs a live service, a special file, an environment variable or shared state
- Check: Give it its own fixture value or move it to a named target that the pipeline runs; it never skips and reports a pass. The documented default build and test pass in a clean checkout with an empty environment and no services.
- Why: The default build breaks for the first person who runs it elsewhere, and one such test can stop every build that includes it.

### L-0911 should When a build or test job installs system packages from a public mirror on every run
- Check: Move those tools into a prebuilt builder image pinned by digest. Confirm in the log of the next build and test jobs that no system package is installed.
- Why: Each run otherwise depends on an outside mirror, and jobs with no code fault fail or hang when that mirror does.

### L-0912 should When you bundle a library that uses the same UI or rendering runtime as a sibling library
- Check: Mark the shared runtime, its submodules and the sibling as external. The built entry imports without error in a plain server process, and a consumer project resolves only one copy of the runtime.
- Why: A private copy creates a second runtime instance and can crash when the package is imported on a server.

### L-0913 should When a build step must download packages and no prebuilt image can replace that yet
- Check: Give each download a retry limit, a time limit and a second source. With the first source blocked the step uses the second; with both blocked it fails quickly and names the source it could not reach.
- Why: When a public source is slow or down, builds fail or hang for hours with no clear cause.
