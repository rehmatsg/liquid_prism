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

Each scaffold displays one message at a time in arrival order. Reusing a
non-null `id` replaces the matching visible or queued toast and returns the
same handle. A visible update restarts its timeout. For calls from above
the scaffold, keep a `PrismToastController()` in your state and pass it to
`PrismScaffold(toastController: controller)`. Attach each controller to one
host at a time and call `show` after it mounts. Check `isAttached` if a
request can outlive the page.

### Actions and placement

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

The action closes the message and runs once. A long message moves the
action to its own row. Swipe the message toward its edge to dismiss it.
Set `dismissible: false` to disable swipe and accessibility dismissal.
The default timeout is three seconds after entry. It pauses during hover,
touch or action focus. With accessible navigation enabled, a toast with an
action stays available. Set `duration: null` for a persistent message.

Use `kind` for a plain message, success, info, warning, error or loading.
The status icons use the `cupertino_icons` font. Supply `leading` to use
your own glyph or thumbnail. For formatted content, set `richMessage` and
keep the plain message as its accessible description. Both slots are
display-only. Put interactive behavior in `onAction`.

### Updating a task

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
remove one message or `controller.clear()` to empty the queue. The handle's
`closed` future completes with a `PrismToastClosedReason`, including
`detached` when the host goes away. Late updates safely do nothing.

Set defaults in `PrismThemeData.toast` above the host. A message's
`style` overrides individual [style fields](../style_reference.md#toasts).
For a Material page, wrap the body in
`Scaffold(body: PrismToastHost(child: MyPage()))`. The host uses the space
its parent supplies, safe-area padding and remaining keyboard insets. Use
`margin` to leave space for any controls floating over that body.
