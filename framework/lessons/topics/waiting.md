# waiting
Question: Will something keep running after this step, so that someone must wait for it or watch it?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-1259 must When you wait for a hosted build, test run or deployment to finish
- Check: Record its run id and commit at the start and poll that run under a time limit. Accept only a final state for that id and commit; an ended watcher, an empty log or a success for another commit counts as unknown.
- Why: The service shows the previous success until the new run registers, so an old result passes as proof of the new one.

### L-1260 must When you start or change a watch on a production system
- Check: List every source the watch reads, each with one genuine captured line and the layer that wrote it. Also list the layers whose failures the watch cannot see.
- Why: If the layer that fails writes no log, the watch reports quiet while users get errors.

### L-1261 must When you write a loop that waits for a background job or checks that it is alive
- Check: Test for an end marker in the job's output file, its exit-code file, or the process id recorded at launch, and give the loop a hard time limit. Never search the list of running commands for a phrase.
- Why: The waiting command contains the phrase it looks for, so it finds itself and reports a finished job as running.

### L-1262 must When you give a worker more than a few minutes of work, or a worker has gone quiet
- Check: The brief sets expected minutes, milestone files, a progress line every 10 minutes and a done marker. Check a table of all workers on a timer; after 15 silent minutes or at twice the estimate, read the output and step in.
- Why: A stalled worker looks the same as a busy one, and healthy workers beside it hide the stall.

### L-1263 must When you start a command, worker or remote job in the background, or report it as running
- Check: Set a time limit from its measured duration plus a margin and start a watcher, itself shown alive, that reports an end or a death. Within a minute, confirm processor time and growing output, or a held lock; until then call it unconfirmed.
- Why: A background job does not report by itself, so one that died at its start or never ends can go unnoticed.

### L-1264 must When you watch a live log through a pipeline of commands
- Check: Make every stage pass each line on at once, then replay a real matching line through the whole chain. Report quiet only after that alert fired and a direct search of the log for the period agrees.
- Why: One stage that holds back its output makes a broken watch look like a healthy system.

### L-1265 should When a wait loop needs a pause between two checks
- Check: Use a real sleep of a few seconds and an overall time limit in one shared wait helper, never a timed read from an input that may return at once. Measure the loop's processor use once; it must be near zero.
- Why: A loop that never sleeps keeps a processor core busy and slows the work it is waiting for.

### L-1266 should When a launch command prints a process id for a detached job
- Check: Within a minute, find the real worker by its exact command line and working folder and record that id. If that process ends without its result file, report that it died.
- Why: A launcher can start the worker and exit with success, so a wait tied to it follows the wrong process.

### L-1267 should Before you start a long run under a time limit on a host that may be suspended
- Check: Block suspension for the length of the run, or use a deadline that also counts suspended time. Record start and end by the wall clock and report any suspended time.
- Why: A time limit may pause while the host is suspended, so the run passes its limit and shows a false duration.

### L-1268 should When you start work through a wrapper script or an external command-line tool
- Check: Have the wrapper record the inner tool's own exit code. Count a report that is empty or only says the work was not done as a failed run, and give the same brief to the fallback worker chosen at the start.
- Why: A wrapper can report success although the tool inside it stopped at once or did none of the work.

### L-1269 should Before you pause or stop while work remains and nobody is present
- Check: Count the running background tasks, active watchers and scheduled restarts. If the count is zero, start one first; a message you expect from someone else does not count.
- Why: With nothing pending, nothing resumes the work until a person returns, so the remaining tasks stand still.

### L-1270 should When a recurring check reads several sources and reports what is new
- Check: Print one line per declared source, read or not read, and fail the check when a line is missing. Record a run that did not happen as missed, with the time, and cover its period in the next run.
- Why: A source that was skipped looks the same as one with nothing new, so its changes go unseen for many runs.

### L-1271 should When a worker hands back its work while a test run it started is still going
- Check: Count its checks as not run. Stop those processes, then run the whole suite again and accept only the tally of a run that finished on the final commit.
- Why: Orphaned checks finish with nobody reading them, so a failure is never seen.

### L-1272 should When you expect a notice or a watcher to tell you how a long run is going or how it ended
- Check: The watcher prints a dated state line every cycle; if one is missing, repair the watcher at once. Read the verdict file yourself every 15 minutes and at the expected finish, and start a diagnosis for each new failure.
- Why: A dead watcher or a missed notice looks like a healthy run, so a failure stays unread while other work waits.

### L-1273 should When a worker is still running after its estimated finish
- Check: Read its real progress and decide at once: split the work, replace the worker or set a new estimate. Write a dated line with the decision, and tell the user what changes.
- Why: Waiting a little longer each time turns a small slip into a missed delivery date.

### L-1274 should When an unattended loop polls a remote job for its status
- Check: List the exact running and finished states and treat any other reply, such as a sign-in error, as unknown: retry up to a limit, then raise an alert. Run the loop on a host that needs no personal sign-in that can expire.
- Why: An expired sign-in or a dropped link is otherwise taken for the result of the job.

### L-1275 should When you start a long test run made of many jobs
- Check: Start a watcher that reports each failing test while the jobs still run. Prove it on two sample logs first: a failure line must fire, and a summary of zero failures must not.
- Why: A failure visible in the first minutes stays unseen until the whole run gives its final verdict.

### L-1276 should When a test step times out because the event or state it waits for never arrived
- Check: Trace what should produce the awaited event in this setup and whether it can occur at all. Then read the state from an independent source, such as a server log; the defect report holds both results.
- Why: An event that can never occur and a broken system give the same timeout, so a faulty check is blamed on the product.

### L-1277 should Before a long release run with several workers starts
- Check: List what the run depends on, such as sign-ins, service limits, disk space and remote hosts, and run one watchdog over all of it. Its log shows an alert for an inserted fault and no alert for a clean case.
- Why: A dependency that nobody watches fails unnoticed and is found only when someone happens to look.

### L-1278 should When you collect results from a remote test run
- Check: Fetch the small verdict files first and verify their checksums. Then fetch the logs and other large files with a transfer that can resume, and compare a file manifest before you remove the source.
- Why: A single large stream loses everything when the link breaks, and the decision waits for a verdict that is tiny.
