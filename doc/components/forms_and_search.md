# Forms, text fields & search

Search fields (minimization, scopes, tokens, autocomplete), text fields, and grouped/sliver form sections. See the [component guide index](../components.md) for imports and theme/style precedence.

## Search

```dart
PrismSearchField(
  controller: searchController,
  focusNode: searchFocus,
  placeholder: 'Search ideas',
  onChanged: filterIdeas,
  onSubmitted: submitSearch,
  onCancel: closeSearch,
  textInputAction: TextInputAction.search,
  style: const PrismSearchStyle(height: 52, showClearButton: true),
)
```

Controller/focus nodes are optional; dispose only the ones your app creates.
The widget owns its omitted resources. It supports input formatters, keyboard
type/action, capitalization, suggestions/autocorrect, read-only input, alignment,
editing/tap callbacks and custom prefix/suffix widgets. A supplied suffix replaces
its clear action; `suffixBuilder` can keep or replace it instead. `onCleared` fires after a nonempty field is cleared, alongside
`onChanged('')`. Cancel clears when necessary, unfocuses, then calls `onCancel`.

Style can change text/placeholder colors, icon/cursor/clear colors, geometry,
material, contour, focus spring and clear/cancel action sizing. Set
`showCancelButton` and `restingInset` in `PrismSearchStyle` to override inherited values. Cancel is hidden
when it cannot fit. Cancel shows while the field is focused; on a search screen
of its own, `PrismSearchStyle(cancelVisibility: PrismSearchCancelVisibility.always)` keeps it
visible and tappable while unfocused, so `onCancel` can close the screen
(tapping it also clears the field). Give search a bounded width and handle keyboard avoidance in
the parent. Native bottom search uses a parent inset of 8 and resting inset of 20.

### Scopes and tokens

```dart
enum Scope { all, mail, files }

final query = PrismSearchController<Tag>(
  tokens: [PrismSearchToken(value: Tag.photos, label: 'Photos', icon: CupertinoIcons.photo)],
);

PrismSearchField(
  controller: query,
  scopes: PrismSearchScopes<Scope>(
    label: 'Search in',
    selectedValue: scope,
    onValueChanged: (value) => setState(() => scope = value),
    children: const {Scope.all: Text('All'), Scope.mail: Text('Mail'), Scope.files: Text('Files')},
  ),
  onTokenRemoved: (token) => refilter(),
)
```

`scopes` shows a glass `PrismSegmentedControl` under the field while search is
active: while the editor is focused, and always when
`PrismSearchCancelVisibility.always` pins the search open. It grows in on the
focus spring, 12 points below the capsule, fills the field's width and belongs
to the field's tap region group. The selection is parent-owned like any
segmented control. Give `PrismSearchScopes` its type argument
(`PrismSearchScopes<Scope>`) so the callback receives your type, and leave room
for the bar when the field sits in a fixed-height slot such as an `accessory`.
`PrismSearchStyle.scopeSpacing` and `scopeStyle` restyle the bar.

Tokens live in a `PrismSearchController`, a `TextEditingController` that also
holds typed `PrismSearchToken`s; pass it as `controller` and add tokens with
`insertToken`, `tokens =` or `removeTokenAt`. The field draws them as chips
before the text and hides the placeholder while any are present. Backspace at
the start of the text selects the last token and a second backspace deletes
it; tapping a chip selects it. Each chip is a semantics element named by its
label with a Delete custom action. Clear and cancel remove tokens as well as
text (`PrismSearchController.clear` does the same), and `onTokenRemoved`
reports every token the user removes. On iOS, Flutter's engine does not report
a software-keyboard backspace when the caret is already at the start, so there
token deletion relies on a hardware keyboard, the Delete action or the clear
button.

### Minimized search

```dart
Row(
  children: [
    PrismToolbar.group(items: [filter, sort]),
    const SizedBox(width: 8),
    Expanded(
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: PrismSearchField(minimized: true, onChanged: filterIdeas),
      ),
    ),
  ],
)
```

`minimized: true` rests search as a lone glass toolbar button with a magnifier,
the way `searchToolbarBehavior(.minimize)` does: a 48-point circle, the measured
size of a lone bottom toolbar item. Tapping it focuses the editor, and the field
widens out of the button on the focus spring while the button fades away. The
field stays open while it is focused or holds text or tokens; cancel clears it
and it shrinks back into the button. A pinned search
(`PrismSearchCancelVisibility.always`) never minimizes. The editor stays
mounted throughout, so focus, the keyboard connection and the text survive, and
toggling `minimized` keeps it mounted too. Under Reduce Motion the field opens
and closes without animating. While minimized the field is as wide as the
button when its parent allows it and grows to the width it is offered, so put
it in a bounded slot: `Expanded` puts the button at the slot's end, and an
`Align` inside it lets neighbours keep their place. The button is named by
`PrismLocalizations.searchButtonLabel`. Hide neighbouring toolbar items from
`onFocusChange` if search should take the whole bar.

### Search bar

```dart
PrismScaffold(
  largeTitle: const Text('Search'),
  accessory: PrismSearchBar(
    field: PrismSearchField(
      controller: query,
      placeholder: 'Artists, songs and more',
      onSubmitted: search,
    ),
  ),
  slivers: results,
)
```

`PrismSearchBar` is a page's search field as native apps have it. At rest it is
a plain fill that scrolls with the large title, lined up with it. It turns to
glass once the title is gone and content scrolls under it.

Tapping it starts a search. The field turns to glass and moves up into the bar's
place beside its cancel button, the page moves up with it, and the title and the
bar's buttons fade away. The search goes on after the keyboard is dismissed
while the field has text; cancelling clears it and puts everything back. Reduce
Motion switches without the travel.

- The large title shares the bar's row with its buttons, and the whole row
  scrolls off with the page, so that only the field is left at the top. The
  title and the buttons fade before they are over the status bar.
- With a leading control, such as a back button, or a sidebar, the row stays:
  the large title is under it, and the field sticks 10 points below the row.
  Choose that for any page with
  `PrismNavigationBarStyle(titleDisplayMode: PrismTitleDisplayMode.large)`.
- It is 44 points tall, or as tall as the field's `PrismSearchStyle.height`.
  Text grows inside that height. Scopes need more room, so put a field with
  `scopes` in the page instead.
- For a field in the bar itself, pass a plain `PrismSearchField` as the
  scaffold's `title`, with a height of 44. It is glass throughout, like the
  back button beside it. Name the page for the back menu with `historyTitle`.
- `PrismSearchStyle.restingColor` sets the plain fill, tertiary system fill by
  default.

### Search suggestions

```dart
PrismTabBarSearch(
  controller: query,
  onSubmitted: search,
  suggestions: PrismSearchSuggestions<City>.load(
    load: (request) async {
      final page = await api.cities(request.query, cursor: request.cursor);
      return PrismSearchSuggestionsPage(page.cities, next: page.cursor);
    },
    itemBuilder: (context, city) => PrismSearchSuggestion(
      title: city.name,
      subtitle: city.country,
      leading: const Icon(CupertinoIcons.location),
      trailing: const PrismSearchSuggestionAction.fill(),
    ),
  ),
)
```

`PrismSearchField` takes the same `suggestions`.

The list shows while the field is edited and has something to show, as wide as
the field and its close button, or as the field alone where the button is over a
side rail, clear of the keyboard and an active fold. In a
tab bar search it sits above the field or below it, wherever there is more
room. A `PrismSearchField` opens it below, in the page's overlay, or above when
little room is left there; tapping elsewhere ends editing unless you set
`onTapOutside`. The best match stays at the top either way. Scrolling the list
keeps the keyboard. It unrolls out of the field as the keyboard rises,
on the same spring, and folds back into it as the keyboard falls.

- `PrismSearchSuggestions(items: ...)` shows items you keep and filter
  yourself. Report your own progress with `isLoading`, `error` and `onRetry`,
  and add items when `onLoadMore` asks for them.
- `PrismSearchSuggestions.load` asks for items when the field is focused, with
  an empty query, and again after each pause in typing (`debounce`). Answers to
  a text that has changed since are dropped, and the rows on screen stay
  usable meanwhile. Return `next` while there are more; it comes back as
  `request.cursor` once the list nears its end. When something outside the
  field changes the answer, such as removing a recent search, notify `refresh`.
- `PrismSearchSuggestions.custom` puts any widget on the panel; return null to
  hide it, and pass `glass: false` to draw the surface yourself.

Strings and `PrismSearchSuggestion`s need no `itemBuilder`. Tapping a row puts
its `completion`, or its title, in the field, submits it and dismisses the
keyboard; `submits: false` only fills the field. A row with a `token` adds that
to a `PrismSearchController`, and one with `onPressed` does only that.
`onSelected` reports the item in every case. The `trailing` button acts on its
own: `PrismSearchSuggestionAction.fill` puts the text in the field to edit.

`rowBuilder` replaces what is inside a row, and `header`, `loadingBuilder`,
`emptyBuilder` and `errorBuilder` the rest. Without an `emptyBuilder` the list
hides when nothing matches. Arrow keys and return work from a hardware
keyboard. Style it with
[`PrismSearchSuggestionsStyle`](../style_reference.md#search-suggestions-prismsearchsuggestionsstyle).

### Hosting autocomplete

The field owns its glass housing, focus spring, clear and cancel actions. Host
your own dropdown around it with these hooks when
[`suggestions`](#search-suggestions) does not fit:

- `fieldBuilder` wraps the glass capsule, excluding the resting inset and the
  cancel action. Its rect is the anchor for a dropdown: wrap the capsule in a
  `CompositedTransformTarget`, `OverlayPortal`, `TapRegion` or `Focus`. It runs
  on rebuilds, not per animation frame. Keep its structure stable; replacing
  ancestors of the field remounts the editor.
- `groupId` is the editor's tap region group. Give the dropdown's `TapRegion` the
  same group so a tap on a suggestion is not outside the field. The cancel
  action always belongs to the group. `onTapOutside` replaces the platform
  default for every other tap.
- `onFocusChange` reports focus transitions, not rebuilds or node swaps.
- `suffixBuilder` receives the field's own clear action, or null while clearing
  is unavailable. Return it, replace it (for example with a progress indicator)
  or return null. A direct `suffix` wins.
- For keys, supply a `focusNode` and set its `onKeyEvent`, or wrap the capsule in
  `Focus(onKeyEvent: ...)` through `fieldBuilder`.

```dart
final link = LayerLink();
final portal = OverlayPortalController();
final group = Object();

PrismSearchField(
  controller: query,
  focusNode: focus,
  groupId: group,
  onTapOutside: (_) => focus.unfocus(),
  onFocusChange: (focused) => focused ? portal.show() : portal.hide(),
  suffixBuilder: (context, clear) =>
      loading ? const CupertinoActivityIndicator() : clear,
  fieldBuilder: (context, field) => OverlayPortal(
    controller: portal,
    overlayChildBuilder: (context) => CompositedTransformFollower(
      link: link,
      targetAnchor: Alignment.bottomLeft,
      showWhenUnlinked: false,
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: TapRegion(groupId: group, child: suggestions),
      ),
    ),
    child: CompositedTransformTarget(link: link, child: field),
  ),
)
```

This snippet omits app state: `query`, `focus`, `loading` and `suggestions`
belong to your widget. Read `link.leaderSize` for the anchor's size, or measure
the capsule with a key placed through `fieldBuilder`.

## Text fields

`PrismTextField` is a general editor on a glass capsule. It owns its controller
and focus node unless you pass your own.

```dart
PrismTextField(
  placeholder: 'Your name',
  textInputAction: TextInputAction.next,
  style: const PrismTextFieldStyle(showClearButton: true),
  onChanged: (value) => setState(() => name = value),
)
```

Use `obscureText` for secrets, `maxLines` and `minLines` for multiline input
(the capsule becomes a rounded rectangle), and `maxLength`, `keyboardType`,
`autofillHints`, `prefix` and `suffix` as on any editor.

## Forms

`PrismFormSection` is an inset grouped section with the native row height,
margins, corner radius and separators. A `PrismTextField` placed in a section
drops its glass surface and lays itself out as a row.

```dart
Form(
  key: formKey,
  child: PrismFormSection(
    header: const Text('Account'),
    footer: const Text('We only use this to say hello.'),
    children: [
      PrismTextFormField(
        placeholder: 'Name',
        validator: (value) =>
            value == null || value.isEmpty ? 'Add a name' : null,
        onSaved: (value) => name = value,
      ),
      PrismTextFormField(
        rowLabel: const Text('Email'),
        placeholder: 'you@example.com',
        keyboardType: TextInputType.emailAddress,
      ),
      PrismFormRow(
        label: const Text('Send updates'),
        trailing: PrismSwitch(value: updates, onChanged: setUpdates),
      ),
    ],
  ),
)
```

`PrismTextFormField` is a `FormField<String>`: it works with Flutter's `Form`,
`validator`, `onSaved`, `autovalidateMode` and `reset`, and shows its message
inside the row. Outside a section it is a glass field with the message below.
`PrismFormRow` takes a `leading` widget, a `label`, a `child`, a `trailing`
control and an `onTap`, and keeps 12 points between the parts it shows.

A labelled switch is a row with the switch trailing, as a native
`Toggle("Wi-Fi", isOn:)` in a list. A row without a `child` is one
accessibility element: VoiceOver reads its label with the trailing control's
state and activates that control, so the switch needs no `label` of its own.
Tapping the label does nothing, as in native lists. Put several independent
controls in `child`, where each keeps its own element. A `PrismFormRow` also
works outside a section when a labelled switch stands alone.

```dart
PrismFormRow(
  label: const Text('Wi-Fi'),
  trailing: PrismSwitch(value: wifi, onChanged: setWifi),
)
```

For a long list, put `PrismSliverFormSection` in a `CustomScrollView` or
`PrismScaffold.slivers`. It looks the same as `PrismFormSection` and takes the
same `header`, `footer` and `style`, but builds each row only as it nears the
screen.

```dart
PrismScaffold(
  title: const Text('Channels'),
  slivers: [
    PrismSliverFormSection(
      header: const Text('All channels'),
      itemCount: channels.length,
      itemBuilder: (context, index) => PrismFormRow(
        label: Text(channels[index].name),
        trailing: PrismSwitch(
          value: channels[index].notify,
          onChanged: (value) => setNotify(index, value),
        ),
      ),
    ),
  ],
)
```

Rows scrolled out of view are disposed, so a `Form` only validates the fields
on screen; keep long lists for settings and values, not for fields to check.
