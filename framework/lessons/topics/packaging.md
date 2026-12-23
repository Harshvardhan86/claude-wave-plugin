# packaging
Question: Does the wave change or publish a package, command-line tool, image, archive or installer that others install?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0914 must Before you give anyone a package, an image, or the name of a commit or a branch
- Check: From a clean clone of that exact commit, follow only the written steps: default build, every suite, start-up, with no option overrides or special environment. Share it only if all pass; record commit, commands and counts.
- Why: Internal scripts and a used working copy hide a broken default build, so other people are the first to meet the failure.

### L-0915 must When a release covers several packages and you decide which ones to publish
- Check: Run every generator, pack each package and compare it by hash with its last published version. Release exactly those that differ, and record each package as changed or identical with its new version.
- Why: The source diff misses packages with generated content and includes packages whose output did not change.

### L-0916 must When you publish one or more packages, before tagging the release or calling it verified
- Check: Publish dependencies first. Then install the published versions from the live registry into an empty project, confirm every version and checksum, import each changed entry point and find the changed content in the files.
- Why: A publish command can succeed for a package that nobody can install or that lacks the fix.

### L-0917 must Before releasing configuration, data or script files, or when asked if a released file is correct
- Check: Parse the raw released bytes with the strictest standard parser that any user may have; never strip comments or reformat first. A failure blocks the release, and after a miss all earlier releases are checked too.
- Why: A tolerant reader or a clean-up step hides the very defect that another tool rejects.

### L-0918 must When a package or command-line tool gains an import path, or its tests import only source files
- Check: Write a test that packs it, installs the packed file in an empty project outside the repository, imports and type-checks every published entry point, and runs each command, checking output and exit code.
- Why: Tests that import the source stay green while the installed package cannot be resolved or crashes on start.

### L-0919 must When an artefact is named or tagged by commit, or built and tagged in separate jobs
- Check: One job resolves the commit; every other job checks out that id. The build writes the commit into the artefact, and the release and deploy steps refuse a stamp that is missing or differs from the name.
- Why: Jobs can check out different commits, so the name can describe code that was never built.

### L-0920 must Before an archive, export or page with settings, notes or links in it is shared
- Check: Scan the exact outgoing material for tokens, user-and-password pairs and signed links. Judge each hit, replace each real value everywhere in the package, rescan until none is open, and claim only what the scan covers.
- Why: A scan that looks only for tokens misses plain logins and signed links, and one value often sits in many files.

### L-0921 must When a change adds a runtime file, page, template or data file to packaged software
- Check: Empty the output folder, run every build route including any container build, and confirm the file is in each resulting package. A test proves that every relative import of a shipped entry file is included.
- Why: Packaging tools do not follow imports and may obey ignore rules, so all checks pass and only the installed build breaks.

### L-0922 must When an archive or installer is built but its checks ran only on the source folder
- Check: Extract the final archive into an empty folder and run every package check on that copy, not on the source folder. Record the archive's checksum with the result.
- Why: Packaging can drop, alter or leave stale files, so the source folder can be right while the archive is wrong.

### L-0923 must Before a built image or an installable product is released
- Check: Scan every layer of the built artefact for credentials, keys, password hashes and version-control folders, and block the release on a hit. List the secrets each installation must supply at deploy time.
- Why: Everyone who can fetch the artefact can read what is in it, and a built-in key cannot be replaced on its own.

### L-0924 should Before a package's publish command runs for a new version
- Check: Use the workspace's own package manager to pack and publish. Stop on a workspace-only version in the packed manifest, an unexplained file list or size change since the last release, or any test, environment or build cache file.
- Why: Correct settings do not guarantee correct contents: stray files expose internals and unresolved references break the install.

### L-0925 should Before releasing bundled or compiled output that other computers will run or install
- Check: Unpack the real archive and search every file, debug maps included. Stop the release on source text inside a map or on an absolute path of the build computer, such as a home directory on any common operating system.
- Why: Default build settings often embed source text and local paths, which expose internals and fail on every other computer.

### L-0926 should When a package integrates with a framework or registers something on import
- Check: Keep one minimal consumer application per supported framework. The release check installs the built package in it, builds it in production mode, loads it and asserts that the integration starts.
- Why: Unit tests and a development server do not run the production compiler, so the first real consumer finds the failures.

### L-0927 should When choosing which earlier release is the baseline for a list of what a new one changes
- Check: Rank earlier releases by distance from the common ancestor, not by strict ancestry, accept only those within a set limit, and print each skipped one. Test a rollback, a sibling-branch hotfix and an unrelated product line.
- Why: A hotfix on a sibling branch can be skipped as unrelated, so its loss goes unreported.

### L-0928 should When a pass on a separate test setup with its own settings is to count as release evidence
- Check: Attach a comparison of the complete effective settings of the test setup and the release package. Explain or remove every difference, then run again on the shipped configuration.
- Why: If the passing runs relied on a setting that the package lacks, the shipped product was never tested.

### L-0929 should Before a release is built from a source tree, with or without a recorded test pass
- Check: The release script requires a recorded pass for the exact tree being shipped, stops if it is missing or names another tree, and has no override switch. Choose the tree early enough to run all tests on it.
- Why: A pass on a nearly identical tree does not cover what is shipped.

### L-0930 should When a script or tool prints that a package or a deploy is ready
- Check: Every packaging or deploy tool requires the reports of the required steps and one result per criterion that needs the running program: pass, fail, or not run with a reason. It refuses to print ready while any is missing.
- Why: Unit tests and file checks do not show that the shipped programs even start.

### L-0931 should When choosing the revisions that go into a release build
- Check: Name the exact verified revisions in the packaging script, never a branch tip. Make it fail when a required fix is absent from the packaged files, and repeat the full validation when a revision changes.
- Why: A branch tip carries changes that no check has seen, so the release differs from what was verified.

### L-0932 should When packages in one repository import each other and you test that one installs correctly
- Check: Install only the one package a consumer would name into an empty project and run it. Fail on any run-time import that its declared required dependencies do not reach.
- Why: Installing every sibling side by side hides a missing declaration, and real consumers get a broken application.

### L-0933 should Before the version bump of a plugin or extension that you ship
- Check: Load it in the real host application with debug logging. The release report quotes the log lines that show each part registered and shows no load error.
- Why: A manifest validator can pass a package whose parts the host application then silently drops for every user.

### L-0934 should When a job updates the variable, tag or file that names the current release
- Check: A contract test asserts that every job that writes the pointer runs only on the trunk branch, and it fails when that condition is removed.
- Why: Without the condition, a push to any branch can change what the next release contains.

### L-0935 should When a script that publishes, tags or deploys stopped partway or must be safe to run again
- Check: Before each irreversible step the script asks the real target whether it is done: skip if finished, continue if open, stop with a resume command if half-finished. Tests interrupt it after each step.
- Why: After an interruption the second run publishes twice or stops for good, and people finish the release by hand.

### L-0936 should When a change touches the build settings, an entry file or the output format of a package
- Check: After the build, resolve every entry and export path in the package manifest to a file the build really emitted, and fail on any path that is missing.
- Why: Output names follow the build's entry files and not the manifest, so consumers can be pointed at missing files.

### L-0937 should When a release contains scripts that a host application runs, or that call its commands
- Check: Run every such script on a real installed host of a supported version; each command it calls must exist there. Run each blocking script with its command missing: it gives a clear message and does not block unless intended.
- Why: A script that calls a command which does not exist can block a normal operation permanently.

### L-0938 should When a publish job can start without waiting for the tests of the same commit
- Check: Make the publish job require a successful test and lint job of the same commit, and turn on required checks for the default branch.
- Why: A test pipeline that runs beside the publish pipeline cannot stop a failing commit from being released.

### L-0939 should When a product has separately hosted documentation, examples or other public web pages
- Check: Give each set of pages its own row in the release runbook. After deploying it, read the version it shows live; the release stays open while one differs from the released version.
- Why: A step kept outside the checklist is forgotten, and users read documentation for an older version.

### L-0940 should When the commit you would publish from is on a branch or in an open change request
- Check: Merge the source to the protected main branch first and publish from there. The publish script refuses a commit that is not on the remote main branch.
- Why: Otherwise the registry holds versions that the main branch cannot reproduce.

### L-0941 should When a release claims support for a platform or an install route
- Check: List every claimed route with the date and result of its last real execution. A route never run blocks the claim, or becomes an open item with a named person and a due date.
- Why: A footnote does not stop the claim from being published, and the first person to try the route finds that it fails.

### L-0942 should When you fix a shared template, library or configuration that its users have already adopted
- Check: Change the asset and its version number in the same change. Then run every user's check for that asset and confirm that each one reports the new version.
- Why: Checks on the user side otherwise keep passing against the old version, and nobody verifies the correction.

### L-0943 should When a file you are about to share lies in a folder that the next build overwrites
- Check: Copy the exact file, with its date and checksum, to a separate folder that build scripts never write to. The checksum matches the one in the record of what was shared.
- Why: The next build replaces the only copy, and nobody can tell which version other people have.

### L-0944 should When a test is known to fail on a commit that will be released or shared
- Check: Fix it before the release, even if it looks like a test-only problem. Every release note lists the known failures, and the release waits until that list is empty.
- Why: Other people may run the same test and meet a failure that was known and not mentioned.
