# processes
Question: Does the wave write something that starts, stops or locks processes, or a job that must run only once at a time?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-1026 must When a check starts a local server and then reads its answers
- Check: Test that the port is free before the start. Afterwards confirm that the process listening on it is the one just launched and serves the expected version; report the port and both process ids.
- Why: If the new server fails to bind, an old one keeps answering, and the check passes or fails against old code.

### L-1027 must When writing or changing a job that locks a file so that only one copy runs
- Check: Lock a dedicated file that is never replaced, and confirm that no lock path is also written by rename. A test overlaps two runs across such a replace, and the second is refused.
- Why: After a rename the lock belongs to the old file, so two runs each believe they hold it and do the same work twice.

### L-1028 must Before a worker or a test starts a service that can clear, migrate or rewrite data
- Check: Pass the absolute path of a configuration made for that worker, and allow clear-data options only on a store that worker created. A check before the start prints the resolved settings and refuses default ports and shared hosts or databases.
- Why: A relative path can fall back to defaults that point at shared services, and a clear-data option then wipes a store others use.

### L-1029 must When a delegated worker finishes, fails or is cancelled
- Check: Open and save the output it was asked to write. On each computer it used, list processes and containers by session id and exact working directory, end the leftovers, and accept the result only when a repeat sweep finds none.
- Why: Ending a worker ends the conversation, not its workload, which keeps holding locks and ports and writing files.

### L-1030 must When starting a server, watcher, worker or other command in the background or on a remote computer
- Check: Launch it with its input closed and a hard time limit above its measured duration, and save its process and group id in the run folder. Whoever starts it stops it, confirms its port is free, and reports "left running: <ids or none>".
- Why: Nobody else knows that the process exists, so a forgotten or stuck one holds ports, memory and locks and disturbs the next run.

### L-1031 must When writing a check, count or wait loop that depends on whether a process is running
- Check: Read the process id recorded at launch or the job's output file, within a time limit; if only a text search is possible, exclude the calling shell and its parents. With no such job present, the check must answer "not running".
- Why: A search of command lines matches its own shell, so a dead job looks alive and the wait never ends.

### L-1032 must When about to stop, cancel or kill any process, be it your own worker or one that looks stray
- Check: List each target's recorded id or exact working directory, owning service and owning session. Stop only your own, by id or group, never by name match; spare managed services, ask about others, and confirm each is gone and its port free.
- Why: A text match also reaches the issuing shell, and a managed service or the live work of another session looks just like a leftover.

### L-1033 should When a file vanishes or changes at random and the usual explanation for it was never proven
- Check: Find the responsible process with a file watcher and a system-call trace. The finding records the exact call and its chain of parent processes, and any comment that repeats a disproved explanation is corrected.
- Why: A false explanation repeated in comments can hide the real cause for a long time.

### L-1034 should When a run or tool hangs and a lock file may be involved
- Check: Ask the operating system which process holds the lock file, and report its id, command and start time before proposing a cause. Look for a build daemon or helper left by an earlier run.
- Why: A killed run can pass its open lock to a background process that never exits, and this looks like ordinary waiting.

### L-1035 should When writing or reviewing a fixture, script or worker brief that takes a shared lock
- Check: State the wait limit, tie the hold to the life of its owner (a holder planted by a test also gets a short maximum life), and release on every exit path. A test kills the owner and finds the lock free within seconds.
- Why: A wait limit does not bound the hold, so an abandoned holder keeps the lock and other work fails with unrelated timeouts.

### L-1036 should When a session that opened a browser or tool server closes, or a browser test run is cut short
- Check: Stop the whole process group or tree of each helper, not only its launcher. List for each one that no child process and no open socket remains; a closed window or terminal is not proof.
- Why: Killing the launcher or closing a window leaves the children behind, and they pile up and make later runs fail at random.

### L-1037 should When changing the release of a lock so that it deletes the lock only if the stored value matches
- Check: Table every caller with the value it stores at acquisition and the value it passes at release, and fix each mismatch in the same change. A test per caller asserts that the lock is free afterwards.
- Why: The old form hid mismatched values; with the comparison each release fails silently and the lock stays held until it expires.

### L-1038 should When a piece of work will leave backups, archives, logs, snapshots, worktrees or volumes behind
- Check: Before the first one is written, add its kind to the project's retention list: path pattern, keeper, expiry and removal method. The cleanup report names any kind on disk that the list does not contain.
- Why: Protective copies pile up without limit when nobody is due to remove them.

### L-1039 should When a job waits for a lock with a time limit
- Check: Set the wait above the holder's own time limit plus the jobs queued ahead. When the wait expires, print a distinct line saying that the job never started, and exit with an error.
- Why: A silent expiry looks like a job that ran, although nothing was started.

### L-1040 should When the user says to stop everything, to pause or to shut down
- Check: Stop each task through its own teardown, then sweep all processes tied to the work and repeat until none remain. Quote the zero count in the reply, or list each process left on purpose and why.
- Why: Stopping only the visible tasks leaves hidden ones running while the user believes everything has ended.

### L-1041 should Before starting a suite or stack that binds fixed ports, or when its runs break at changing points
- Check: Run a preflight that prints each needed port as free or with its holder's id, folder and age, and refuses to start while one is taken. Stop a holder only if it is your own leftover.
- Why: A leftover runner on a port causes false failures that are then chased as product defects.

### L-1042 should When a build, gate or test stack must be stopped before it has finished
- Check: Use its documented stop command or signal the process that drives it, not only the outer container, and wait for its own cleanup. Then count its containers, volumes, processes, ports and locks down to zero.
- Why: An abrupt stop skips the cleanup, and the orphaned services hold ports and locks that make the next run fail.

### L-1043 should When a client connection to a service keeps dropping and reconnecting
- Check: List every process connected to its port and trace each unexpected one to its parent. Close only leftovers of your own work, and study the server only if the drops continue.
- Why: Where only one session is allowed, two clients that both reconnect push each other out for ever, and a healthy server is blamed.

### L-1044 should When a server or test stack must keep running after the command or session that starts it
- Check: Within a session use the tool's tracked background option; beyond it, a named service or one start script for the user. Confirm that every instance is ready and stays up, and list its name, port and stop command in the checkpoint.
- Why: A plain background process can be killed with its launching command, and cleanup cannot tell a deliberate one from a leftover.

### L-1045 should When writing a script, service unit or container that starts a long-running server
- Check: Make the wrapper replace itself with the real program. A test compares the launched process id with the port holder, sends a terminate signal to that id alone, and finds the port free and no child left.
- Why: A wrapper takes the stop signal itself and leaves the server on its port, so the next start fails with a misleading error.

### L-1046 should When writing or reviewing code that stops a thread whose body blocks until it is told to stop
- Check: Set the stop flag before waking the worker, and start a blocking body with a run-once primitive, never inside a repeating loop. A test forces the wake-up to arrive first and requires shutdown within a time limit.
- Why: The worker enters its blocking call again after the wake-up, so a clean shutdown may never end.

### L-1047 should After a full run of a suite that starts background workers, and before the next one
- Check: List the holders of the suite's ports and search full command lines, as runner children have generic names. Confirm that each is an orphan of your run and not part of a container, stop it by exact id, and sweep until none is left.
- Why: A runner that is killed or forced to exit leaves children that keep its ports and make later runs fail.

### L-1048 should When a development or test server starts child processes
- Check: Ship a stop command beside the start command that ends the whole process group. A test starts the server, stops it, and finds no process of the group and no listening port.
- Why: Killing only the launcher leaves the worker holding its port, and the next start crashes.

### L-1049 should Before sending a stop signal to a whole process group on a computer that several workers share
- Check: List every member of the group with its working directory and owner, and refuse the signal if any member belongs to another worker. Start each worker in its own process group.
- Why: One group signal can end the queued work of every other worker on the computer.

### L-1050 should When a script looks up a process or group id and then stops it
- Check: Check that the id is present, numeric, above 1, and not the script's own or a parent's. Test the helper with an empty id, its own group and a target that has already exited: none may send a signal.
- Why: The lookup returns nothing once the target has exited, and an empty id can match every process in the session.
