import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/data/contacts.dart';
import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/features/components/pages/conversation_title_page.dart';
import 'package:liquid_prism_example/features/components/pages/scaffold_lab/scaffold_lab_page.dart';
import 'package:liquid_prism_example/shared/avatar.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';

enum _Composition { avatar, inline, capsule, text, menu }

/// Navigation titles: glass capsules with avatars, plain titles and alignment.
class TitlesDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<TitlesDemo> createState() => _TitlesDemoState();
}

class _TitlesDemoState extends State<TitlesDemo> {
  _Composition _composition = _Composition.avatar;
  PrismTitleAlignment _alignment = PrismTitleAlignment.automatic;
  var _subtitle = false;

  static const _bar = Size(380, 200);

  @override
  Widget build(BuildContext context) {
    final contact = contacts[1];
    Widget avatar() => ContactAvatar(contact: contact, size: 64);
    final title = switch (_composition) {
      _Composition.text || _Composition.menu => Text(contact.firstName),
      _ => PrismTitle(
        key: const ValueKey('titles-preview'),
        avatar: _composition == _Composition.avatar ? avatar() : null,
        leading: _composition == _Composition.inline ? avatar() : null,
        onPressed: () => setState(
          () => _composition = _Composition
              .values[(_composition.index + 1) % _Composition.values.length],
        ),
        child: Text(contact.firstName),
      ),
    };
    return DemoPage(
      id: 'titles',
      previewHeight: 240,
      preview: AspectRatio(
        aspectRatio: _bar.aspectRatio,
        child: FittedBox(
          child: SizedBox.fromSize(
            size: _bar,
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                size: _bar,
                padding: EdgeInsets.zero,
                viewPadding: EdgeInsets.zero,
              ),
              child: PrismScaffold(
                backgroundColor: const Color(0x00000000),
                automaticallyImplyLeading: false,
                leading: PrismBackButton(onPressed: () {}),
                title: title,
                titleMenu: _composition == _Composition.menu
                    ? const PrismMenu(
                        children: [
                          PrismMenuAction<String>(
                            title: 'Rename',
                            icon: PrismMenuSfSymbol('pencil'),
                          ),
                          PrismMenuAction<String>(
                            title: 'Mute',
                            icon: PrismMenuSfSymbol('bell.slash'),
                          ),
                        ],
                      )
                    : null,
                subtitle: _subtitle ? const Text('Active now') : null,
                navigationBarStyle: PrismNavigationBarStyle(
                  titleAlignment: _alignment,
                ),
                toolbar: [
                  PrismToolbarItem(
                    icon: const Icon(CupertinoIcons.phone),
                    label: 'Call',
                    onPressed: () {},
                  ),
                ],
                body: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
      sections: [
        PrismFormSection(
          header: const Text('Composition'),
          footer: const Text(
            'Changing the avatar or leading widget animates one avatar '
            'between the layouts on a shared spring. Tap the capsule to '
            'cycle.',
          ),
          children: [
            ChoiceRow<_Composition>(
              label: 'Title',
              value: _composition,
              options: const {
                _Composition.avatar: 'Above',
                _Composition.inline: 'Inline',
                _Composition.capsule: 'Capsule',
                _Composition.text: 'Text',
                _Composition.menu: 'Menu',
              },
              onChanged: (value) => setState(() => _composition = value),
            ),
            ChoiceRow<PrismTitleAlignment>(
              label: 'Alignment',
              value: _alignment,
              options: const {
                PrismTitleAlignment.automatic: 'Auto',
                PrismTitleAlignment.leading: 'Leading',
                PrismTitleAlignment.center: 'Center',
              },
              onChanged: (value) => setState(() => _alignment = value),
            ),
            SwitchRow(
              label: 'Subtitle',
              value: _subtitle,
              onChanged: (value) => setState(() => _subtitle = value),
            ),
          ],
        ),
        PrismFormSection(
          header: const Text('Full pages'),
          children: [
            LinkRow(
              key: const ValueKey('open-conversation-title'),
              label: 'Conversation',
              subtitle: 'A glass title with an avatar and a text button',
              onTap: () => Navigator.of(context).push<void>(
                CupertinoPageRoute(
                  builder: (_) => const ConversationTitlePage(),
                ),
              ),
            ),
            LinkRow(
              label: 'Large Titles and Display Modes',
              subtitle: 'Every title mode, alignment and minimization',
              onTap: () => Navigator.of(context).push<void>(
                CupertinoPageRoute(builder: (_) => const ScaffoldLabPage()),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.s),
      ],
    );
  }
}
