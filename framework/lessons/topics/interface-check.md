# interface-check
Question: Is the look of a page, document or picture a main thing that must be accepted in this wave?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0670 must When a user-facing behaviour has changed and the test suite is green
- Check: Start a fresh server, walk the real route from a cold start, and open and read a screenshot of each step. Attempt any action that must be blocked, and compare any stored record with what was entered.
- Why: Suites and reviews can pass while the live screen is broken or never calls the new code.

### L-0671 must When a route, screen, panel or dialog is added or renamed, or navigation is reorganised
- Check: Search the source for what opens each route, screen, panel and dialog, and fail on any that no visible control leads to. Then click each opener and confirm that its target really opens.
- Why: A finished and tested screen that nobody can navigate to is an undelivered feature.

### L-0672 must When a change touches a create, edit or copy form that opens in a dialog
- Check: Capture the dialog on opening, after a few idle seconds, after each input change, after submit and after a reload with it open. Assert that no value changes while idle and that the stored record, read from the service, equals the input.
- Why: Events that fire after the first render can change values unseen, so a dialog that opens well can still corrupt stored records.

### L-0673 should Before handing a report, guide, form, dashboard or other page to a reader
- Check: Open it in a real browser at about 400 and 1920 pixels and at the reader's own width, in light and dark themes, top to foot with all sections expanded. Read each picture and assert that scroll width does not exceed visible width.
- Why: Squeezed, clipped or wrongly coloured content passes every file check, and the reader is the first to see it.

### L-0674 should When you change how a screen, notice, form or control state looks, even by one colour
- Check: With the same change, not in a later batch, open a real-build screenshot of each changed element and state in every theme, including no theme chosen and the untouched empty form. Record a verdict on contrast, layout and overflow.
- Why: Functional tests check structure, so invisible or overlapping text survives, often in the theme nobody opens.

### L-0675 should When screenshots are saved or a visual check is claimed, before the result is accepted or passed on
- Check: The lead opens the images, first view first, and per changed item notes what one newer than the last edit shows against the reference, quoting visible text or table cells. Reports without such notes, or from element queries alone, go back.
- Why: Visible faults pass automated checks and sit in saved pictures that nobody has read, and the last edit can add new ones.

### L-0676 should When the build changes or screenshots are taken again after a visual sign-off
- Check: Open every new image and record its file, build id, inspection time and verdict. Refuse the sign-off when an inspection is older than its file or belongs to another build.
- Why: New visual faults hide behind an approval that was given to pictures of an earlier build.

### L-0677 should Before you report that a page or an interactive API reference works
- Check: Open it in a real browser, read what it renders and keep the screenshot; a status code or size is not evidence. For an API reference, also check that its assets load, every endpoint is listed and sample live responses match it.
- Why: An error page or an empty page can return a success status with a plausible size.

### L-0678 should Before committing a change that affects layout
- Check: Open a screenshot of every affected route or tab at each supported width, the narrowest desktop width included, and note what it shows. Pair it with a layout assertion that was seen to fail on a planted fault.
- Why: Presence checks pass, and one comfortable width looks right, while a key column wraps or text is clipped.

### L-0679 should When a tool has generated or repaired a document, report, page or preview
- Check: Render every page or view to an image and open it, even when all automated checks pass. Store the images with one written observation per page next to the automated results.
- Why: Overprinted text, missing footers and stretched columns pass structural checks, which cannot see layout.

### L-0680 should When every review of a new or rebuilt interface has passed and release is the next step
- Check: Run three separate passes: a newcomer uses it without guidance, a breaker forces degraded states, and a third compares it with its contract and names tests that cannot fail. Each finding has exact steps to reproduce.
- Why: Reviewers who set out to confirm single tasks miss faults of the assembled product and tests that can never fail.

### L-0681 should When a control has a disabled, selected, error or read-only state
- Check: Render the control twice with only that state changed, and fail the test when the two images are identical. Then confirm by eye that the difference is easy to notice.
- Why: A disabled control can carry the right attribute and still look exactly like a live one.

### L-0682 should When you edit screen code that several pages share
- Check: List the routes that load the same bundle, the route guards that use the edited service, and the event handlers it can trigger. Walk each one and record a result per row.
- Why: A shared handler can break an unrelated journey while only the repaired flow is walked.

### L-0683 should When you walk a screen in a browser and judge it by the picture alone
- Check: Save the console and network logs beside the screenshot and state the number of console errors and of responses with status 500 or above. The screen passes only when both numbers are zero.
- Why: A page can look right while requests fail underneath.

### L-0684 should When you list the screens to cover in the last walk before a delivery or a demonstration
- Check: Build a table from the version-control list of changed production files: each file, the screens it affects and one cold-start screenshot per screen. A file that affects no screen says why.
- Why: A list made from memory leaves out the screens that nobody was thinking about.

### L-0685 should When you compare screenshots of two versions of a user interface
- Check: Turn animations off or wait until they end, and capture both versions at the same moment. Before reporting a regression, compare the computed styles and the style files of both.
- Why: An element caught while fading in looks broken, and time goes into a regression that does not exist.

### L-0686 should When a user says that a feature area is broken or full of gaps
- Check: Walk the reported flow in a real browser from a cold start, with one screenshot per interaction and a list of the faults seen. Date the walk log before any code audit starts.
- Why: Faults of behaviour and state do not show in source text, so a code audit alone returns speculation and misses them.

### L-0687 should When a change that renders screens passes its tests, before automated code scans start
- Check: A reviewer who did not build it compares real screenshots with the design, one verdict per route, data state and key kind of user. Departures go to the owner as fix options and are fixed before scanning starts.
- Why: Passing tests do not prove that the design was followed, and departures surface late, mixed with the results of code scans.

### L-0688 should When you audit an interface against its design
- Check: Capture the running screen in every state and drive every open, drag, select and resize action in a real browser. Then trace each mismatch to its source line; an audit from source alone is incomplete.
- Why: Reading source misses defects that appear only when parts are composed, resized or opened.

### L-0689 should When buttons, links or service calls are added or audited
- Check: A script lists the request paths and navigation targets in the client, compares them with the routes registered in each supported configuration, and fails on any address without a match.
- Why: A button wired to a missing address passes its component tests and leads the user to a dead end.

### L-0690 should After a feature branch is merged into an integration or release branch
- Check: Run the browser tests for the changed screens and a fixed list of core journeys on a local stack after every merge. Start the full end-to-end run after the first merge, not after the last.
- Why: Unit tests can pass while focus or clicks are broken, and after several merges nobody can tell which one caused it.

### L-0691 should When a figure or diagram puts text inside drawn boxes
- Check: Measure in a browser that each label fits inside its own box with a margin, at a wide and a narrow width and in every theme. The check fails when it measures no pairs, and a planted overflow proves it.
- Why: Checks for overlapping labels or page overflow stay green while text spills over the border of its box.

### L-0692 should When a change adds or alters a colour
- Check: Confirm that the value exists in the shared token set, and compute the contrast of every affected text and background pair. Small text needs at least 4.5 to 1.
- Why: Pairs that look fine often fall short of the threshold, and an invented shade looks deliberate in review.

### L-0693 should When a browser automation tool refuses to open a local file address
- Check: Serve the page from a temporary server on the loopback address, on a free port and with a time limit. Afterwards show that the server and the browser have ended and that no capture is left in the project folder.
- Why: Otherwise the render check is skipped, or a server, a browser and stray images are left behind.
