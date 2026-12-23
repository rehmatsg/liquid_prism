import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/data/wallpapers.dart';
import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/format.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Interactive messages, actions, progress and async results.
class ToastsDemo extends StatefulWidget {
  /// Creates the toast playground.
  const new({super.key});

  @override
  State<ToastsDemo> createState() => _ToastsDemoState();
}

enum _Surface { glass, solid, tinted }

enum _Accent { auto, blue, mint }

enum _Motion { standard, quick, bouncy }

class _ToastsDemoState extends State<ToastsDemo> {
  final _toasts = PrismToastController();
  final _message = TextEditingController();
  PrismToastLayout _layout = PrismToastLayout.list;
  _Surface _surface = _Surface.glass;
  PrismToastKind _kind = PrismToastKind.success;
  _Accent _accent = _Accent.auto;
  _Motion _motion = _Motion.standard;
  var _iconSize = 24.0;
  final _photos = PageController(initialPage: 2);
  var _previewing = false;
  var _tab = 0;
  var _tabs = true;
  var _top = false;
  var _action = true;
  var _haptics = false;
  var _tap = false;
  var _wrap = false;
  var _anchor = 0;
  var _seconds = 3;
  var _limit = 5;
  var _gap = 8.0;
  var _generation = 0;

  Duration? get _duration => _seconds == 0 ? null : Duration(seconds: _seconds);

  @override
  void dispose() {
    _message.dispose();
    _photos.dispose();
    super.dispose();
  }

  void _clear() {
    _generation++;
    _toasts.clear();
  }

  void _undo() {
    _toasts.show(
      PrismToast(
        'Restored to Library',
        kind: PrismToastKind.success,
        duration: _duration == null ? null : const Duration(milliseconds: 1500),
      ),
    );
  }

  void _show() {
    final message = _message.text.trim();
    _toasts.show(
      PrismToast(
        message.isEmpty ? 'Moved to Archive' : message,
        kind: _kind,
        duration: _duration,
        tapToDismiss: _tap,
        actionLabel: _action ? 'Undo' : null,
        onAction: _action ? _undo : null,
      ),
    );
  }

  Future<void> _burst() async {
    final generation = _generation;
    for (final toast in [
      PrismToastPreset.copied(
        'Link copied',
        duration: _duration,
        tapToDismiss: _tap,
      ),
      PrismToastPreset.favorited(
        'Saved to Favorites',
        duration: _duration,
        tapToDismiss: _tap,
      ),
      PrismToastPreset.archived(
        'Photo archived',
        actionLabel: 'Undo',
        onAction: _undo,
        duration: _duration,
        tapToDismiss: _tap,
      ),
    ]) {
      if (!mounted || generation != _generation) return;
      _toasts.show(toast);
      await Future<void>.delayed(const Duration(milliseconds: 350));
    }
  }

  void _connection() {
    _toasts.show(
      PrismToast(
        'You’re offline',
        kind: PrismToastKind.offline,
        duration: null,
        actionLabel: 'Reconnect',
        onAction: () => _toasts.show(
          PrismToastPreset.reconnected('Back online', duration: _duration),
          id: 'connection',
        ),
      ),
      id: 'connection',
    );
  }

  void _download() {
    _toasts.show(
      PrismToast(
        'Download paused',
        kind: PrismToastKind.pending,
        duration: _duration,
        actionLabel: 'Resume',
        onAction: () => _toasts.show(
          PrismToastPreset.downloaded('Photo downloaded', duration: _duration),
        ),
      ),
    );
  }

  void _invite() {
    _toasts.show(
      PrismToast.custom(
        'Join the Lake Trip album?',
        style: const PrismToastStyle(
          shape: PrismShape.rect(cornerRadius: 24),
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        ),
        builder: (context, handle) => Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          children: [
            const ExcludeSemantics(
              child: IgnorePointer(child: Text('Join Lake Trip?')),
            ),
            PrismButton(
              label: 'Later',
              variant: PrismButtonVariant.plain,
              onPressed: handle.dismiss,
            ),
            PrismButton(
              label: 'Join',
              variant: PrismButtonVariant.prominent,
              onPressed: () => handle.update(
                PrismToast(
                  'Joined Lake Trip',
                  kind: PrismToastKind.success,
                  duration: _duration,
                ),
              ),
            ),
          ],
        ),
      ),
      id: 'invitation',
    );
  }

  Future<void> _sync({bool fail = false}) async {
    final offline = Exception('Offline');
    try {
      await _toasts.showTask<int>(
        message: 'Syncing photos',
        task: () async {
          await Future<void>.delayed(const Duration(milliseconds: 1600));
          if (fail) throw offline;
          return 24;
        },
        onSuccess: (count) => PrismToast(
          '$count photos synced',
          kind: PrismToastKind.success,
          duration: _duration,
        ),
        onFailure: (_) => PrismToast(
          'Sync failed',
          kind: PrismToastKind.error,
          actionLabel: 'Retry',
          onAction: _sync,
          duration: _duration,
          style: PrismToastStyle(
            actionStyle: PrismButtonStyle(
              tintColor: PrismTheme.brightnessOf(context) == Brightness.dark
                  ? const Color(0xffffc6cb)
                  : const Color(0xffae1933),
            ),
          ),
        ),
      );
    } on Exception catch (error) {
      if (error != offline) rethrow;
    }
  }

  Future<void> _upload() async {
    final handle = _toasts.show(
      const PrismToast('Preparing photos', kind: PrismToastKind.loading),
    );
    for (var i = 1; i <= 5; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!handle.isActive) return;
      handle.update(PrismToast('Uploading photo $i of 5', progress: i / 5));
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
    handle.update(
      PrismToast(
        'Photos uploaded',
        kind: PrismToastKind.success,
        duration: _duration,
      ),
    );
  }

  Widget _preview() => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 380),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_tab == 0) ...[
          PrismTextField(
            controller: _message,
            placeholder: 'Moved to Archive',
            label: 'Toast message',
            style: PrismTextFieldStyle(
              showClearButton: true,
              placeholderStyle: TextStyle(
                color: PrismColors.of(context).label.withValues(alpha: .7),
              ),
            ),
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _show(),
          ),
          const SizedBox(height: Space.l),
          PrismButton(
            label: 'Show toast',
            icon: const Icon(CupertinoIcons.bell_fill),
            style: const PrismButtonStyle(
              variant: PrismButtonVariant.prominent,
            ),
            onPressed: _show,
          ),
          const SizedBox(height: Space.s),
          PrismButton(
            label: 'Show three',
            icon: const Icon(CupertinoIcons.square_stack_3d_up),
            onPressed: _burst,
          ),
        ] else ...[
          PrismButton(
            label: 'Sync photos',
            icon: const Icon(CupertinoIcons.arrow_2_circlepath),
            onPressed: _sync,
          ),
          const SizedBox(height: Space.s),
          PrismButton(
            label: 'Fail sync',
            icon: const Icon(CupertinoIcons.wifi_slash),
            onPressed: () => _sync(fail: true),
          ),
          const SizedBox(height: Space.s),
          PrismButton(
            label: 'Upload photos',
            icon: const Icon(CupertinoIcons.cloud_upload),
            onPressed: _upload,
          ),
        ],
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final dark = PrismTheme.brightnessOf(context) == Brightness.dark;
    final accent = switch (_accent) {
      _Accent.auto => null,
      _Accent.blue => dark ? const Color(0xff99ceff) : const Color(0xff004baf),
      _Accent.mint => dark ? colors.mint : const Color(0xff006454),
    };
    return PrismTheme(
      data: PrismThemeData(
        toast: PrismToastStyle(
          alignment: AlignmentDirectional(_anchor.toDouble(), _top ? -1 : 1),
          layout: _layout,
          accentColor: accent,
          iconSize: _iconSize,
          actionStyle: accent == null
              ? null
              : PrismButtonStyle(tintColor: accent),
          enterSpring: switch (_motion) {
            _Motion.standard => null,
            _Motion.quick => const PrismSpring(
              response: Duration(milliseconds: 200),
              bounce: 0,
            ),
            _Motion.bouncy => const PrismSpring(
              response: Duration(milliseconds: 410),
              bounce: .32,
            ),
          },
          spacing: _gap,
          maxVisible: _limit,
          maxLines: _wrap ? 3 : 1,
          glass: _surface == _Surface.tinted
              ? PrismGlass.regular.tint(colors.indigo.withValues(alpha: .28))
              : null,
          backgroundColor: _surface == _Surface.solid
              ? dark
                    ? const Color(0xff1f1f1f)
                    : const Color(0xffffffff)
              : null,
          haptic: _haptics ? HapticFeedback.lightImpact : null,
        ),
      ),
      child: _previewing ? _photoPreview() : _controls(),
    );
  }

  void _showControls() => setState(() => _previewing = false);

  Future<void> _nextPhoto() async {
    final next = ((_photos.page ?? 2).round() + 1) % wallpapers.length;
    if (next == 0 ||
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.reduceMotionOf(context)) {
      _photos.jumpToPage(next);
      return;
    }
    await _photos.animateToPage(
      next,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  Widget _photoPreview() => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _showControls();
    },
    child: PrismScaffold(
      toastController: _toasts,
      automaticallyImplyLeading: false,
      toolbar: [
        PrismToolbarItem(
          label: 'Close photo preview',
          role: PrismButtonRole.close,
          placement: PrismToolbarPlacement.topLeading,
          onPressed: _showControls,
        ),
        PrismToolbarItem(
          label: 'Next photo',
          icon: const Icon(CupertinoIcons.photo_on_rectangle),
          onPressed: _nextPhoto,
        ),
        PrismToolbarItem(
          label: 'Clear toasts',
          icon: const Icon(CupertinoIcons.clear_circled),
          onPressed: _clear,
        ),
        PrismToolbarItem(
          label: 'Show toast',
          icon: const Icon(CupertinoIcons.bell_fill),
          placement: PrismToolbarPlacement.bottom,
          onPressed: _show,
        ),
        PrismToolbarItem(
          label: 'Show three',
          icon: const Icon(CupertinoIcons.square_stack_3d_up),
          placement: PrismToolbarPlacement.bottom,
          onPressed: _burst,
        ),
        PrismToolbarItem(
          label: 'Upload photos',
          icon: const Icon(CupertinoIcons.cloud_upload),
          placement: PrismToolbarPlacement.bottom,
          onPressed: _upload,
        ),
        PrismToolbarItem(
          label: 'Fail sync',
          icon: const Icon(CupertinoIcons.wifi_slash),
          placement: PrismToolbarPlacement.bottom,
          onPressed: () => _sync(fail: true),
        ),
      ],
      body: PageView.builder(
        controller: _photos,
        itemCount: wallpapers.length,
        itemBuilder: (_, index) => WallpaperView(wallpaper: wallpapers[index]),
      ),
    ),
  );

  Widget _controls() => DemoPage(
    id: 'toasts',
    toastController: _toasts,
    wallpaper: 2,
    previewHeight: 260,
    toolbar: [
      PrismToolbarItem(
        label: 'Photo preview',
        icon: const Icon(CupertinoIcons.photo),
        onPressed: () {
          FocusManager.instance.primaryFocus?.unfocus();
          setState(() => _previewing = true);
        },
      ),
      PrismToolbarItem(
        label: 'Clear toasts',
        icon: const Icon(CupertinoIcons.clear_circled),
        onPressed: _clear,
      ),
      PrismToolbarItem(
        label: 'Show toast',
        icon: const Icon(CupertinoIcons.plus),
        onPressed: _show,
      ),
    ],
    tabBar: _tabs
        ? PrismTabBar(
            selectedIndex: _tab,
            onSelected: (tab) => setState(() => _tab = tab),
            tabs: const [
              PrismTab(
                label: 'Compose',
                icon: Icon(CupertinoIcons.bell),
                selectedIcon: Icon(CupertinoIcons.bell_fill),
              ),
              PrismTab(
                label: 'Tasks',
                icon: Icon(CupertinoIcons.cloud),
                selectedIcon: Icon(CupertinoIcons.cloud_fill),
              ),
            ],
          )
        : null,
    preview: _preview(),
    sections: [
      PrismFormSection(
        header: const Text('Presentation'),
        children: [
          ChoiceRow(
            label: 'Layout',
            value: _layout,
            options: const {
              PrismToastLayout.list: 'List',
              PrismToastLayout.stack: 'Stack',
              PrismToastLayout.queue: 'Queue',
            },
            onChanged: (value) => setState(() => _layout = value),
          ),
          ChoiceRow(
            label: 'Surface',
            value: _surface,
            options: const {
              _Surface.glass: 'Glass',
              _Surface.solid: 'Solid',
              _Surface.tinted: 'Tinted',
            },
            onChanged: (value) => setState(() => _surface = value),
          ),
          SwitchRow(
            label: 'Show at top',
            value: _top,
            onChanged: (value) => setState(() => _top = value),
          ),
          SwitchRow(
            label: 'Show tab bar',
            value: _tabs,
            onChanged: (value) => setState(() {
              _tabs = value;
              if (!value) _tab = 0;
            }),
          ),
        ],
      ),
      PrismFormSection(
        header: const Text('Message'),
        footer: const Text(
          'Use + in the toolbar to try your settings. '
          'Set the duration to zero to keep a message until dismissed.',
        ),
        children: [
          ChoiceRow(
            label: 'Icon',
            value: _kind,
            options: const {
              PrismToastKind.plain: 'None',
              PrismToastKind.success: 'Done',
              PrismToastKind.info: 'Info',
              PrismToastKind.error: 'Error',
            },
            onChanged: (value) => setState(() => _kind = value),
          ),
          ChoiceRow(
            label: 'Icon and action color',
            value: _accent,
            options: const {
              _Accent.auto: 'Auto',
              _Accent.blue: 'Blue',
              _Accent.mint: 'Mint',
            },
            onChanged: (value) => setState(() => _accent = value),
          ),
          SliderRow(
            label: 'Icon size',
            value: _iconSize,
            min: 16,
            max: 30,
            divisions: 14,
            format: asPoints,
            onChanged: (value) => setState(() => _iconSize = value),
          ),
          ChoiceRow(
            label: 'Entrance and return',
            value: _motion,
            options: const {
              _Motion.standard: 'Default',
              _Motion.quick: 'Quick',
              _Motion.bouncy: 'Bouncy',
            },
            onChanged: (value) => setState(() => _motion = value),
          ),
          SwitchRow(
            label: 'Undo button',
            value: _action,
            onChanged: (value) => setState(() => _action = value),
          ),
          SwitchRow(
            label: 'Allow three lines',
            value: _wrap,
            onChanged: (value) => setState(() => _wrap = value),
          ),
          SwitchRow(
            label: 'Tap to dismiss',
            value: _tap,
            onChanged: (value) => setState(() => _tap = value),
          ),
          SwitchRow(
            label: 'Haptic feedback',
            value: _haptics,
            onChanged: (value) => setState(() => _haptics = value),
          ),
          SliderRow(
            label: 'Duration',
            value: _seconds.toDouble(),
            max: 10,
            divisions: 10,
            format: (v) => v == 0 ? 'Stay' : '${v.round()} s',
            onChanged: (v) => setState(() => _seconds = v.round()),
          ),
        ],
      ),
      PrismFormSection(
        header: const Text('Position and spacing'),
        children: [
          ChoiceRow(
            label: 'Alignment',
            value: _anchor,
            options: const {-1: 'Start', 0: 'Center', 1: 'End'},
            onChanged: (value) => setState(() => _anchor = value),
          ),
          SliderRow(
            label: 'Visible limit',
            value: _limit.toDouble(),
            min: 1,
            max: 8,
            divisions: 7,
            format: asWhole,
            onChanged: (v) => setState(() => _limit = v.round()),
          ),
          SliderRow(
            label: 'Gap',
            value: _gap,
            min: 4,
            max: 24,
            divisions: 10,
            format: asPoints,
            onChanged: (v) => setState(() => _gap = v),
          ),
        ],
      ),
      PrismFormSection(
        header: const Text('Examples'),
        children: [
          PrismFormRow(
            leading: const Icon(CupertinoIcons.photo_on_rectangle),
            label: const Text('Album invitation with two actions'),
            onTap: _invite,
          ),
          PrismFormRow(
            leading: const Icon(CupertinoIcons.wifi),
            label: const Text('Offline and reconnect'),
            onTap: _connection,
          ),
          PrismFormRow(
            leading: const Icon(CupertinoIcons.arrow_down_circle),
            label: const Text('Resume a download'),
            onTap: _download,
          ),
          PrismFormRow(
            leading: const Icon(CupertinoIcons.lock_shield),
            label: const Text('Security confirmation'),
            onTap: () => _toasts.show(
              PrismToast(
                'End-to-end encrypted',
                kind: PrismToastKind.secure,
                duration: _duration,
                tapToDismiss: _tap,
              ),
            ),
          ),
          PrismFormRow(
            leading: const Icon(CupertinoIcons.trash),
            label: const Text('Delete with Undo'),
            onTap: () => _toasts.show(
              PrismToastPreset.deleted(
                'Photo deleted',
                actionLabel: 'Undo',
                onAction: _undo,
                duration: _duration,
                tapToDismiss: _tap,
              ),
            ),
          ),
          PrismFormRow(
            leading: const Icon(CupertinoIcons.cloud_upload),
            label: const Text('Upload with progress'),
            onTap: _upload,
          ),
          PrismFormRow(
            leading: const Icon(CupertinoIcons.arrow_2_circlepath),
            label: const Text('Sync successfully'),
            onTap: _sync,
          ),
          PrismFormRow(
            leading: const Icon(CupertinoIcons.wifi_slash),
            label: const Text('Fail and retry'),
            onTap: () => unawaited(_sync(fail: true)),
          ),
          PrismFormRow(
            leading: const Icon(CupertinoIcons.exclamationmark_triangle),
            label: const Text('Warning with title'),
            onTap: () => _toasts.show(
              PrismToast(
                'Remove files to continue.',
                title: 'Storage almost full',
                kind: PrismToastKind.warning,
                duration: _duration,
                tapToDismiss: _tap,
              ),
              id: 'storage',
            ),
          ),
        ],
      ),
    ],
  );
}
