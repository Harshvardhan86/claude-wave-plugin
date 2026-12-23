# reports
Question: Are you about to write to the user or others about status, readiness or a finish time?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-1306 must Before telling anyone that a work package or release is ready, done or safe to merge
- Check: List each verification step as passed, waived or not run with the reason, the covered commit (the one delivered), the default-build result and the known failing tests. If a step did not run, ask the user to rule on it before saying ready.
- Why: The reader takes a partly verified state for a finished one and makes a release decision on it.

### L-1307 must When a figure or technical finding you write down could be taken for a measurement
- Check: Label each one as measured, read in the source, inferred or unavailable. Beside a measured figure give the command, the exact scope and the path of the raw data; the label stays with the figure when it is copied.
- Why: An estimate copied from author to author soon reads as a measurement, and others act on a guess.

### L-1308 must Before you tell someone that a fix works or that a reviewed change is correct
- Check: Open the finished evidence behind each statement of fact. Put everything not built, run or observed in a separate untested list, each item with the step that will measure it.
- Why: Readers take every statement as observed unless told otherwise, and one false claim costs the trust in the rest.

### L-1309 must When you report test counts or a probe result, or call a gate green
- Check: Name the test level and, per suite in the full list, the passed, failed and skipped counts, copied from the finished raw log of that exact step, which you name. Headline any suite without a result; say "all" only when every line finished.
- Why: An omitted or unfinished suite is read as a passing one, and work is released on a partial run.

### L-1310 must When some workers of a parallel run failed or were cut off and you combine the rest
- Check: Open the combined report with units dispatched, units returned and a list of the missing ones. Run those again, or mark the conclusions they affect as not cross-checked.
- Why: A summary built from the survivors reads as if it covered everything, so nobody knows which facts are missing.

### L-1311 must When an investigation or audit ends in a verdict that others will act on
- Check: Before the verdict goes out, have a separate reviewer try to refute it. Store the refutation beside the report with each correction and a statement on whether the verdict stands; where they differ, the refutation wins.
- Why: Readers act on the first confident document, even when it holds errors that a refuting pass would find.

### L-1312 must When reporting that configuration changes are complete
- Check: Give three counts: merged, deployed, and verified by an observed effect. List every difference between them as open work with a date.
- Why: Merged changes pile up and take effect together at an unrelated deploy, and some never have an effect at all.

### L-1313 should Before you write a clock time, a weekday, a date, a deadline or an elapsed duration
- Check: Read the system clock in the same step and copy its output, or let the command insert the time; never use memory or added-up durations. Show people their local time with the zone label; universal time is only an extra.
- Why: An agent has no reliable sense of elapsed time, so remembered times drift, and a time in another zone is misread.

### L-1314 should When a message mentions a check that did not run, an unfixed finding or work left for later
- Check: Write the backlog entry in the same turn and quote its id in the sentence that names the item. At the close, confirm that every id quoted in reports exists in the backlog.
- Why: An item named only in a report or a conversation is lost when the session ends.

### L-1315 should Before you quote a figure from an earlier session, note or report
- Check: Measure it again, show its date, population and method, and openly correct an earlier value that was wrong. If the raw output is missing or a second method disagrees, mark the figure "not reproduced".
- Why: A stale or wrong figure keeps being repeated and sends readers to do work that is not needed.

### L-1316 should Before you share an analysis report written by a delegated worker
- Check: Have a separate dispatch sample claims from the report and derive them again from the raw data. Its note lists the sampled claims, the new values and the corrections made.
- Why: A first pass often holds a wrong or understated claim, and readers act on it.

### L-1317 should Before you write that work is blocked by a sign-in, a permission or missing access
- Check: Run the cheapest probe of that access again in the same turn. If it passes, do the work; if it fails, put the time and result of the probe in the status.
- Why: Access often returns without notice, so work can wait for hours on one old failure.

### L-1318 should When reporting the state of a change request or an automated run
- Check: Query the live state and read the end of the shared hand-off in the same turn. Put the time of that query on the status line.
- Why: Another session may have finished or changed the work, so the report describes something already past.

### L-1319 should When someone asks when a release or planned work will be ready, or you state a delivery time
- Check: Quote best, likely and worst from a milestone in the written plan, in hours or minutes, with assumptions and the recent gate failure rate; if none fits, plan first. Before moving one, record old and new value, cause and what is cut.
- Why: A single or remembered time is taken as a promise, drifts from message to message, and the deadline passes without anyone declaring it missed.

### L-1320 should When you are about to tell someone how to get unblocked, or that an item is unblocked
- Check: List every condition in the deployed version that can block the action, with its current value for the affected item. If the action does not change what blocks the item, say that only the fix will help.
- Why: Plausible advice fails for exactly the item in question, or clears one block and leaves the next.

### L-1321 should Before you say how long a gate, test run or delegated task will take, or when it will finish
- Check: Start from each job's recorded duration in the last comparable run, name the file, and scale by the past overrun of such work. If it is running, read from its live log the whole units done and left, and whether they run in series.
- Why: Durations from memory, or progress seen inside the first unit, give times that are far too early, and every plan built on them slips.

### L-1322 should When you write a status update while delegated agents are still working
- Check: Show one row per running agent: start time, elapsed time, estimate, last milestone, next milestone and blocker. Add completed over total and the expected finish.
- Why: The user cannot tell steady progress from a stall and has to ask what is running.

### L-1323 should Before you tell anyone that a run, a build or a job has finished
- Check: Read its result and quote the result line or the exit code beside the statement. Otherwise say that it is still running or that its state is unknown.
- Why: A run that has only started, or has gone silent, is announced as complete and the statement must be withdrawn.

### L-1324 should When the user asks a direct question
- Check: Answer it in the first sentence, in plain words. Put supporting facts and status after the answer, each fact marked as measured or inferred.
- Why: The answer is lost under status text, or an inference is taken for a measurement.

### L-1325 should When a report or document is delivered to the user as an online page
- Check: Also save a standalone copy that opens without the hosting service. The completion report gives both the link and the absolute path of that file.
- Why: Without a local copy the user cannot keep or share the page independently.
