# Toasts

Use a context below `PrismScaffold` to show a glass message. The scaffold
places it above the keyboard, bottom bar, tabs and accessories. The message
stays within the content column beside a rail or sidebar. It leaves the
body and sliver insets unchanged.

```dart
PrismScaffold(
  body: Builder(
    builder: (context) => Center(
      child: PrismButton(
        label: 'Copy',
        onPressed: () async {
          await copyLink();
          if (!context.mounted) return;
          PrismToastController.of(context).show(
            const PrismToast('Link copied', kind: PrismToastKind.success),
            id: 'copy',
          );
        },
      ),
    ),
  ),
)
```

Each scaffold owns a list. The newest toast sits closest to its edge. Older
toasts move aside as a new one arrives. Top and bottom have independent
lists and every visible message has its own timer.

A non-null `id` replaces the matching visible or queued toast and returns the
same handle. A visible update restarts its timeout. For calls from above
the scaffold, keep a `PrismToastController()` in your state and pass it to
`PrismScaffold(toastController: controller)`. Attach each controller to one
host at a time and call `show` after it mounts. Check `isAttached` if a
request can outlive the page.

## List, stack or queue

Set `layout` and `maxVisible` in the theme above the host. The other style
fields also accept per-message overrides.

```dart
PrismTheme(
  data: const PrismThemeData(
    toast: PrismToastStyle(
      layout: PrismToastLayout.stack,
      maxVisible: 4,
      spacing: 10,
      alignment: AlignmentDirectional.bottomStart,
    ),
  ),
  child: PrismScaffold(body: inbox),
)
```

- `PrismToastLayout.list` shows separate capsules with an 8-point gap.
- `PrismToastLayout.stack` shows the newest toast with up to two tapered
  edges behind it. The edges follow the front toast’s size, shape and
  position. Tap an edge to expand the list. You can also tap the front
  message unless it handles taps or dismisses on tap. Each toast returns
  to its own size and alignment. Only the front controls are active while
  collapsed.
- `PrismToastLayout.queue` shows one message at a time in arrival order.
  Timers start when a message becomes visible.

Lists and stacks show up to five messages per edge by default. At capacity
the oldest timed message yields its place and closes with `overflow`.
Messages that cannot fit above the keyboard or in a short window wait
with their timers paused. Persistent messages, including tasks, keep their
slots. If all slots are persistent, further messages wait for space. Use `activeCount` and
`activeIds` to inspect open messages, including waiting ones.

## Actions and placement

```dart
final toasts = PrismToastController.of(context);
final notice = toasts.show(
  PrismToast(
    'Moved to Archive',
    leading: const Icon(CupertinoIcons.archivebox_fill),
    actionLabel: 'Undo',
    onAction: () {
      restoreMessage();
      toasts.show(
        const PrismToast(
          'Restored to Library',
          kind: PrismToastKind.success,
          duration: Duration(milliseconds: 1500),
          style: PrismToastStyle(alignment: Alignment.topCenter),
        ),
      );
    },
    style: const PrismToastStyle(alignment: Alignment.topCenter),
  ),
);
final reason = await notice.closed;
```

The action runs once. Its first synchronous `show` can reuse the tapped
capsule anywhere in a list or expanded stack. The alignment and margin
must match after applying the theme. The original handle closes with
`PrismToastClosedReason.action` and the follow-up gets its own handle.
An existing ID still updates its own message. In a queue, waiting
messages keep their turn.

For a slow operation, start `showTask` directly in the callback so the
spinner appears in place. A `show` after an `await` is a new arrival.
Set `style.updateDuration` on the incoming message to change the transition,
or use `Duration.zero` for an instant replacement.

Set `style.actionStyle` to a `PrismButtonStyle` to customize its tint,
typography and fill. Large text or narrow layouts move the action below
the message. Use `maxLines` to allow a longer message to wrap.

Drag toward the nearest vertical edge to dismiss. A short pull springs
back and restarts the timer. Set `tapToDismiss: true` to dismiss on tap or
`onTap` to handle the message separately from the button.
Set `dismissible: false` to prevent user dismissal. Loading and progress
messages default to this setting.

Standard toasts default to three seconds after entry. An explicit
`duration` sets the full timeout. Hover, touch and keyboard focus suspend
the timer. It restarts when interaction ends. With accessible navigation
enabled, standard actions and custom controls stay available.
Set `duration: null` for a persistent message.

The status icons use the `cupertino_icons` font. Supply `leading` to use
your own glyph or thumbnail. For formatted content, set `richMessage` and
keep the plain message as its accessible description. Both slots are
display-only. Put interactive behavior in `onAction`.

## Status kinds and presets

Choose a `PrismToastKind` for the state you want to communicate.

| Kind | Default symbol | Example |
| --- | --- | --- |
| `plain` | None | Draft saved |
| `success` | Checkmark | Upload complete |
| `info` | Information | Update available |
| `warning` | Warning triangle | Storage almost full |
| `error` | Exclamation mark | Upload failed |
| `loading` | Spinner | Syncing photos |
| `offline` | Wi-Fi with a slash | No internet connection |
| `pending` | Clock | Waiting to upload |
| `secure` | Lock and shield | End-to-end encrypted |

Waiting, offline and security messages follow the normal timeout. Use
`duration: null` when the message should remain until a state change.
Your app supplies the actual state. For example, update one connection
message from your network listener.

```dart
void connectionChanged(PrismToastController toasts, {required bool online}) {
  toasts.show(
    online
        ? PrismToastPreset.reconnected('Back online')
        : const PrismToast(
            'No internet connection',
            kind: PrismToastKind.offline,
            duration: null,
          ),
    id: 'connection',
  );
}
```

Use `PrismToastPreset` for repeated messages. The built-in presets are
`copied`, `favorited`, `archived`, `deleted`, `downloaded` and `reconnected`.
Calling a preset creates a standard toast. Supply localized labels and
the action for the specific item each time.

```dart
toasts.show(
  PrismToastPreset.archived(
    'Photo archived',
    actionLabel: 'Undo',
    onAction: restorePhoto,
  ),
);

const scheduled = PrismToastPreset(
  kind: PrismToastKind.pending,
  style: PrismToastStyle(alignment: Alignment.topCenter, maxLines: 2),
);
toasts.show(scheduled('Your post is scheduled for Friday'));
```

Pass `leading` for a custom symbol. A message's style overrides individual
preset fields, and the host theme fills the remaining fields. Use
`PrismToastPreset.downloaded` after the transfer finishes. Its arrow
changes to a checkmark, which appears immediately with Reduce Motion.

## Custom controls

Use `PrismToast.custom` when a standard message and one action are too
limiting. Its builder gets the handle for that specific toast. The host
still supplies the surface, placement, animation, safe area and lifetime.
For example, a shared album invitation can offer two independent choices.

```dart
toasts.show(
  PrismToast.custom(
    'Join the Lake Trip album?',
    style: const PrismToastStyle(
      shape: PrismShape.rect(cornerRadius: 24),
      padding: EdgeInsets.all(12),
    ),
    builder: (context, handle) => Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        const ExcludeSemantics(
          child: IgnorePointer(child: Text('Join Lake Trip?')),
        ),
        PrismButton(label: 'Later', onPressed: handle.dismiss),
        PrismButton(
          label: 'Join',
          onPressed: () => handle.update(
            const PrismToast('Joined Lake Trip', kind: PrismToastKind.success),
          ),
        ),
      ],
    ),
  ),
  id: 'lake-trip',
);
```

The message is a live announcement. Exclude duplicate decorative text from
semantics and keep each control's own label. A button owns its touches.
`IgnorePointer` lets a drag on the decorative label reach the toast.
The builder inherits text and icon styles. Use `Wrap` or a constrained
layout so long translations and large text fit.

Custom toasts persist by default. Pass a `duration` to time them. For a
transfer with a cancel button, call `handle.update` on each progress event
and `handle.dismiss()` on cancellation. Check `handle.isActive` before
doing more work after a delay. Dismissing the toast does not cancel the
underlying operation.

## Async work

Use `showTask` for work that reports a final result. The same capsule changes
from a protected spinner to the message you return. The future returns the
task value or rethrows the original error after displaying the failure.
Dismissal, host disposal or a newer update with the same ID prevents a
late result from overwriting the new content.

```dart
final count = await toasts.showTask<int>(
  id: 'sync',
  message: 'Syncing photos',
  task: syncPhotos,
  onSuccess: (count) => PrismToast(
    '$count photos synced',
    kind: PrismToastKind.success,
  ),
  onFailure: (error) => PrismToast(
    'Sync failed',
    kind: PrismToastKind.error,
    actionLabel: 'Retry',
    onAction: retry,
  ),
);
```

For incremental progress, update a handle directly.

```dart
final upload = PrismToastController.of(context).show(
  const PrismToast('Preparing photos', kind: PrismToastKind.loading),
);
try {
  await sendPhotos(
    onProgress: (fraction) =>
        upload.update(PrismToast('Uploading photos', progress: fraction)),
  );
  upload.update(const PrismToast('Photos sent', kind: PrismToastKind.success));
} catch (_) {
  upload.update(const PrismToast('Upload failed', kind: PrismToastKind.error));
  rethrow;
}
```

Loading and progress messages persist until dismissed or replaced.
Pass a fraction from 0 to 1 for `progress`. Call `handle.dismiss()` to
remove one message, `controller.dismiss(id)` to remove it by ID, or
`controller.clear()` to dismiss everything. The handle's
`closed` future completes with a `PrismToastClosedReason`, including
`detached` when the host goes away. Late updates safely do nothing.

## Hosting outside a scaffold

Set defaults in `PrismThemeData.toast` above the host. A message's
`style` overrides individual [style fields](../style_reference.md#toasts).
For a Material page, wrap the body in
`Scaffold(body: PrismToastHost(child: MyPage()))`. The host uses the space
its parent supplies, safe-area padding and remaining keyboard insets.

If nested navigation adds its own media padding, wrap its content in
`PrismToastSafeArea(child: page)`. You can also pass explicit `insets` for
floating controls. The host animates to the largest active clearance on
each edge, including its own chrome and keyboard. Removing an observer
releases its clearance.

Try **Components → Toasts** in the showcase. Compose a message, show
three at once, change the layout or switch to Tasks to test a failed sync
and Retry. Under Examples, try the two-action album invitation.
Tap the photo icon to try your settings over a full-screen
image. Swipe between photos while a message is visible to see the glass
adapt. The toolbar can show or clear messages while you scroll.
