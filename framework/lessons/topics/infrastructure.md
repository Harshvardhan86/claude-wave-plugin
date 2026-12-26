# infrastructure
Question: Does the wave change servers, networks, pipelines or alerts, or rely on a backup?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0945 must When a command calls a cloud, cluster or remote-management tool that keeps a default target
- Check: Pass the account, project, cluster and location in every call; a search of the scripts finds no call without them. Scripts exit when a target is not set, and reports quote the target beside each result.
- Why: The stored default may belong to other work, so a correct command changes or reports on the wrong environment without an error.

### L-0946 must Before you add or change one entry in a live access list, reviewer list or protection policy
- Check: Save the full current definition to a dated file and build the change from the live copy. Read the setting back and compare every field: only the intended entry differs, and every named person or group exists.
- Why: An update can replace the whole object or silently drop an entry, which removes access or protection while the platform reports success.

### L-0947 must When a password, token or key shows up in plain text in a file, log, report or transcript
- Check: Revoke it at the issuer and record that the old value is refused and a new one works. Scrub every copy, hold the scripts that use the account until then, and keep the leak listed as open work until that record exists.
- Why: Copies survive in histories, logs and backups that cannot be cleaned, so a secret that is not revoked stays usable.

### L-0948 must Before you first use a tool or script that runs your command on another computer
- Check: Find out what the tool copies: use its no-copy mode for commands that need no files, otherwise name a small source folder in the call and list its contents first. Never point it at a project root.
- Why: Many helpers send the whole current folder, credentials and logs included, even for a simple version query.

### L-0949 must When you design a health check or rely on one
- Check: Find out which thread answers it and tie its result to the progress of the work that matters. A test blocks that work on purpose and expects the check to fail and the restart policy to act.
- Why: A stuck service keeps reporting itself healthy, so no restart and no alert ever happens.

### L-0950 must When a pipeline or a self-hosted build server runs jobs for proposed changes
- Check: No such job can reach a publishing, deployment, registry or source-access secret; jobs with secrets run only on merged code, tags or approved starts. Jobs for proposed changes use isolated build environments that are discarded afterwards.
- Why: The author of a proposed change can edit a build step, take every credential the job can read and leave code behind on the build server.

### L-0951 must When a production configuration is copied for a local, test or sandbox run
- Check: List every host, port, account and namespace in it with its local replacement, and probe each replacement with the credentials the copy will use. Refuse to start while any endpoint is unconfirmed.
- Why: One missed address leaves the copy talking to production or to an unrelated local service.

### L-0952 must When a pipeline can reach production credentials, or a release approval is planned or reviewed
- Check: List every identity that can write to the target or create a credential that can, inherited grants included; justify each. Require review on the branch that holds the gate, accept runs only from that branch, and log every write.
- Why: Broad roles, an edit to the pipeline file or a run from another branch can go around the approval, so the gate gives false assurance.

### L-0953 must When you create or change inbound network rules, a network segment or a remote-access entry
- Check: Write one narrow rule per service, source and named audience; never mix web and administrative sources or accept an allow-all default. A scan from outside finds only the intended ports, and no login or administration page.
- Why: An address range or group meant for web traffic silently opens administration to everyone.

### L-0954 must When a service that people rely on takes its image from a registry
- Check: A check reads every registry named in the deployment files, refuses one with an expiry rule, and refuses an image that is not pinned by digest.
- Why: Everything looks healthy until a routine restart needs an image that is gone.

### L-0955 should When a pipeline refers to a protected environment or approval gate by name
- Check: A first step, before any credential is used, reads the named gate and fails when it is absent or has no approvers. A scheduled job compares its rules with the expected ones and alerts on a difference.
- Why: Some platforms create a missing gate on first use with no protection, so a misspelt or deleted gate lets the job run unapproved.

### L-0956 should When a stricter release path is introduced beside existing ones
- Check: List every route that can reach production. Start each older route once with a gated artefact and record that it refuses by name at its first step, before any credential is loaded.
- Why: The new gate is pointless while an older route to production still works.

### L-0957 should When a pipeline or a file uses an address that contains a signature or token
- Check: Keep the address in the secret store and prove on a job log that it is masked. Search sibling repositories and recent job logs for the pattern; if it was exposed anywhere, its owner replaces it and the old one is deleted.
- Why: Plain variables are printed unmasked, so the address stays readable in logs and copied files for a long time.

### L-0958 should When a backup, sync or other copy job runs unattended
- Check: The job writes a success stamp only after the remote copy is confirmed. A check outside the job warns when the stamp is older than the schedule interval; prove it with one fresh and one old stamp.
- Why: A scheduled copy can fail for weeks, and its repeated failure messages become background noise.

### L-0959 should When a remote job or a pipeline step needs a credential
- Check: Stream it over standard input; if a file is unavoidable, make it owner-only and delete it in the exit handler. Scan the transfer archive, process arguments and logs for the value: zero hits, and the file is gone.
- Why: Archives, shared folders, command lines and logs all expose the credential to other users and later jobs.

### L-0960 should When a task needs facts read from a running production system
- Check: Use read-only commands with a sign-in that ends with the session, and copy only the files needed. The report lists every command run; none writes, and no key, account or tool remains on the host.
- Why: Lasting access added for convenience is a change to production that nobody approved.

### L-0961 should When a shared server needs content that can only be downloaded after a login
- Check: Fetch the content where a login already exists and send only the content across. Afterwards search the remote home folder, work folder and environment, and confirm that no credential is there.
- Why: Other users of the shared server could read a token left there and act under that account.

### L-0962 should When a change edits an approval step, identity check or path check in a release pipeline
- Check: State the reason for removing any control and review it as a security change. A contract test names every required control of the pipeline and fails when one is absent.
- Why: A vaguely titled edit can undo several controls at once, and unapproved releases then go out unnoticed.

### L-0963 should When you set up or review a pipeline that builds, publishes or deploys
- Check: Confirm that the publish job waits for the tests, that the deployment names an image digest and never a tag that can move, and that pipeline actions and base images are pinned by hash.
- Why: An ungated publish or a movable tag can put an untested or different image into service.

### L-0964 should When a build runner serves more than one repository
- Check: List the logins stored on the runner, the repositories that may use it and the scope of each shared secret. Remove standing administrator logins and limit runner groups and secrets to named repositories.
- Why: Any job on the runner can use an administrator login that was left there.

### L-0965 should When you set up a limit, an alert, an access rule or another guardrail on a system
- Check: Cause the failure it exists to catch and record what happened. A table lists each guardrail, its trigger, the expected observation and the observed one, all run at set-up.
- Why: A control that has never acted is an assumption, and in a real incident it can stay silent or point at the wrong cause.

### L-0966 should When scheduled jobs run one at a time or wait at an approval step
- Check: Add a watchdog that alerts a person on the age of the last successful run and on any run that waits past a limit. Prove it on a planted stuck run.
- Why: The platform may send no notice for waiting or cancelled runs, so one stalled run can block all later ones for days.

### L-0967 should Before a merge, migration, bulk delete or schema change that relies on a backup
- Check: Restore the backup to a scratch location and compare the items at risk by count and content. The operation does not start without that restore record.
- Why: A backup can pass its own verify command and still be impossible to restore, which shows only when it is needed.

### L-0968 should When you set up a server from a ready-made image
- Check: List every configured log output with its permission and purpose, and remove each one that cannot be written or that nobody reads. A test message arrives at every remaining output.
- Why: One blocked output can stall every program that logs and take all services down.

### L-0969 should When you define a service's restart policy
- Check: The service has a health check, a limit on restarts and an alert when the count rises by more than about five in ten minutes. A deliberately broken configuration ends in a stopped service and an alert.
- Why: Endless silent restarts hide a broken service and flood the logs.

### L-0970 should When you write a tool that uploads a folder to another computer
- Check: Make the tool reject a folder that is not under version control and holds files that look like credentials. A test adds such a file and expects a refusal before any byte is sent; a clean folder passes.
- Why: Callers forget to choose a safe folder, so only luck prevents a leak.

### L-0971 should When a proxy or gateway writes error logs that are shipped or read
- Check: Scan real error lines for secret headers and for addresses that carry a token; the count is zero. A test covers the redaction rule.
- Why: Error lines can hold a shared secret or a single-use token in clear text, and nothing reports it.

### L-0972 should When you set up, review or repair administrator access to a server
- Check: Use short-lived, centrally issued credentials tied to a person. List every stored key with its expiry date and an early warning, and confirm that no single key or allowed address is the only way in.
- Why: Addresses change and keys expire unnoticed, and administrators are locked out just when access is needed.

### L-0973 should Before a deployment, repair or maintenance command touches files that a live service uses
- Check: Run it as the service's own account, or reset file ownership at the end. The last step lists files the service account cannot read or write, expects none, and sees one real page or job succeed.
- Why: Files left under another account can take down a web application or stop scheduled jobs without any alert.

### L-0974 should When a download or build fails with an unknown or missing certificate authority
- Check: Read the exact certificate error and look for a network that inspects traffic, then give the tool that network's root certificate. A search for options that disable verification returns zero.
- Why: The failure looks like a broken registry or a code fault, and the quick way around it removes protection from every download.

### L-0975 should When several containers share one host
- Check: Give every container a memory limit and add the limits up. The sum stays below physical memory with a stated reserve for the host, and no container is without a limit.
- Why: On an overcommitted host one runaway process can bring down every service on it.

### L-0976 should When you define alerts for a service or a host
- Check: Write a table that gives each known failure mode its direct signal and an alert at about 80 percent of the ceiling measured on that host. Apply a sustained synthetic load and confirm that each alert fires within minutes.
- Why: An alert on an indirect signal fires late and points at the wrong cause, so the real fault runs on unseen.

### L-0977 should Before you restart, clean or re-create a degraded service or host
- Check: Run one prepared command that saves processes, memory, disk, network, open files and recent logs to a dated file, and copy it off the host. The incident note names that file and the restart time.
- Why: The first recovery step that people reach for destroys the evidence, and the cause stays unknown.

### L-0978 should When you add or edit protection on a branch or tag
- Check: Prove that a direct push is refused and that an approved change still merges. The change record holds both results and the list of rules in force afterwards.
- Why: A rule that forbids every update can freeze a release branch for days without any warning.

### L-0979 should When a report, export, backup or bulk scan would run on a host that serves users
- Check: Move the job to a replica or another host. If it must stay, set a hard bandwidth limit, and record a synthetic bulk read that shows the limit holds and the service still responds.
- Why: One unthrottled reader can hold the disk at its ceiling for hours and starve every other process.

### L-0980 should Before you change, tighten or remove an access route to a server
- Check: Connect once by the new route from outside the trusted network and once by an emergency route that does not depend on the changed policy. The change stops when the record of either connection is missing.
- Why: One wrong change to the access policy can lock out every administrator, with nobody left to repair it.

### L-0981 should When a deploy, install or generator script has been replaced by a new one
- Check: List the old copies in every repository and on every live host. Make each one exit with an error that names its replacement before it changes anything, or delete it once the owner approves.
- Why: One well-meant run of an old script silently brings back outdated code, settings or text.

### L-0982 should Before you measure a limit on a live system that others use
- Check: Write down what the decision needs and stop there; never raise the load to find the breaking point. The note states the stopping point, what was not tested, and whether each statement is observed or inferred.
- Why: Raising the load pushes real users into errors, and an unlabelled inference is later read as a measurement.

### L-0983 should When an outage is blamed on a recent change
- Check: List every path by which a release could have reached that installation and check each one read-only before you touch anything. Write 'cause unknown' until one suspect is proven.
- Why: An unproven cause plus a hasty change makes the outage harder to explain and to end.

### L-0984 should Before a step that removes containers, volumes, databases or other running state
- Check: The plan marks the step as environment-altering and stops there until it names the backup location, the choice between restoring the data and starting clean, and the recorded approval.
- Why: Existing data is lost as a side effect of an infrastructure change.

### L-0985 should When a deployed component refers to an artefact that is missing or expired
- Check: The same day, compare every deployed reference in that environment with what the artefact store still holds, and list the ones at risk.
- Why: The policy that removed one artefact applies to all, so the next restart of another service fails too.

### L-0986 should When a host will run a data store beside services that write logs
- Check: Name the disk behind each data folder and each log folder. Put data and logs on different disks; if there is only one, give each service its own disk bandwidth limit and write the limits down.
- Why: One process that reads a large log in a loop can take the whole disk and starve the database.

### L-0987 should When a manually started job promotes or rebuilds a production artefact from a typed path or tag
- Check: Require an approval through a protected environment, check the typed value against a list of known artefacts, and run the job under an account with limited rights. Show that an unknown value is refused.
- Why: A free-text field with administrator rights lets one mistake or one person ship anything.

### L-0988 should When a web application that loads its code in parts is served behind a sign-in layer
- Check: Open several deep pages in a fresh signed-in browser on the real host and record zero failed module requests. If any fail, ship a build without on-demand loading for that host.
- Why: Page navigation survives the sign-in redirect but background module requests may not, so pages fail although the build works locally.

### L-0989 should When you set up or review a server that runs a service
- Check: Turn on persistent system logs with a size limit and send a copy to storage outside the server. Restart once and confirm that earlier logs can be listed in both places.
- Why: A recovery restart erases logs held in memory, and with them the only trace of what went wrong.

### L-0990 should When a host is provisioned, or is found without a record of what each process used
- Check: Install a recorder of disk, processor and memory use per process and send its data off the host. Start a synthetic disk read and confirm that the history names that exact process.
- Why: Recording added after an incident cannot explain it, and the process that caused it is never identified.

### L-0991 should When you change a setting that reaches a service through its container environment
- Check: Recreate the container instead of restarting it. Then read the value back from inside the new container and confirm its effect where it matters, such as a changed record.
- Why: A plain restart keeps the old values, so a healthy-looking service is wrongly believed to run with the new setting.

### L-0992 should When you define a health check for a database, message queue or cache
- Check: Run a small authenticated operation over the same network path and with the same credentials as the application. Prove that the check passes with the right password and fails with a wrong one.
- Why: A check that only proves an open port reports healthy while every real query is refused.

### L-0993 should Before planning to enlarge, move or merge disk partitions
- Check: List every partition of the live system in on-disk order with start position and size. Reject a step that grows a filesystem backwards; if the free space lies in front, compare moving the volume with copying the data.
- Why: Free-space totals and partition numbers hide the order, so the plan is impossible or needs a long and risky move.

### L-0994 should When a build host was restarted or its network settings changed before a long run
- Check: Run a short fail-fast preflight: fetch from every package source on the host, in each image builder and inside build images; compare tool versions with their pins; check load and free disk. Its report is newer than the change.
- Why: The long run finds the broken assumptions one at a time, and each one costs a full run.

### L-0995 should When builds fail to resolve names, or before a long build on a new network
- Check: Run many parallel name lookups on the host and inside the build environment, and compare the losses. If the build route drops some, set another resolver or fixed addresses for the build only.
- Why: The host resolves every name while the build loses lookups, so the failure looks like a registry outage or a broken lockfile.

### L-0996 should When two or more configured instances will run on one host
- Check: A script prints all listening ports, administration and metrics ports included, and all data stores of every configuration. It refuses the start while a listening port or a private store repeats.
- Why: Each configuration was written as if it were alone, so the second instance cannot bind or uses the wrong database.
