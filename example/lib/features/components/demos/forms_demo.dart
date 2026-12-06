import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Forms: sections, rows and validated fields.
class FormsDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<FormsDemo> createState() => _FormsDemoState();
}

class _FormsDemoState extends State<FormsDemo> {
  final _form = GlobalKey<FormState>();
  var _updates = true;
  var _status = 'Fill it in, then save.';
  String? _name;

  void _save() {
    final form = _form.currentState!;
    if (!form.validate()) {
      setState(() => _status = 'Two things need a second look.');
      return;
    }
    form.save();
    setState(() => _status = 'Saved for $_name.');
  }

  void _reset() {
    _form.currentState!.reset();
    setState(() => _status = 'Fill it in, then save.');
  }

  @override
  Widget build(BuildContext context) => DemoPage(
    id: 'forms',
    wallpaper: 3,
    previewHeight: 220,
    preview: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          CupertinoIcons.person_crop_circle_fill,
          size: 52,
          color: onWallpaper,
        ),
        const SizedBox(height: Space.s),
        WallpaperCaption(_status),
      ],
    ),
    sections: [
      Form(
        key: _form,
        child: Column(
          children: [
            PrismFormSection(
              header: const Text('Account'),
              footer: const Text('We only use this to say hello.'),
              children: [
                PrismTextFormField(
                  key: const ValueKey('form-name'),
                  placeholder: 'Name',
                  textCapitalization: TextCapitalization.words,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Add a name'
                      : null,
                  onSaved: (value) => _name = value?.trim(),
                ),
                PrismTextFormField(
                  key: const ValueKey('form-email'),
                  rowLabel: const Text('Email'),
                  placeholder: 'you@example.com',
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  validator: (value) => value != null && value.contains('@')
                      ? null
                      : 'That doesn’t look like an email',
                ),
                PrismFormRow(
                  label: const Text('Send Updates'),
                  trailing: PrismSwitch(
                    label: 'Send updates',
                    value: _updates,
                    onChanged: (value) => setState(() => _updates = value),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.page,
                Space.xl,
                Space.page,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: PrismButton(
                      key: const ValueKey('form-reset'),
                      label: 'Reset',
                      style: const PrismButtonStyle(
                        sizing: PrismButtonSizing.fill,
                      ),
                      onPressed: _reset,
                    ),
                  ),
                  const SizedBox(width: Space.m),
                  Expanded(
                    child: PrismButton(
                      key: const ValueKey('form-save'),
                      label: 'Save',
                      variant: PrismButtonVariant.prominent,
                      style: const PrismButtonStyle(
                        sizing: PrismButtonSizing.fill,
                      ),
                      onPressed: _save,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      PrismFormSection(
        header: const Text('Rows'),
        children: [
          PrismFormRow(
            leading: const Icon(CupertinoIcons.airplane),
            label: const Text('Leading, label and value'),
            child: const Text('On'),
            onTap: () {},
          ),
          const PrismFormRow(
            label: Text('With an error'),
            error: 'Messages show under the content',
          ),
        ],
      ),
    ],
  );
}
