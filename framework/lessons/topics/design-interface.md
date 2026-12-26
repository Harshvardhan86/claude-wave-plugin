# design-interface
Question: Does the wave change a request, reply, event or payload that passes between the project's own components?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0609 must When a change touches a client request or a server route
- Check: A test joins the list of client requests with the registered route table and fails on a wrong path, method, parameter name, value type or response field. Record at least one unmocked call per endpoint.
- Why: Mocks accept any invented contract, so both sides pass their own tests while a button calls a route that does not exist.

### L-0610 must When a number with a unit passes from one component to another
- Check: Write a unit table: label, stored value, payload and the unit the consuming line expects. For each unit shown to users, and at the maximum allowed value, a test asserts the value sent and the value the consumer uses.
- Why: A missing or repeated conversion makes the value wrong by orders of magnitude, and nothing refuses it.

### L-0611 must When an update request may leave a field out
- Check: Test every optional field three ways: absent keeps the stored value, null clears it (refused only where the field is documented as mandatory), and an explicit false or zero is stored.
- Why: An omitted flag silently overwrites stored data, or a field can never be cleared.

### L-0612 must When you change a field, naming rule or schema of a shared payload
- Check: List every producer of that payload in the design record, including scripts and tools in other languages, and change them together. One parity test per producer compares its output with a shared example.
- Why: Producers that share no code drift apart without any failing test.

### L-0613 must When you change the code or format that a server route returns for a refusal or an error
- Check: From the route registration, list every route of the same handlers, its refusal code and all readers, also outside the repository. Assert a non-success code for a refusal on each route; a true no-op stays a success.
- Why: An unfixed sibling route answers a refusal with a success code, and the user is told that the action was done.

### L-0614 must When code waits for an event or a status before it goes on
- Check: Name the code that produces the event in the design review and show that it does not depend on the waiting step. A test drives the real producer and asserts that the wait ends.
- Why: If only the waiting step can cause the event, the wait never ends and no error is shown.

### L-0615 must When a message passes through a queue or proxy before its consumer reads it
- Check: Remove the message only after the consumer has stored it durably, never when the queue or proxy starts. A test restarts the queue or proxy while the consumer is down and asserts that the message still arrives later.
- Why: The message is discarded before its consumer has seen it, and it cannot be recovered.

### L-0616 must When one component builds an ordered list that another component processes
- Check: Read in the consuming code which element it starts from. A contract test compares the items processed with the items written, for lists of one, two and more items.
- Why: A wrong shared assumption about the starting index silently drops the first item of every list.

### L-0617 must When a message that is resent on a timer also carries a request that changes state
- Check: Take the request out of the repeated message and send it once under its own id. A test repeats the request to a consumer that has finished it and to a restarted one, and asserts that it is applied once.
- Why: A consumer that treats the repeat as new applies the same request a second time.

### L-0618 must When a design reuses an existing status or error channel
- Check: List every writer of that status. A test raises an error, then sends later normal updates, and asserts that the error stays visible until its cause is resolved.
- Why: The error is sent, but the next normal update overwrites it and nobody sees it.

### L-0619 should When a service gains a new condition in which it temporarily refuses requests
- Check: Ship three things in the same change: a distinct code that the caller can read, a message to users that names the cause, and a way to clear it. A test drives the service into the condition and out again.
- Why: A temporary condition that looks like an ordinary refusal is retried forever, and nobody is told.

### L-0620 should When a client starts a long-running operation on another system
- Check: State in the contract what the server does when the client disconnects. If the operation must end, the server cancels it itself; a test cuts the connection midway and asserts this on the server, not in the client.
- Why: A disconnected client cannot send a cancel request, so the operation keeps running and using resources.

### L-0621 should When code subscribes to an event by its name
- Check: Share one definition of the names between both sides. A test drives the real producer, never emits the event itself, and asserts the effect at the final consumer.
- Why: A listener on a name that nobody emits raises no error and looks finished, while updates never arrive.

### L-0622 should When the shape of a payload between two components changes, or a mock server replaces the real one
- Check: A contract test runs recorded output of the producer, and of the mock, for every message variant through the consumer's real parser at a named revision, and compares key names, nesting and value types.
- Why: Each side's own tests prove only its own assumption, so a mismatch between them goes unseen.

### L-0623 should When a change consumes a new message, event or field from another component
- Check: Search the released version of the other component for the exact name, and record the sending location and commit. Do not merge while the only producer is unreleased.
- Why: A consumer whose only producer is unreleased can never fire.

### L-0624 should When a plan or audit counts functions or endpoints across a language or process boundary
- Check: Load the built artefact, list what it really exposes and compare that with every call the other side makes. Publish both counts and the missing names, and keep the comparison as a standing test.
- Why: Declarations and text searches show intentions, not what is really exposed, so a plan built on them can be badly wrong.

### L-0625 should When a reusable component offers a public option with a fixed set of values
- Check: Pass a value outside the set in a test and assert both a warning to the developer and the documented default.
- Why: Silent acceptance leaves the component in an undefined state with no clue to the mistyped option.
