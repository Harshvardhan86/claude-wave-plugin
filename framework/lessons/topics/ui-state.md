# ui-state
Question: Does the wave change how a screen, apart from its forms, loads data, computes figures or reacts to events?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0727 must When a displayed figure is computed from one or more reads
- Check: Write a criterion and a test for loading, for a failed input and for a true zero, each visibly different. If an input cannot be read, show the raw source value beside an explicit unavailable marker and no computed result.
- Why: A default zero or a partly computed figure looks authoritative, and people act on it.

### L-0728 must When a screen gains editing on a shared form, buffer or lock, or a busy flag blocks an action
- Check: Make a matrix of the running operation against the one that starts: each conflicting cell, in both directions, has a guard and a test. For each ending (success, cancel, error, close), a test shows that the blocked action works again.
- Why: An unguarded direction overwrites a record and reports success; a flag that is never cleared blocks the action for good.

### L-0729 must When a view is embedded in another, or an old event path stays beside a new one
- Check: After mounting, list the handlers that respond to each user action and leave exactly one. A test repeats the action quickly and asserts one effect per press.
- Why: Double handling is worst for destructive commands: a second delete silently removes another item.

### L-0730 must When a control copies, applies, submits or pre-fills a computed figure
- Check: Keep the control disabled until every input to the figure has loaded. A test holds one input read pending, then fails it, and asserts both times that the control is disabled and no field was filled.
- Why: An early click commits a value that was never correct.

### L-0731 should When a page component acts on its initial state, or checks whether it is already mounted
- Check: Read the platform's live state, not a flag one callback sets, and test each way callers create it, including ready-made markup with the state set. One guard test loops over all components and asserts no events before the first user action.
- Why: Life-cycle callbacks run in a different order for each way of creation, so a test of one way hides the defect.

### L-0732 should When a control starts a request that changes state
- Check: Track requests in progress per form or per item, and return at the handler's first line if one is running there; disabling the control is only an addition. A test calls the handler twice at once and asserts one request.
- Why: A disabled state takes effect only after a redraw, so a quick double click still sends competing requests.

### L-0733 should When an object created at start-up uses a resource that connects on first use
- Check: In its constructor, read a plain connected flag and subscribe only if already connected; otherwise wait for the connected event. A test starts the application and counts connections: 0 while idle, 1 after one explicit connect.
- Why: Building the object opens connections before sign-in, and they can pile up while the application idles.

### L-0734 should When a screen can hold unsaved work
- Check: Test each exit against each kind of unsaved state, pending buffers included. In-app exits offer save, discard and stay; reload, tab close and typed address get the browser's warning; forced exits, such as a lost connection, skip the dialog.
- Why: A guard inside the application does not see a reload or a tab close, so work is lost without a word.

### L-0735 should When a separate request cancels or ends an action that the user started earlier
- Check: Build that request from the target and options captured when the action began, not from the current selection. A test changes the selection in between and asserts that the original target receives it.
- Why: After a changed selection, the request ends the wrong item and the original action keeps running.

### L-0736 should When the server refuses an action on a screen until an earlier step has been saved
- Check: Do the earlier step automatically on entry or first use, or disable the control and name the step to do first. A test opens the screen fresh and uses the dependent control before anything else.
- Why: A first-time user reaches the control before the step that it depends on, and nothing happens.

### L-0737 should When behaviour moves into a shared component or service, or a consumer breaks after such a move
- Check: Search every consumer for handlers bound to the affected events and remove them all in the same change; offer a property or method for side effects still needed. A browser test inside a real consumer asserts one effect per action.
- Why: Both copies run on each event and repeat or undo each other, while the shared component's own tests stay green.

### L-0738 should When a component or service subscribes to events, navigation or a long-lived stream
- Check: Register the removal in the same place, tied to the destruction of the subscriber. A test creates and destroys the component several times and finds one active listener after the last creation.
- Why: A leftover listener writes into a destroyed screen and leaks from one test into the next.

### L-0739 should When a screen can load or refresh the same data again before the first reply arrives
- Check: Number the requests and ignore every reply except the one to the latest. A test resolves two calls in reverse order and asserts that the newer data stays on the screen.
- Why: A slow old reply overwrites newer data with no error or warning.

### L-0740 should When code observes changes in an element tree and also writes to that tree
- Check: Flag own writes and, when draining the queue, skip only those records; never disconnect the observer around a write. A browser test on the production build makes an outside change in the same batch as an own write; both must take effect.
- Why: Disconnecting discards the queue of pending changes, so changes made by others in the same batch are lost.
