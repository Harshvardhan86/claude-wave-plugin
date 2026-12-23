# shell
Question: Does the wave write or change a shell script, a command-line tool or a version-control hook?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0997 must When a shell script that treats any pipe failure as an error searches the output of a command
- Check: Save the output to a variable or file and search that, not a live pipe into a quiet, first-match or first-lines reader. Test with output larger than the pipe buffer that matches on line one, and with no match.
- Why: The early exit breaks the pipe, so text that is present is reported as missing and the check gives the opposite answer.

### L-0998 must When the exit code of a build, test, scan, push or wrapper script decides what happens next
- Check: Run it without a pipe, log its output, save its exit code in the next statement, and quote that code and the totals line. A wrapper script exits with the first failing code; a test with a failing inner step proves it.
- Why: A pipeline or a wrapper can end with success after a failed step, so a failing suite reads as passed.

### L-0999 must Before writing a whole file at a path that version control ignores or does not track
- Check: Check whether the file exists. If it does, read it, keep a dated copy beside it and merge the new setting in; a comparison with the copy shows only the intended lines changed.
- Why: Version control cannot restore an untracked file, and its lost settings show up later as a misleading failure.

### L-1000 must When a text search for secrets, names, licences or forbidden words decides a project gate
- Check: Call the real search program, not a shell wrapper, and print which program ran. The gate fails when the count is empty or not a number, and every run also finds a planted hit.
- Why: A wrapped search can skip a file silently and still return the exit code of a clean result, so unsearched content passes.

### L-1001 must When an inspection needs a value from a configuration file or a script
- Check: Read the value with text tools; never source, run or evaluate the file, here or on a remote host, whatever its name suggests. Only exception: one literal, known settings file that a service's own read-only command needs.
- Why: Loading a file runs whatever it contains with the reader's rights, so a read-only look can replace live code or restart services.

### L-1002 must When a script reads empty command output as clean, absent or safe
- Check: Check the exit status first: list the exit codes that are valid answers for each probe and treat every other code as an error. A test makes the probe fail and expects no clean verdict.
- Why: A failed command also prints nothing, so a failure is taken for an all-clear and something may be deleted or passed.

### L-1003 must When a script restores or extracts a copy and then inspects it
- Check: The script stops at the first error, asserts that it is inside the restored copy before it measures anything, and fails when it is given a deliberately broken backup.
- Why: After a failed restore the later commands can read the live data and report a broken backup as a perfect match.

### L-1004 must When a script or job wrapper prints diagnostics about its environment
- Check: The script prints only an allowed list of variables, never the whole environment, and a scan of its logs for credential patterns finds nothing.
- Why: The host can hold credentials unrelated to the job, and a full dump copies them into many logs.

### L-1005 must When you add or change a version-control hook
- Check: Write it in portable syntax that the system's default shell supports. A test runs the hook under that shell with one planted violation for each guard in it, and every one is refused.
- Why: Syntax that the executing shell does not support can turn every guard in the hook into a silent pass.

### L-1006 should When a script is fed to a local or remote shell through standard input
- Check: Give every child command that reads input an explicit empty input, or run the script from a file. The script prints an end marker, and the caller fails the step when the marker is missing.
- Why: A child command swallows the remaining lines, so the last checks never run and the step is recorded as passed.

### L-1007 should Before real data depends on a tool option such as "do not overwrite"
- Check: Run the installed version against the real destination with a planted conflict that the option must refuse. Expect a known failing exit code and confirm that the existing file is unchanged.
- Why: Some subcommands ignore a no-overwrite option and replace files without a message.

### L-1008 should When a command, script or job needs a password, token or key
- Check: Read the value at run time from an owner-only file, standard input or a build secret, never as a literal. Search scripts for environment dumps, traces and echoes of it; set oddly named variables with an environment command, not an export.
- Why: A literal value ends up in logs, shell history, process listings and shell error messages, and then counts as leaked.

### L-1009 should When a script asks a person to type a confirmation or sign in
- Check: Test for an interactive terminal before any side effect. Without one, exit and print the exact command to run in a normal terminal; a test without a terminal expects that exit and no change.
- Why: Without a terminal the prompt hangs or fails after earlier steps have already changed something.

### L-1010 should When a script puts a supplied or parsed identifier in a file path or a remote or privileged command
- Check: Match the whole value against the allowed characters and length first, and do nothing on a mismatch. Tests with empty, malformed and hostile values show that no file is touched and no command is sent.
- Why: An unexpected value can point the tool at files or objects it does not own, or run as a command.

### L-1011 should When a script writes fetched or generated content over a live file
- Check: Assert that the content is not empty and parses, keep a copy of the original, and read the result back. A test with an empty and a malformed payload shows that the live file stays unchanged.
- Why: Strict shell modes do not reliably stop on a failed capture, so an empty file can replace a live configuration.

### L-1012 should When a script or job launches a command-line tool that may read standard input
- Check: The written launch command redirects input from an empty source or supplies it, in the foreground as well as in the background. A guard or review refuses a launch that leaves input open.
- Why: The tool waits for input that never comes and looks healthy, so a job can hang without anyone noticing.

### L-1013 should When a command must run in another folder or worktree
- Check: Pass the folder as an argument, use absolute paths, or keep the folder change inside a subshell. Before starting a job or writing output, print the working folder and confirm that it is the project root.
- Why: A folder change can last across calls, so later commands act on the wrong tree and output is saved where nobody looks.

### L-1014 should When a note or document with backticks or code marks is written through a shell here-document
- Check: Quote the delimiter or write the file with an editor, and add values that must expand in a separate step. Before using the file, search it for a phrase that stood between backticks and confirm that it is there.
- Why: With an unquoted delimiter the shell runs marked-up text as commands and drops it, so the reader gets an incomplete file.

### L-1015 should Before you back up, edit or replace a configuration file or shared document that may be a link
- Check: Resolve the path to the real file and use it for the backup, the temporary file and the rename. Confirm afterwards that the link is still a link and that the real file has the new content.
- Why: A rename onto a link replaces it with a private copy, and the other readers stop receiving updates.

### L-1016 should When you save a command's output to a file as evidence
- Check: Redirect standard output first, then join the error stream: > file 2>&1, never 2>&1 > file. Prove the capture with a command that writes only to the error stream: its text appears in the log.
- Why: Redirections apply from left to right, so the reverse order leaves the errors out and the saved log looks clean.

### L-1017 should When a test command or package script selects test files with a recursive wildcard
- Check: Quote the pattern so that the test runner expands it and not the shell. Then check that the number of test files run equals the number of matching files in the tree.
- Why: A basic shell expands a recursive pattern as a single level, so test files are dropped while the command still passes.

### L-1018 should When checking whether a leaked credential is still stored somewhere or still valid
- Check: Compare hashes, or read the value from an owner-only file, and pass all output through a redactor; no command holds the literal value and no record holding it is copied. Revocation stays an open item until done.
- Why: Each check that spells out the value writes the secret into one more log or history file.

### L-1019 should When a script runs a command on a remote host through a wrapper
- Check: Run the wrapper once with an expired sign-in and once with a failing remote command; expect a non-zero exit and a clear message both times. Until that is proven, search its output for connection errors before using it.
- Why: A wrapper that always reports success turns a failed connection into an empty result that looks valid.

### L-1020 should Before a command runs that may print a credential, such as a remote address or a settings file
- Check: Pass the output through a filter that matches the value of the secret, not its key name. Test the filter on several assignment styles, an address with an embedded credential and an error message.
- Why: Error messages and unusual assignments expose credentials that a filter on key names misses.

### L-1021 should When you write or repair a guard that inspects shell commands
- Check: Split the command into segments with quoting respected, drop here-document bodies, follow folder changes and test each real command word. Keep cases it must allow (a mere mention, an unresolved path) and forms it must block.
- Why: A guard that matches words anywhere refuses correct work, misses other spellings and teaches people to ignore it.

### L-1022 should When a shell script is set to exit on any error
- Check: Run it on input with zero findings: it reaches its end and checks run equal checks defined. It uses full if statements, a success return ending each function, plain assignment for counters and a fallback for no match only.
- Why: A zero, false or no-match result counts as an error, so the script stops silently exactly when everything is healthy.

### L-1023 should When a process manager, a scheduler or a remote non-interactive shell will start a command
- Check: Use full program paths, set the search path in the script and switch on each tool's non-interactive option. Prove it with one run to the end from an empty environment, with no terminal and input closed.
- Why: The login profile is not loaded and nobody can answer a question, so a command that worked by hand fails or hangs.

### L-1024 should When writing a script that creates a sandbox, clone or temporary build folder
- Check: Delete the folder in an exit handler that covers success, failure and the stop signals. After a run of each kind, check that no folder with the script's prefix remains.
- Why: Leftover copies pile up, fill the disk and make later runs fail.

### L-1025 should When a guard refuses a harmless command because its text mentions a guarded action
- Check: Put text that is only data in a file and pass the file; rewrite a misread command in an equivalent plain form that does the same thing and stays open to inspection. Record the misfire as a guard test; never bypass the guard.
- Why: Retrying the same text wastes time, and a bypass removes the protection from the commands that need it.
