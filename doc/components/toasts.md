# Toasts

Use a context below `PrismScaffold` to show a glass message. The scaffold
places it above the keyboard, bottom bar, tabs and accessories. The message
stays within the content column beside a rail or sidebar. It leaves the
body and sliver insets unchanged.

![Glass toasts over a photo in light and dark appearances](../../assets/readme/toasts.jpg)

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
- `PrismToastLayout.stack` overlaps capsules. Tap the exposed edge of a
  card to expand the stack. Only the front action is active when collapsed.
- `PrismToastLayout.queue` shows one message at a time in arrival order.
  Timers start when a message becomes visible.

Lists and stacks show up to five messages per edge by default. At capacity
the oldest timed message yields its place and closes with `overflow`.
Messages that cannot fit above the keyboard or in a short window wait
with their timers paused. Persistent messages, including tasks, keep their
slots. If all slots are
persistent, further messages wait for space. Use `activeCount` and
`activeIds` to inspect open messages, including waiting ones.

## Actions and placement

```dart
final toasts = PrismToastController.of(context);
final notice = toasts.show(
  PrismToast(
    'Moved to Archive',
    leading: const Icon(CupertinoIcons.archivebox_fill),
    actionLabel: 'Undo',
    onAction: restoreMessage,
    style: const PrismToastStyle(alignment: Alignment.topCenter),
  ),
);
final reason = await notice.closed;
```

The action closes the message and runs once. It can return a future.
If the newest toast's action immediately shows another message with the
same placement, its capsule stays in place while the content changes.
The original handle closes with `PrismToastClosedReason.action` and
the new message gets its own handle. Pending messages keep their queue order.

Set `style.actionStyle` to a `PrismButtonStyle` to customize its tint,
typography and fill. Large text or narrow layouts move the action below
the message. Use `maxLines` to allow a longer message to wrap.

Drag toward the nearest vertical edge to dismiss. A short pull springs
back and restarts the timer. Set `tapToDismiss: true` to dismiss on tap or
`onTap` to handle the message separately from the button.
Set `dismissible: false` to prevent user dismissal. Loading and progress
messages default to this setting.

The default timeout is three seconds after entry. Timed durations are
limited to zero through ten seconds. The timer pauses during hover,
touch or action focus. With accessible navigation enabled, a toast with an
action stays available. Set `duration: null` for a persistent message.

Use `kind` for a plain message, success, info, warning, error or loading.
The status icons use the `cupertino_icons` font. Supply `leading` to use
your own glyph or thumbnail. For formatted content, set `richMessage` and
keep the plain message as its accessible description. Both slots are
display-only. Put interactive behavior in `onAction`.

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
and Retry. Tap the photo icon to try your settings over a full-screen
image. Swipe between photos while a message is visible to see the glass
adapt. The toolbar can show or clear messages while you scroll.
