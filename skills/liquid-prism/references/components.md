# Components and defaults

## Styles and material

Resolve customization in this order: local component style, component theme,
native fallback. Keep visuals, geometry, optics, motion and haptics in styles.
The retained button `variant`/`size` and toolbar `size` shortcuts override their
style fields; `PrismSurface` accepts direct material/optical configuration. Null style fields inherit; zero, false
and transparent colors are explicit choices. Nullable nested fields merge;
optical packets replace as a whole. `copyWith(null)` retains an override rather
than clearing it; construct a replacement style to remove that override.

Use `PrismColors.of(context)` and inherited icon/text styling for appearance-aware
colors. Theme `tint` is the accent; theme `foregroundColor` only replaces it on
accent-colored labels and icons (the selected tab and sidebar icons). Regular
glass buttons, toolbar icons and segmented labels use the label color; color them
with `PrismButtonStyle.foregroundColor` or `PrismToolbarStyle.foregroundColor`. Glass follows the app theme's brightness; set a Prism brightness only when
glass should differ from it. Preserve clear/regular native material defaults before tuning optics.
`glassTint: null` follows the device setting where supported; an explicit value
fixes it for the subtree. An explicit blur or optical packet can override the
material's adaptive frost, so inspect app themes before diagnosing the renderer.
With iOS Reduce Transparency on (or `reduceTransparency: true` in the theme),
glass renders as opaque fills with a hairline rim and no backdrop pass; opaque
glass under a test or screenshot is that setting, not a renderer fault.
`renderMode: PrismRenderMode.frosted` in the theme (or on a `PrismSurface`)
draws glass as a flat tinted blur without refraction or rim lighting, the
same path renderers without shader filters take; flat glass on a capable
device may be that setting. Prefer `reduceTransparency: true` when the goal is
no backdrop pass at all.
`MediaQueryData.highContrast` (Increase Contrast) makes glass more opaque and
switches `PrismTheme.colorsOf` to `PrismColors(..., highContrast: true)`.

Shapes: `PrismShape.rect`/`roundedRect` (one radius, continuous or circular),
`capsule`, `circle`, `uneven(topLeading:, topTrailing:, bottomLeading:,
bottomTrailing:, smooth:)` (leading/trailing follow the text direction),
`ellipse`, and `custom(ShapeBorder)` for any outline (optics follow it through
at most 128 points; content clips to the exact path). Only the one-radius
shapes liquid-merge inside a `PrismGroup`. For nested glass use
`PrismShape.concentric(minimum:)` instead of hand-tuned radii: it takes the
enclosing surface's corner radius minus the gap to it. Glass surfaces publish
their shape automatically; wrap non-glass containers in
`PrismContainerShape(shape:, child:)`. With no container it uses `fallback` or
the minimum.

Paint meaningful content behind glass. Stacked glass surfaces, opaque ancestors
and clipping can change the result without a shader defect. Keep room for lifted
lenses to paint outside their resting footprint.

## Actions and state

Use `PrismButton(label: ..., onPressed: ...)` or typed `PrismToolbarItem` actions for built-in styling,
focus, semantics and activation. Ordinary toolbar items receive glass treatment;
raw `leading`/`trailing` widgets retain their own styling. Custom toolbar content
does not automatically become an individual glass button; grouping can supply a
shared capsule. Use `PrismToolbar.group(items: ...)` for a standalone capsule
and `PrismToolbarGroup(items: ...)` as typed toolbar content. Set
`PrismToolbarItem(prominent: true)` for a primary action such as Done: it
stands alone in a tinted capsule instead of hosting a prominent `PrismButton`
in custom content. `role: PrismButtonRole.confirm` does the same; `close`
supplies the close glyph, `destructive` the system red (prefer it over the
deprecated `PrismButton(destructive: true)`), and `cancel` keeps the regular
look, on both `PrismButton` and `PrismToolbarItem`. Set
`PrismToolbarItem(sharedBackground: false)` for an item such as an avatar that
should stand alone without glass, instead of custom content. Each button requires
`label`, including icon, menu and custom-child buttons. Use
`PrismButton.toggle(selected: ..., onChanged: ...)` for an on/off button.

should stand alone without glass, instead of custom content. Set
`PrismToolbarItem(overflow:)` to choose what folds into the overflow "More"
menu when the Duo rail runs out of room: `PrismToolbarOverflow.priority(n)`
(lower folds first, ties from the end), `never` (stays; the rail scrolls) or
`always` (menu only, in every layout). `PrismScaffold.overflowMenu` adds
menu-only `PrismMenuElement`s; `PrismToolbarStyle.overflowIcon` swaps the
glyph. Each button requires
`label`, including icon, menu and custom-child buttons. Use
`PrismButton.toggle(selected: ..., onChanged: ...)` for an on/off button.


should stand alone without glass, instead of custom content. Each button requires
`label`, including icon, menu and custom-child buttons. Use
`PrismButton.toggle(selected: ..., onChanged: ...)` for an on/off button.
Keep glass for the controls layer; inside content (forms, cards) use
`variant: PrismButtonVariant.bordered`, `borderless` or `plain`, the SwiftUI
`.bordered`, `.borderless` and `.plain` styles. They build no glass and keep
the sizes, roles, loading and disabled behaviour of glass buttons; do not wrap
Cupertino or Material buttons for this.

Use `PrismButton.menu` or `PrismToolbarItem.menu` for native iOS popups. Add
`primaryAction` to run an action on tap and open the menu on long press.
Holding `PrismBackButton` lists the earlier pages of its navigator; name each
page with `PrismScaffold.historyTitle` (or the route's `title`) or it is left
out. `PrismBackButton(menu: ...)` replaces the list and
`PrismToolbarStyle(showsBackHistory: false)` turns it off.
Do not recreate the native popup in Flutter or add another gesture detector
around a menu trigger, button, tab bar or control.

`PrismColorWell(color:, onChanged:, onChangeEnd:)` presents the native iOS
color picker; `onChanged` streams selections and `onChangeEnd` gets the final
color on dismissal. Off iOS there is no picker: pass `fallback` to open the
app's own, otherwise the tap does nothing. Do not build a Flutter picker for
iOS.

Values remain parent-owned. Handle proposals in callbacks and rebuild with the
accepted value; external updates and rejected changes are valid. Null callbacks
disable actions. Buttons support `isLoading` and `autoLoading`; app-wide async
exclusivity remains app-owned. Preserve borrowed
controllers/focus nodes and dispose only those the app owns.

Prism's own spoken strings (back, close, search placeholder, clear, cancel,
overflow, sidebar toggles, refresh announcement, dot badge, color well
value) come from

`PrismSearchField(scopes: PrismSearchScopes<T>(...))` shows a glass segmented
scope bar under the field while search is active; give the type argument so the
callback is typed. For tokens pass a `PrismSearchController<T>` (a
`TextEditingController` with typed `PrismSearchToken`s) as `controller`;
backspace at the start selects then deletes the last token, chips carry a
Delete semantics action, clear and cancel remove tokens too, and
`onTokenRemoved` reports removals. iOS software keyboards do not report a
backspace at the start of the text, so do not rely on it as the only way out.
`PrismSearchField(minimized: true)` rests as a 48-point toolbar search button
that expands into the focused field on tap and shrinks back on cancel; give it
a bounded slot such as `Expanded(child: Align(alignment:
AlignmentDirectional.centerEnd, child: ...))` and do not wrap it in another
button or gesture detector.

Prism's own spoken strings (back, close, search placeholder and button, clear,
cancel, search token delete, overflow, sidebar toggles, refresh announcement, dot badge) come from
`PrismLocalizations`. With no setup the back, search, clear and cancel strings
follow Flutter's `CupertinoLocalizations` and the rest are English. Override one
string with its widget parameter (`PrismBackButton.label`,
`PrismSearchField.placeholder`/`clearLabel`/`cancelLabel`,
`PrismTextField.clearLabel`, `PrismBadge.dot(semanticLabel:)`,
`PrismScaffold.overflowLabel`/`showSidebarLabel`/`hideSidebarLabel`/
`refreshingAnnouncement`), or register a
`LocalizationsDelegate<PrismLocalizations>` that returns a
`PrismDefaultLocalizations` subclass for app-wide translations. Construct the
subclass with the locale's `CupertinoLocalizations` (for example from
`GlobalCupertinoLocalizations.delegate.load(locale)`) so strings it does not
override keep Flutter's translations.

Tab bars are compact by default; opt into a bounded full width with
`PrismTabBarStyle(sizing: PrismTabBarSizing.fill)`.
Standalone tab bars do not add safe-area margins. Scaffold-owned tab bars receive
adaptive placement. Avoid nested repaint boundaries in custom tab icons because
foreground refraction currently has that renderer limitation.

## Forms

Use `PrismFormSection(children: ...)` for a short grouped section and
`PrismSliverFormSection(itemCount: ..., itemBuilder: ...)` in a
`CustomScrollView` or `PrismScaffold.slivers` for a long one. The sliver builds
rows lazily and matches the section's margins, corners, separators, header and
footer. Fill both with `PrismFormRow`, `PrismTextFormField` or a
`PrismTextField`, which drops its glass inside a section, and style them through
`PrismFormStyle` or the theme's `form`. `Form.validate` only reaches fields that
are built, so keep fields to check in a `PrismFormSection`. Show a labelled
switch as `PrismFormRow(label: Text(...), trailing: PrismSwitch(...))`; a row
without `child` is one accessibility element, so leave the switch's `label`
unset there.

## Titles and motion

`PrismTitle` supports plain, inline-leading and above-avatar composition.
The bar's `subtitle` becomes the capsule's second line: pass it to the scaffold
or sliver bar, not inside the title's child.
Retain the same title/avatar identity
while changing properties so position and scale can animate together. Do not
cross-fade separately keyed copies or add another size animation around the
package's coordinated transition.

Set `PrismMotion` in button, toolbar and tab styles, and `PrismControlMotion` in
switch, slider and segmented styles. Use `PrismLensStyle` from `primitives.dart`
for lifted lens appearance. Keep slider growth independent from underlay
minification, switch tap lift at its 220 ms default, continuous slider endpoint
fill, velocity deformation and independent tab foreground refraction.
A stepped `PrismSlider` draws no ticks, like native, until its style or the
theme's `slider` style sets `showTicks: true`. For iOS 26 track configuration
use the constructor: `neutralValue` (fill grows from that value),
`enabledMin`/`enabledMax` (input clamps there; the rest of the track is dimmed
and inert), `ticks: [PrismSliderTick(v)]` with `snapsToTicks`, and decorative
`minimumValueLabel`/`maximumValueLabel` widgets that shorten the track.

Use `PrismVisibility` or `PrismVisibility.driven` for glass presence. Preserve interruption,
Reduce Motion and input ownership. Do not transplant a button's press spring
into navigation title visibility or infer native timings from a screenshot.
