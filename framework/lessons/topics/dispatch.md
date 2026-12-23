# dispatch
Question: Are you about to plan or launch work for an agent: who does it, how many, which model or effort?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-1068 must When a large study or design, or a high-risk change, public contract or release, needs review
- Check: Give the same brief to two reviewers of different kinds, for example different model families, neither seeing the other's output. The gate line names each planned review as done or missing; a missing one stays open.
- Why: Similar reviewers share blind spots, and a review that never ran is taken for approval.

### L-1069 must When you create or change a job that a scheduler or hosted service will start on its own
- Check: Set its external connections explicitly, even to none; a list of allowed tools does not limit them. Read back what was attached, and enable the job only when it matches the intended list.
- Why: A setting left out can grant more access than intended and expose private data to the job.

### L-1070 must Before you start many workers that share one usage allowance
- Check: Write the worker count, estimated total use and a tested fallback worker in the plan. Leave faster but costlier options off by default, and read the remaining allowance at each milestone.
- Why: The allowance can run out mid-task, leaving work half done and the tool unavailable until it renews.

### L-1071 must When a launch command or brief names a worker's model or effort, or leaves them out
- Check: Take both from one maintained table by kind of task, check that the current login accepts them, and state them in the launch. Refuse a missing value or a not-found reply, and record from the job log what really ran.
- Why: Defaults and remembered names go stale, so work runs on a weaker setting or is credited to a version that never ran.

### L-1072 must When another installed guide or workflow matches the same task as the wave process
- Check: State in the standing instructions that the wave process wins every conflict. Map the other guide's steps onto the full phase list before using it, and run each phase that it leaves out.
- Why: An agent that follows the guide it loaded last silently drops scans, cleanup and checkpoints.

### L-1073 must Before work starts that will run while nobody is present
- Check: While the person who can sign in is present, renew each sign-in to outlast the planned end and perform once each kind of write and command the work needs. Make jobs wait for lost access to return instead of failing.
- Why: One expired sign-in or unanswered prompt stops the work silently until someone returns.

### L-1074 should When you want independent opinions on a design, plan or diagnosis from other workers or tools
- Check: Give each worker different sources, not your draft, and clean settings that load none of the author's instructions; confirm what it loaded. In a second round each tries to refute the other; settle disagreements from the source.
- Why: Workers that share sources or standing guidance share blind spots, so their agreement proves little.

### L-1075 should When you are about to split a large body of files or records among workers
- Check: Run a short scouting task that counts the inputs and rates their complexity. Split above a stated ceiling, about 100 to 150 files per worker; a complex unit gets its own worker, and each brief holds an explicit list or range.
- Why: An overloaded worker skims or stops part-way, and an uneven split makes one worker hold up the run.

### L-1076 should When you consider fewer checks, a smaller scope or a shallower look to save time or cost
- Check: Get approval before you cut depth or scope to save cost. The report names each reduced step, what it left unchecked and who approved it.
- Why: Weaker work is presented as complete, and the saved effort returns as rework.

### L-1077 should When you dispatch a worker that must only review, probe or answer a question
- Check: Start it in an enforced read-only mode or on a separate frozen copy, and record the permission really in force. Compare the status of the original tree before and after the run, and report any difference.
- Why: A worker that was only asked to be read-only can still change the code under review.

### L-1078 should When you resume a delegated session that was started read-only
- Check: State the access mode again in the resume command. Before the worker starts, read the effective mode in the session's own log and confirm that it is the one you asked for.
- Why: Permissions may not carry over, so a resumed reviewer can gain write access without notice.

### L-1079 should Before you dispatch criteria, files or findings that are split across several workers
- Check: Run a partition check that prints assigned over total, the missing items and the duplicates. Dispatch only when every item is assigned exactly once.
- Why: An item left out of every brief raises no error from any worker and surfaces only at the final gate.

### L-1080 should When someone proposes a lighter process because a change is only docs, tests or tooling
- Check: Answer in the wave plan: does it prove correctness, will a person act on it unchecked, does it generate reference data, is it itself the product? One yes keeps the full process.
- Why: Self-tests, instructions, scripts and reference data get treated as minor although other work relies on them.

### L-1081 should When you add or find a second way to launch workers, such as a new tool, agent type or script
- Check: List every launch route and put the same brief checks on each, whatever model or effort level it uses. Prove it by sending one faulty brief through each route and seeing it refused.
- Why: The one route without checks becomes the place where known mistakes are repeated.

### L-1082 should Before you dispatch work to a worker that runs in a restricted environment
- Check: Compare what the brief needs (writes, network, ports, databases, containers, installs) with a table of abilities filled from a live probe. Do not send a mismatch, and name who runs each check the worker cannot run.
- Why: The worker cannot finish or prove its task, so untested code is reported as finished.

### L-1083 should Before you launch a worker that reads its brief or another input from a file
- Check: Write the file with a file-writing tool, confirm that it exists and is not empty, and launch in a later, separate step. The launcher refuses a missing or empty brief.
- Why: If the write is refused while the launch goes ahead, the worker starts with no instructions.

### L-1084 should When the coordinating session is about to do a task itself instead of dispatching it
- Check: Check it against a written list of what stays with the coordinator, such as rulings on results, irreversible data steps and decisions to tag, push or publish. Anything not on the list goes to a worker with a brief.
- Why: The coordinating session drifts into doing the work, becomes the bottleneck and starts nothing in parallel.

### L-1085 should When a brief would tell a worker to wait for a file or result another worker is producing
- Check: Hold the dispatch until the artefact exists and has been checked. The brief names its input files, and no brief tells a worker to wait for another worker and then continue.
- Why: A waiting worker spends its time limit on polling and stops with its real work undone.

### L-1086 should When a worker reports that it is finished, blocked or in need of a decision
- Check: Before the turn ends, verify the result, rule on it, update the backlog and dispatch what it unblocks. An unblocked task that is not dispatched has a written reason.
- Why: A result that waits for attention holds up everything behind it while nothing is running.

### L-1087 should When a request names several deliverables, or one that needs long verification
- Check: Put the one the user will open first at the top of the plan. Deliver a working version and report its path, with verification marked as open, before you dispatch any audit or repair round.
- Why: Hours go into research and checking while the requested item is still missing.

### L-1088 should When a launch command or setting would give a worker write access
- Check: Name in the brief the approved plan it carries out, and show the access mode in the launch settings. Without such a plan the worker starts read-only, as all planning, review and audit work does.
- Why: A worker that only had to look can change files that nobody expected it to touch.

### L-1089 should When you write or run a script that loops over a list and starts a worker for each item
- Check: Pass structured values, not encoded text. Make the script check that the input is a real list, print the count, and stop before the first dispatch when it exceeds a stated maximum.
- Why: Input of the wrong type can be looped over in unintended pieces and start far more workers than planned.
