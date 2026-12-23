import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

enum _Side { automatic, above, below, leading, trailing }

enum _Length { short, regular, long }

/// Tips: beside controls, bar items and tabs, in the page, and as a tour.
class TipsDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<TipsDemo> createState() => _TipsDemoState();
}

class _TipsDemoState extends State<TipsDemo> {
  static const List<(String, IconData, Alignment)> _buttons = [
    ('corner-start', CupertinoIcons.arrow_up_left, Alignment.topLeft),
    ('corner-end', CupertinoIcons.arrow_up_right, Alignment.topRight),
    ('middle', CupertinoIcons.star, Alignment.center),
    ('low-start', CupertinoIcons.arrow_down_left, Alignment.bottomLeft),
    ('low-end', CupertinoIcons.arrow_down_right, Alignment.bottomRight),
  ];

  late final _tour = PrismTipSequence<String>(const [
    'filter',
    'middle',
    'saved',
  ], onEnd: () => setState(() => _last = 'Tour finished'));
  String? _open;
  String _last = 'Nothing yet';
  int _tab = 0;
  bool _card = true;
  bool _image = true;
  bool _actions = false;
  _Side _side = _Side.automatic;
  _Length _length = _Length.regular;

  @override
  void dispose() {
    _tour.dispose();
    super.dispose();
  }

  PrismTipSide? get _preferred => switch (_side) {
    _Side.automatic => null,
    _Side.above => PrismTipSide.above,
    _Side.below => PrismTipSide.below,
    _Side.leading => PrismTipSide.leading,
    _Side.trailing => PrismTipSide.trailing,
  };

  PrismTip get _tip => PrismTip(
    title: 'Save as a Favorite',
    message: switch (_length) {
      _Length.short => null,
      _Length.regular => 'Your favorites always appear at the top of the list.',
      _Length.long =>
        'Your favorites always appear at the top of the list, on every '
            'device you sign in to. Hold one to move it, or to take it off '
            'the list again. A favorite stays even when its folder is '
            'archived, so you can always find it here.',
    },
    image: _image ? const Icon(CupertinoIcons.star) : null,
    actions: [
      if (_actions) ...[
        PrismTipAction(label: 'Learn More', onPressed: () {}),
        PrismTipAction(label: 'Not Now', onPressed: () {}),
      ],
    ],
  );

  void _toggle(String id) {
    if (_tour.isRunning) return;
    setState(() => _open = _open == id ? null : id);
  }

  /// A tap on the tip's own button is left to the button, which toggles it.
  void _dismissed(String id, PrismTipDismissal reason) => setState(() {
    _last = reason.name;
    if (reason != PrismTipDismissal.target && _open == id) _open = null;
  });

  PrismTipPresentation _presentation(String id, PrismTip tour) =>
      _tour.isRunning
      ? PrismTipPresentation.sequence(sequence: _tour, step: id, tip: tour)
      : PrismTipPresentation(
          tip: _tip,
          visible: _open == id,
          side: _preferred,
          onDismissed: (reason) => _dismissed(id, reason),
        );

  Widget _button(String id, IconData icon) => PrismTipAnchor.presentation(
    presentation: _presentation(
      id,
      const PrismTip(
        title: 'Keep What You Like',
        message: 'Tap the star to save a place.',
        image: Icon(CupertinoIcons.star),
      ),
    ),
    child: PrismButton.icon(
      key: ValueKey('tip-$id'),
      label: 'Show tip',
      icon: Icon(icon),
      onPressed: () => _toggle(id),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _tour,
    builder: (context, _) => DemoPage(
      id: 'tips',
      wallpaper: 1,
      toolbar: [
        PrismToolbarItem(
          key: const ValueKey('tip-filter'),
          label: 'Filter',
          icon: const Icon(CupertinoIcons.line_horizontal_3_decrease),
          onPressed: () => _toggle('filter'),
          tip: _presentation(
            'filter',
            const PrismTip(
              title: 'Filter the List',
              message: 'Show only the places you want to see.',
              image: Icon(CupertinoIcons.line_horizontal_3_decrease),
            ),
          ),
        ),
      ],
      tabBar: PrismTabBar(
        selectedIndex: _tab,
        onSelected: (index) => setState(() => _tab = index),
        tabs: [
          const PrismTab(icon: Icon(CupertinoIcons.map_fill), label: 'Explore'),
          PrismTab(
            icon: const Icon(CupertinoIcons.star_fill),
            label: 'Saved',
            tip: _presentation(
              'saved',
              const PrismTip(
                title: 'Find It Again',
                message: 'Everything you save is in this tab.',
                image: Icon(CupertinoIcons.star_fill),
              ),
            ),
          ),
          const PrismTab(
            icon: Icon(CupertinoIcons.person_fill),
            label: 'Profile',
          ),
        ],
      ),
      preview: SizedBox(
        height: 268,
        child: Stack(
          children: [
            for (final (id, icon, alignment) in _buttons)
              Align(alignment: alignment, child: _button(id, icon)),
            const Align(
              alignment: Alignment(0, .5),
              child: WallpaperCaption('Tap a button to see its tip.'),
            ),
          ],
        ),
      ),
      sections: [
        PrismFormSection(
          header: const Text('In Bars'),
          children: [
            LinkRow(
              label: 'Tip on the toolbar item',
              onTap: () => _toggle('filter'),
            ),
            LinkRow(label: 'Tip on a tab', onTap: () => _toggle('saved')),
          ],
        ),
        PrismFormSection(
          header: const Text('Tour'),
          footer: const Text(
            'Each tip closes before the next one opens. Tap anywhere to go on.',
          ),
          children: [
            LinkRow(
              label: 'Start the tour',
              onTap: () {
                setState(() => _open = null);
                _tour.start();
              },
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
          child: PrismTipCard(
            key: const ValueKey('tip-card'),
            tip: _tip,
            visible: _card,
            arrow: PrismTipSide.below,
            style: const PrismTipStyle(
              cardColor: CupertinoDynamicColor.withBrightness(
                color: CupertinoColors.white,
                darkColor: Color(0xFF1C1C1E),
              ),
            ),
            onDismissed: (reason) => setState(() {
              _last = reason.name;
              _card = false;
            }),
          ),
        ),
        PrismFormSection(
          header: const Text('In the Page'),
          children: [
            SwitchRow(
              label: 'Show the card',
              value: _card,
              onChanged: (value) => setState(() => _card = value),
            ),
          ],
        ),
        PrismFormSection(
          header: const Text('Options'),
          children: [
            ChoiceRow(
              label: 'Side',
              value: _side,
              options: const {
                _Side.automatic: 'Auto',
                _Side.above: 'Above',
                _Side.below: 'Below',
                _Side.leading: 'Leading',
                _Side.trailing: 'Trailing',
              },
              onChanged: (value) => setState(() => _side = value),
            ),
            ChoiceRow(
              label: 'Message',
              value: _length,
              options: const {
                _Length.short: 'None',
                _Length.regular: 'Regular',
                _Length.long: 'Long',
              },
              onChanged: (value) => setState(() => _length = value),
            ),
            SwitchRow(
              label: 'Image',
              value: _image,
              onChanged: (value) => setState(() => _image = value),
            ),
            SwitchRow(
              label: 'Actions',
              value: _actions,
              onChanged: (value) => setState(() => _actions = value),
            ),
            VariantRow(label: 'Last dismissal', child: Text(_last)),
          ],
        ),
      ],
    ),
  );
}
