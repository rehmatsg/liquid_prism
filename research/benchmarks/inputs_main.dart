import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prism.initialize();
  runApp(
    const CupertinoApp(debugShowCheckedModeBanner: false, home: _InputsPage()),
  );
}

class _InputsPage extends StatefulWidget {
  const new();

  @override
  State<_InputsPage> createState() => _InputsPageState();
}

class _InputsPageState extends State<_InputsPage> {
  final _tooltip = GlobalKey<PrismTooltipState>();
  final _filled = TextEditingController(text: 'Maya Chen');
  final _secret = TextEditingController(text: 'secret');
  final _notes = TextEditingController(text: 'First line\nSecond line');

  @override
  void initState() {
    super.initState();
    Timer(
      const Duration(seconds: 1),
      () => _tooltip.currentState?.show(temporary: false),
    );
  }

  @override
  void dispose() {
    _filled.dispose();
    _secret.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PrismScaffold(
    backgroundColor: const Color(0xFFF2F2F7),
    title: const Text('Form'),
    slivers: [
      SliverList.list(
        children: [
          PrismFormSection(
            header: const Text('Account'),
            footer: const Text('Footer text explains the section.'),
            children: [
              const PrismTextField(placeholder: 'Name'),
              PrismTextField(controller: _filled, placeholder: 'Filled'),
              PrismTextField(
                controller: _secret,
                placeholder: 'Password',
                obscureText: true,
              ),
              const PrismFormRow(
                label: Text('Email'),
                child: PrismTextField(
                  placeholder: 'you@example.com',
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
          PrismFormSection(
            header: const Text('Notes'),
            children: [
              PrismTextField(
                controller: _notes,
                placeholder: 'Notes',
                maxLines: 6,
                minLines: 3,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              spacing: 12,
              children: [
                const PrismTextField(placeholder: 'Glass field'),
                Align(
                  alignment: Alignment.centerLeft,
                  child: PrismTooltip(
                    key: _tooltip,
                    message: 'Check for anything new',
                    style: const PrismTooltipStyle(preferBelow: true),
                    child: PrismButton.icon(
                      label: 'Refresh',
                      icon: const Icon(CupertinoIcons.arrow_clockwise),
                      onPressed: () {},
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ],
  );
}
