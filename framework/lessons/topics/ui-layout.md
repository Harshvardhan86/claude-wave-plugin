# ui-layout
Question: Does the wave build or rearrange a page, or change styles, fonts, overlays, visual components or their library?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0717 must When a tooltip, menu or floating box opens at a screen edge or in a table, toolbar or clipped area
- Check: Open it on the first and last item and near the bottom edge, at a wide and a narrow width. Neither the viewport nor a clipping container cuts its measured box, which sits next to its trigger; view a screenshot, not only stored offsets.
- Why: An overlay on an edge item is cut off or drawn off screen while its text is still found, so presence checks pass.

### L-0718 must When a drawer, dialog, banner, floating element or decorative layer is added to a screen
- Check: In a real browser, open each overlay, move it to its extreme positions if it can move, and look up the topmost element at the centre of each essential control. It must be the control itself or a child of it.
- Why: Visibility and size checks still pass when a control is buried, so users cannot reach it and no test reports it.

### L-0719 should When a change sets a width, wrapping, truncation or font for text that varies in length
- Check: Render each field's longest production value or validator limit, and one with no break point, at the narrowest and widest widths, with a wider font, large text and display scaling. Boxes and screenshot show no clipping; long text wraps.
- Why: Short sample text and the fonts of one computer hide the clipping that real data or another font causes.

### L-0720 should When an app and a library it uses, adds or upgrades may define the same font, style or element name
- Check: List every key declared on both sides, then give the app its own key or switch off the library copy by its documented opt-out. A real-browser test with both loaded in their real order asserts which definition takes effect.
- Why: The later definition silently replaces the other, so icons turn into text or styles change without an error.

### L-0721 should When a shared style rule, selector or component is about to be changed or removed
- Check: Before the commit, list every screen that uses the rule, selector or component, and attach a before and an after screenshot for each listed screen.
- Why: A rule that looks idle on the page being fixed can be essential on another page, which then breaks unnoticed.

### L-0722 should When most users of an application are known to view it at one particular screen size
- Check: Record that screen size and its layout breakpoint in the criteria. Run the main user flows at that exact size with the longest set of controls, and assert that no control overflows its container.
- Why: A larger development window can fall under another breakpoint and hide that controls are cut off at the size people use.

### L-0723 should When a screen needs an element that the component library or shared code already provides
- Check: Look in the library first and name the components to reuse in the brief. Review rejects look-alike markup, forked or restyled copies and undefined token names; a custom element needs a record that no equivalent exists.
- Why: Copies stop receiving fixes, drift in look and behaviour, and break in other themes.

### L-0724 should When a whole page, even a minor one, is built or its layout is rearranged
- Check: List layout criteria per route: the width is used, neighbouring panels line up, fields sit on a grid, any large visual area fits the viewport. Review a full-size screenshot of each route against them.
- Why: The first arrangement that works often wastes space and looks broken, and people judge a product by its weakest screen.

### L-0725 should When a wave adds a component, badge, indicator or visual state
- Check: Capture the running application's existing states and list their computed values, each with its source element. Use only listed values; a value without a source is an OPEN item with a mockup in context to approve.
- Why: Invented values, even from a popular default palette, change the look of the product without consent.

### L-0726 should When a change to spacing, sizing or alignment is about to be verified
- Check: Capture the changed screen at desktop and mobile widths, and in left-to-right and right-to-left text, wherever the product supports them. Assert in each that nothing overflows its container.
- Why: A fix that is correct on a wide left-to-right screen often overflows or misplaces controls in another arrangement.
