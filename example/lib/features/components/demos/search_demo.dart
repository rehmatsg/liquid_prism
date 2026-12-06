import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/features/components/pages/search_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Search fields: clear and cancel, scopes and tokens, a minimized toolbar
/// search, hosted suggestions and a search page.
class SearchDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<SearchDemo> createState() => _SearchDemoState();
}

class _SearchDemoState extends State<SearchDemo> {
  var _query = '';
  var _alwaysCancel = false;
  var _clear = true;

  @override
  Widget build(BuildContext context) => DemoPage(
    id: 'search',
    wallpaper: 4,
    preview: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PrismSearchField(
          key: const ValueKey('search-preview'),
          placeholder: 'Search your ideas',
          style: PrismSearchStyle(
            showClearButton: _clear,
            cancelVisibility: _alwaysCancel
                ? PrismSearchCancelVisibility.always
                : PrismSearchCancelVisibility.focused,
          ),
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: Space.l),
        WallpaperCaption(
          _query.isEmpty
              ? 'Try typing “a fresh start”.'
              : 'Looking for “$_query”',
        ),
      ],
    ),
    sections: [
      const PrismFormSection(
        header: Text('Scopes and Tokens'),
        footer: Text(
          'Focus the field to choose a scope. Tags become tokens; backspace '
          'at the start of the text selects the last one, then deletes it.',
        ),
        children: [VariantBlock(label: 'Scoped', child: _Scoped())],
      ),
      const PrismFormSection(
        header: Text('Minimized'),
        footer: Text(
          'Search rests as a toolbar button beside other items, expands into '
          'the field on tap and collapses again on cancel.',
        ),
        children: [VariantBlock(label: 'Toolbar', child: _Minimized())],
      ),
      const PrismFormSection(
        header: Text('Suggestions'),
        footer: Text(
          'The field hosts your own dropdown through fieldBuilder, groupId '
          'and onFocusChange. Type a few letters.',
        ),
        children: [VariantBlock(label: 'Autocomplete', child: _Suggest())],
      ),
      const PrismFormSection(
        header: Text('States'),
        children: [
          VariantBlock(
            label: 'Disabled',
            child: PrismSearchField(enabled: false),
          ),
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
            label: 'Always Show Cancel',
            value: _alwaysCancel,
            onChanged: (value) => setState(() => _alwaysCancel = value),
          ),
          LinkRow(
            key: const ValueKey('open-search-page'),
            label: 'Search Page',
            subtitle: 'A pinned field with an always-visible close',
            onTap: () => Navigator.of(context).push<void>(
              CupertinoPageRoute(builder: (_) => const SearchPage()),
            ),
          ),
        ],
      ),
    ],
  );
}

class _Minimized extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      PrismToolbar.group(
        items: [
          PrismToolbarItem(
            label: 'Filter',
            icon: const Icon(CupertinoIcons.line_horizontal_3_decrease),
            onPressed: () {},
          ),
          PrismToolbarItem(
            label: 'Sort',
            icon: const Icon(CupertinoIcons.arrow_up_arrow_down),
            onPressed: () {},
          ),
        ],
      ),
      const SizedBox(width: Space.s),
      const Expanded(
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: PrismSearchField(
            key: ValueKey('search-minimized'),
            minimized: true,
            placeholder: 'Search ideas',
          ),
        ),
      ),
    ],
  );
}

enum _Scope { all, ideas, people }

class _Scoped extends StatefulWidget {
  const new();

  @override
  State<_Scoped> createState() => _ScopedState();
}

class _ScopedState extends State<_Scoped> {
  final _query = PrismSearchController<String>(tokens: [_tag('Glass')]);
  _Scope _scope = _Scope.all;

  static const _tags = ['Glass', 'Light', 'Motion'];

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PrismSearchField(
        key: const ValueKey('search-scoped'),
        controller: _query,
        placeholder: 'Ideas and people',
        autocorrect: false,
        scopes: PrismSearchScopes<_Scope>(
          label: 'Search in',
          selectedValue: _scope,
          onValueChanged: (scope) => setState(() => _scope = scope),
          children: const {
            _Scope.all: Text('All'),
            _Scope.ideas: Text('Ideas'),
            _Scope.people: Text('People'),
          },
        ),
      ),
      const SizedBox(height: Space.m),
      ListenableBuilder(
        listenable: _query,
        builder: (context, _) => Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          children: [
            for (final tag in _tags)
              if (!_query.tokens.contains(_tag(tag)))
                PrismButton(
                  label: tag,
                  icon: const Icon(CupertinoIcons.tag),
                  onPressed: () => _query.insertToken(_tag(tag)),
                ),
          ],
        ),
      ),
    ],
  );
}

PrismSearchToken<String> _tag(String name) =>
    PrismSearchToken(value: name, label: name, icon: CupertinoIcons.tag);

class _Suggest extends StatefulWidget {
  const new();

  @override
  State<_Suggest> createState() => _SuggestState();
}

class _SuggestState extends State<_Suggest> {
  final _query = TextEditingController();
  final _focus = FocusNode();
  final _link = LayerLink();
  final _portal = OverlayPortalController();
  final _group = Object();

  static const _words = [
    'Glass',
    'Lens',
    'Light',
    'Prism',
    'Refraction',
    'Ripple',
    'Spring',
  ];

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PrismSearchField(
    controller: _query,
    focusNode: _focus,
    placeholder: 'Start with L or P',
    autocorrect: false,
    groupId: _group,
    onTapOutside: (_) => _focus.unfocus(),
    onFocusChange: (focused) => focused ? _portal.show() : _portal.hide(),
    fieldBuilder: (context, field) => OverlayPortal(
      controller: _portal,
      overlayChildBuilder: (context) => CompositedTransformFollower(
        link: _link,
        targetAnchor: Alignment.bottomLeft,
        offset: const Offset(0, Space.s),
        showWhenUnlinked: false,
        child: Align(
          alignment: AlignmentDirectional.topStart,
          child: TapRegion(
            groupId: _group,
            child: ValueListenableBuilder(
              valueListenable: _query,
              builder: (context, value, _) {
                final query = value.text.trim().toLowerCase();
                final matches = [
                  for (final word in _words)
                    if (query.isNotEmpty &&
                        word.toLowerCase().startsWith(query))
                      word,
                ];
                if (matches.isEmpty) return const SizedBox.shrink();
                return SizedBox(
                  width: _link.leaderSize?.width,
                  child: PrismSurface(
                    shape: const PrismShape.rect(cornerRadius: 22),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final word in matches)
                          PrismFormRow(
                            label: Text(word),
                            onTap: () {
                              _query.text = word;
                              _focus.unfocus();
                            },
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
      child: CompositedTransformTarget(link: _link, child: field),
    ),
  );
}
