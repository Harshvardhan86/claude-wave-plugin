# ui-forms
Question: Does the wave add a form, or change how one is filled, checked, saved or submitted?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0741 must When a server reply fills or refreshes a form that the user can edit
- Check: Test typing as soon as a field is enabled and typing while a delayed save reply is pending. The typed text survives the reply, or every input was locked during the wait; locking only the save button fails.
- Why: Text typed during a slow load or save is silently replaced by an older copy.

### L-0742 must When a multi-step form can be saved and resumed, or a change touches one that can
- Check: At each step enter distinctive values and leave it once by next and once by save; then clear browser storage and reopen in a new session. Every field and the current step return from the real server, and the form can still be submitted.
- Why: State held only in memory looks correct until the form is loaded from storage, so the loss first shows to a returning user.

### L-0743 must When client code protects existing values by detecting the edit route or edit mode
- Check: Table every guard against every route that opens the form with existing data, copy and duplicate included, with one test per cell. Name the guards that stay edit-only and give each a negative test.
- Why: A copy route falls into the create behaviour, and automation silently overwrites the copied values.

### L-0744 must When code fills a form field by itself from a derived default or the only available option
- Check: Fill only a field that is blank and enabled. List every route that mounts the form, read-only ones included; tests show that a manual choice survives a redraw and that a read-only route changes nothing.
- Why: The user's choice snaps back to the suggestion, and a read-only view shows a value that differs from the stored one.

### L-0745 must When a new control opens an existing form whose submit depends on validation
- Check: Submit from that control through the real form: a cold-start end-to-end test, or a test that mounts the real form and checks its submit state for empty, partial and full data. A stubbed form is not proof.
- Why: A required value that the new entry point never sets keeps submit disabled while every unit test passes.

### L-0746 must When a callback that fires on any page change writes form values
- Check: Each function that writes first checks whether the form creates a record or edits a saved one. List the guarded functions and the exempt ones with a reason, and test each writer in both modes.
- Why: An adjustment meant for new records runs on saved ones and overwrites stored values.

### L-0747 must When code changes a form field with its change events turned off
- Check: List the listeners that the silent change bypasses and, in the same step, update every staged copy they maintain. The test reads the saved record, not the visible field.
- Why: The save path may read the stale copy, so old data is stored while the screen looks right.

### L-0748 should When a button that acts on saved data is on a screen that can hold unsaved edits
- Check: Save first, then run the action with the version the save returned; if the save is refused, show why and do not run the action. Test: edit a field, press the button without saving, and find the edit in the stored data.
- Why: The user acts on what the screen shows while the server uses the last saved copy, so old values are used or correct ones are refused.

### L-0749 should When a dropdown or other form control feeds a typed server field
- Check: Add a contract test that loops over every option of the control, builds each request body with the real client code and requires the server's own validation to accept it.
- Why: The label shown and the code the server expects each pass their own tests but never meet, and the action always fails.

### L-0750 should When a multi-step form lets the user move on without saving
- Check: Store the data at every step change, or prove that no later action refills the form from the server. Walk it with only the next button, trigger an upload or refresh, then compare every field with the stored record.
- Why: Users treat the next button as a save, and a later refresh can blank a whole step that was never stored.

### L-0751 should When a form offers a choice of outcomes and has one or more submit or retry buttons
- Check: For each button and each selectable outcome, a test asserts the value actually sent. A button that supports only one outcome names it in its label, or is disabled when another is selected.
- Why: A button wired to one fixed outcome ignores the choice the user made and leaves the user blocked.

### L-0752 should When a screen that edits a saved record offers discard, cancel or revert
- Check: Edit an existing record, discard, and assert that the last saved content returns, also after a save made in the same visit. Repeat on a record that was never saved.
- Why: Discarding a few edits erases content that was saved earlier.

### L-0753 should When a form or bulk submission takes several entries at once
- Check: Save the valid entries, or show the form again with all input kept; name the invalid one, never skip it silently, and redirect only after success. Test a submission that mixes valid and invalid entries.
- Why: A redirect on the first error throws away everything the user typed, or a silent skip loses entries unnoticed.

### L-0754 should When one button both saves and cleans up, or a dialog offers several ways to finish
- Check: Each button's label says what happens to the unfinished item, and the code that destroys the item is separate from the code that keeps it. A test presses each button and reads the stored result.
- Why: A shared handler drops the item that the user chose to save.

### L-0755 should When a form uses a checkbox, switch or similar control that is custom or from a component library
- Check: Make three assertions per control in a real browser: the label text is drawn, assistive technology receives a name, and a click on the label changes the form value. Open a screenshot to confirm the label.
- Why: A component may provide only one of these, so tests pass on the accessible name while sighted users see no label.

### L-0756 should When a change adds or exposes a rule that can refuse a form, or edits the message it shows
- Check: List each refusal with the row or control it is shown on, the visible label it uses and its remedy. A test triggers it, finds it there, and finds the control to change, by the words in the message, present and enabled.
- Why: A general banner or an internal field name leaves the user unable to tell what to correct.
