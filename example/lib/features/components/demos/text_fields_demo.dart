import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Text fields: single line, secure, multiline, plain and disabled.
class TextFieldsDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<TextFieldsDemo> createState() => _TextFieldsDemoState();
}

class _TextFieldsDemoState extends State<TextFieldsDemo> {
  var _name = '';
  var _clear = true;
  var _enabled = true;

  @override
  Widget build(BuildContext context) => DemoPage(
    id: 'text-fields',
    wallpaper: 2,
    preview: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        WallpaperCaption(_name.isEmpty ? 'Who’s writing?' : 'Hello, $_name.'),
        const SizedBox(height: Space.m),
        PrismTextField(
          key: const ValueKey('text-fields-preview'),
          placeholder: 'Your name',
          enabled: _enabled,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          style: PrismTextFieldStyle(showClearButton: _clear),
          onChanged: (value) => setState(() => _name = value.trim()),
        ),
      ],
    ),
    sections: [
      const PrismFormSection(
        header: Text('Variants'),
        children: [
          VariantBlock(
            label: 'Secure',
            child: PrismTextField(
              placeholder: 'Passphrase',
              obscureText: true,
              prefix: Padding(
                padding: EdgeInsetsDirectional.only(start: Space.m + 2),
                child: Icon(CupertinoIcons.lock_fill, size: 17),
              ),
            ),
          ),
          VariantBlock(
            label: 'Multiline with a limit',
            child: PrismTextField(
              placeholder: 'A few lines, as many as you need',
              minLines: 3,
              maxLines: 6,
              maxLength: 280,
            ),
          ),
          VariantBlock(
            label: 'Disabled',
            child: PrismTextField(placeholder: 'Read only', enabled: false),
          ),
        ],
      ),
      const PrismFormSection(
        header: Text('In a form section'),
        footer: Text(
          'Inside a section the same field drops its glass and lays itself '
          'out as a row.',
        ),
        children: [
          PrismTextField(placeholder: 'Title'),
          PrismTextField(placeholder: 'Notes', maxLines: 3, minLines: 2),
        ],
      ),
      PrismFormSection(
        header: const Text('Options'),
        children: [
          SwitchRow(
            label: 'Clear Button',
            value: _clear,
            onChanged: (value) => setState(() => _clear = value),
          ),
          SwitchRow(
            label: 'Enabled',
            value: _enabled,
            onChanged: (value) => setState(() => _enabled = value),
          ),
        ],
      ),
    ],
  );
}
