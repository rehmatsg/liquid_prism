import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/features/components/pages/search_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';

/// Search fields: clear and cancel, hosted suggestions and a search page.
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
            child: PrismSearchField(placeholder: 'Search', enabled: false),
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
            onTap: () => unawaited(
              Navigator.of(context).push<void>(
                CupertinoPageRoute(builder: (_) => const SearchPage()),
              ),
            ),
          ),
        ],
      ),
    ],
  );
}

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
