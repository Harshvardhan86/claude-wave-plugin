# machine-load
Question: Will this wave split a test suite into parts, or run jobs that can fill a disk or slow a shared computer?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-1051 must Before you run a recursive search or disk-usage scan, or brief a worker that needs one
- Check: Start it in the smallest named folder that can hold the answer, never at the home folder, the disk root or the root of a tree listed as very large. The brief names the allowed roots, and a guard refuses wider scans.
- Why: A read-only scan of a huge tree can exhaust memory, and the system may then end the programs that run beside it.

### L-1052 must Before you send a heavy job to a remote host that you can reach
- Check: Use only hosts on a written list that records the consent of each host's owner. Treat every other reachable host as production, and let the launcher refuse any host that is not on the list.
- Why: Being able to reach a host is not permission to load it, and an unlisted one may be serving users.

### L-1053 must When free space keeps falling although a cleanup runs, or a cleanup frees less than expected
- Check: List the largest consumers by size, with hidden folders, every cache and folders beside the project. Name an owner for each one the cleanup misses, and explain any gap between their total and the used space the disk reports.
- Why: A fixed list of cleanup targets misses the store that is growing, so the disk fills while the cleanup reports success.

### L-1054 must Before a full test run or a timing measurement starts on a computer that also does other work
- Check: Take an exclusive lease until the run ends, and tell every worker to start no builds or suites before its release. Start only below a stated load, such as a third of the cores, and log load, free memory and swap throughout.
- Why: Work that starts during the run makes timing-sensitive tests fail at random and can crash the services under test.

### L-1055 must Before you start one build, image or test run that is expected to write gigabytes
- Check: A preflight prints the free space of each usable volume beside the step's measured peak. It picks a volume with 1.5 times the peak plus an agreed reserve, or exits non-zero; it never deletes another party's data to make room.
- Why: A full disk stops every run on the computer at once, while another volume may stand empty.

### L-1056 must Before splitting a suite into parallel parts or spreading jobs over several runners
- Check: Map each runner to the host it runs on. Measure the peak memory, processor use and time of one part, set one job limit per host with headroom, and count the jobs really running there before each dispatch; at the limit, queue the job.
- Why: Runners on one host share its capacity, and overload causes hangs and mass failures that look like product faults.

### L-1057 must Before an agent starts a suite, a build, an install, a wide scan or another agent
- Check: Read memory pressure as well as free memory; a guard refuses heavy commands above a set level. Run heavy jobs one at a time, on another approved host or in a memory-limited resource group separate from the coordinator's.
- Why: Free memory can look sufficient while programs already stall on memory, and the system may then end the whole group that started the work.

### L-1058 should When a build, suite or browser command sets no job limit on a computer that others also use
- Check: The command line or the project configuration sets a job limit below the core count, a low priority and, for browser tests, a single worker. Check load and memory before the start and again after it.
- Why: Default parallelism can take every core, starve all other work and make the computer stop responding.

### L-1059 should When processor load is unexplained, or browser tests turn slow or flaky
- Check: List all processes by processor use, with age and parent, before you search for familiar names. Show that a suspect has no living owner, stop it and its child processes by exact id, and list again.
- Why: Helpers left by ended runs can keep using the processor for a long time, and a search for the usual names misses them.

### L-1060 should When a test run loses its connection or its runner without a failed assertion
- Check: Compare the free disk space recorded before and after the run before you read the code. If the disk was full or nearly full, record an environment failure, not a test result, and run it again after space is free.
- Why: A nearly full disk produces disconnects and failed tests that look like product defects.

### L-1061 should Before a worker or script creates folders, images, databases or logs that remain after the run
- Check: The project's retention file says how long this kind of output is kept. If it does not, add a class for it or write down why none applies; call the output temporary only if it really goes to scratch space.
- Why: Output without an expiry piles up from run to run until the disk is full.

### L-1062 should While ready tasks wait and an approved build or test host is idle or lightly loaded
- Check: At each dispatch, show the measured load of every approved host beside the list of ready tasks. Give a host with no running job, or with load under half its core count, a ready task, or log a timestamped reason why not.
- Why: Unused capacity makes the whole batch of work take longer without anyone noticing.

### L-1063 should Before dispatching a worker that runs browser tests or container builds
- Check: Before the dispatch, free disk space is above a stated minimum. Keep video and traces only for failures, delete raw results once their counts are recorded, prune the build cache by age, and never prune named data volumes.
- Why: Recordings and build caches grow with every run until the disk is full and all work on that computer stops.

### L-1064 should When you set the warning and refusal levels of a memory guard for heavy commands
- Check: Refuse heavy work well below the level at which the system ends processes, and warn much earlier. Combine memory pressure with the share of free memory, use a longer average for the warning, and advise a retry only below the warning level.
- Why: Load can climb from calm to the system's limit very quickly, so a threshold near that limit reacts too late.

### L-1065 should Before several agents on one computer are each told to run the same load-sensitive suite
- Check: Run the suite under a shared lock, one lock per suite family, so that no agent has to hold two. A start without the lock is refused with a message that prints the exact wrapped command.
- Why: Contention causes timeouts that look like defects, and agents then change code that was never broken.

### L-1066 should When heavy work can fill a disk within hours and cleanup runs only daily or weekly
- Check: Add a timed free-space check, for example every 30 minutes, that starts the cleanup below a threshold, limits how often it repeats, and alerts the user when space becomes critical.
- Why: A daily or weekly cleanup is too slow, and the disk fills between two runs.

### L-1067 should When several projects write to a shared disk and only its total free space is watched
- Check: Sample each project's size by subfolder on a schedule and read the series at session start. Warn when a size budget or growth rate is exceeded, naming the fastest-growing folders and the exact cleanup command.
- Why: Free space shows the problem only when it is almost gone, and does not say which project caused it.
