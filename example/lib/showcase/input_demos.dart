import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

/// Glass text fields: single line, secure and multiline.
class TextFieldsDemo extends StatefulWidget {
  /// Creates a [TextFieldsDemo].
  const new({super.key});

  @override
  State<TextFieldsDemo> createState() => _TextFieldsDemoState();
}

class _TextFieldsDemoState extends State<TextFieldsDemo> {
  var _name = '';

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        _name.isEmpty ? 'Who’s writing?' : 'Hello, $_name.',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 22),
      PrismTextField(
        key: const ValueKey('demo-text-name'),
        placeholder: 'Your name',
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        style: const PrismTextFieldStyle(showClearButton: true),
        onChanged: (value) => setState(() => _name = value.trim()),
      ),
      const SizedBox(height: 12),
      const PrismTextField(
        key: ValueKey('demo-text-secret'),
        placeholder: 'Passphrase',
        obscureText: true,
        prefix: Padding(
          padding: EdgeInsetsDirectional.only(start: 14),
          child: Icon(CupertinoIcons.lock_fill, size: 18),
        ),
      ),
      const SizedBox(height: 12),
      const PrismTextField(
        key: ValueKey('demo-text-notes'),
        placeholder: 'A few lines, as many as you need',
        maxLines: 5,
        minLines: 3,
        maxLength: 280,
      ),
    ],
  );
}

/// A grouped form with validation and a save action.
class FormsDemo extends StatefulWidget {
  /// Creates a [FormsDemo].
  const new({super.key});

  @override
  State<FormsDemo> createState() => _FormsDemoState();
}

class _FormsDemoState extends State<FormsDemo> {
  final _form = GlobalKey<FormState>();
  var _updates = true;
  var _status = 'Fill it in, then save.';
  String? _savedName;

  void _save() {
    final form = _form.currentState!;
    if (!form.validate()) {
      setState(() => _status = 'Two things need a second look.');
      return;
    }
    form.save();
    setState(() => _status = 'Saved for $_savedName.');
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PrismFormSection(
          style: const PrismFormStyle(margin: EdgeInsets.zero),
          header: const Text('Account'),
          footer: const Text('We only use this to say hello.'),
          children: [
            PrismTextFormField(
              key: const ValueKey('demo-form-name'),
              placeholder: 'Name',
              textCapitalization: TextCapitalization.words,
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Add a name' : null,
              onSaved: (value) => _savedName = value?.trim(),
            ),
            PrismTextFormField(
              key: const ValueKey('demo-form-email'),
              rowLabel: const Text('Email'),
              placeholder: 'you@example.com',
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              validator: (value) => value != null && value.contains('@')
                  ? null
                  : 'That doesn’t look like an email',
            ),
            PrismFormRow(
              label: const Text('Send updates'),
              trailing: PrismSwitch(
                label: 'Send updates',
                value: _updates,
                onChanged: (value) => setState(() => _updates = value),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        PrismButton(
          key: const ValueKey('demo-form-save'),
          label: 'Save the form',
          variant: PrismButtonVariant.prominent,
          onPressed: _save,
          child: const Text('Save'),
        ),
        const SizedBox(height: 12),
        Text(
          _status,
          key: const ValueKey('demo-form-status'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13),
        ),
      ],
    ),
  );
}

/// Icon buttons that explain themselves on a hold.
class TooltipsDemo extends StatelessWidget {
  /// Creates a [TooltipsDemo].
  const new({super.key});

  static const List<(IconData, String, String)> _actions = [
    (CupertinoIcons.arrow_clockwise, 'Refresh', 'Check for anything new'),
    (CupertinoIcons.bookmark, 'Save', 'Keep this for later'),
    (CupertinoIcons.share, 'Share', 'Send it to someone'),
  ];

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Text(
        'Hold a button to see what it does.',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 72),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 18,
        children: [
          for (final (icon, label, message) in _actions)
            PrismTooltip(
              key: ValueKey('demo-tooltip-$label'),
              message: message,
              child: PrismButton.icon(
                label: label,
                icon: Icon(icon),
                onPressed: () {},
              ),
            ),
        ],
      ),
      const SizedBox(height: 28),
      const PrismTooltip.rich(
        message: 'Below, with two lines',
        style: PrismTooltipStyle(preferBelow: true),
        richMessage: Text('Tooltips can sit below\nand hold richer content.'),
        child: Text('Or hold this sentence.', style: TextStyle(fontSize: 15)),
      ),
    ],
  );
}
