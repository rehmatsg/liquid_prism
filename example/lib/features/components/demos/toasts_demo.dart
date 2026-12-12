import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';

/// Glass messages with an inline action and an upload that updates in place.
class ToastsDemo extends StatefulWidget {
  /// Creates the toast playground.
  const new({super.key});

  @override
  State<ToastsDemo> createState() => _ToastsDemoState();
}

class _ToastsDemoState extends State<ToastsDemo> {
  bool _top = true;
  bool _tinted = false;

  Future<void> _upload(PrismToastController toasts) async {
    final upload = toasts.show(
      const PrismToast('Preparing photos', kind: PrismToastKind.loading),
    );
    for (var i = 1; i <= 5; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      upload.update(PrismToast('Uploading photo $i of 5', progress: i / 5));
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
    upload.update(
      const PrismToast('Photos uploaded', kind: PrismToastKind.success),
    );
  }

  @override
  Widget build(BuildContext context) => PrismTheme(
    data: PrismThemeData(
      toast: PrismToastStyle(
        alignment: _top ? Alignment.topCenter : Alignment.bottomCenter,
        glass: _tinted
            ? PrismGlass.regular.tint(
                PrismTheme.tintOf(context).withValues(alpha: .25),
              )
            : null,
      ),
    ),
    child: DemoPage(
      id: 'toasts',
      wallpaper: 2,
      preview: Builder(
        builder: (context) {
          final toasts = PrismToastController.of(context);
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrismButton(
                label: 'Save',
                icon: const Icon(CupertinoIcons.bookmark),
                onPressed: () => toasts.show(
                  const PrismToast(
                    'Saved to Library',
                    kind: PrismToastKind.success,
                  ),
                  id: 'save',
                ),
              ),
              const SizedBox(height: Space.m),
              PrismButton(
                label: 'Archive',
                icon: const Icon(CupertinoIcons.archivebox),
                onPressed: () => toasts.show(
                  PrismToast(
                    'Moved to Archive',
                    leading: const Icon(CupertinoIcons.archivebox_fill),
                    actionLabel: 'Undo',
                    onAction: () => toasts.show(
                      const PrismToast(
                        'Restored',
                        kind: PrismToastKind.success,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: Space.m),
              PrismButton(
                label: 'Upload photos',
                icon: const Icon(CupertinoIcons.cloud_upload),
                autoLoading: true,
                onPressed: () => _upload(toasts),
              ),
            ],
          );
        },
      ),
      sections: [
        PrismFormSection(
          header: const Text('Appearance'),
          footer: const Text(
            'Swipe a message toward its edge to dismiss it. '
            'Tap Save twice to refresh the same message.',
          ),
          children: [
            SwitchRow(
              label: 'Show at top',
              value: _top,
              onChanged: (value) => setState(() => _top = value),
            ),
            SwitchRow(
              label: 'Tint glass',
              value: _tinted,
              onChanged: (value) => setState(() => _tinted = value),
            ),
          ],
        ),
      ],
    ),
  );
}
