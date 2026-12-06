import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/catalogue.dart';
import 'package:liquid_prism_example/features/components/catalogue_tab.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/empty_state.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/symbol_tile.dart';

/// A search screen: a field pinned in the bar's accessory whose cancel stays
/// visible and closes the screen, results in the body and a bottom bar.
class SearchPage extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _query = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final query = _query.text.trim();
    final found = [
      for (final entry in catalogue)
        if (entry.matches(query)) entry,
    ];
    return PrismScaffold(
      backgroundColor: colors.groupedBackground,
      title: const Text('Search'),
      automaticallyImplyLeading: false,
      accessory: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.l,
            Space.s,
            Space.l,
            Space.s,
          ),
          child: PrismSearchField(
            key: const ValueKey('search-page-field'),
            controller: _query,
            focusNode: _focus,
            placeholder: 'Components and APIs',
            style: const PrismSearchStyle(
              cancelVisibility: PrismSearchCancelVisibility.always,
            ),
            onChanged: (_) => setState(() {}),
            onCancel: () => Navigator.of(context).maybePop(),
          ),
        ),
      ),
      onRefresh: () => Future<void>.delayed(const Duration(seconds: 1)),
      bottomBar: query.isEmpty
          ? null
          : PrismButton(
              key: const ValueKey('search-page-done'),
              label: 'Show ${found.length} results',
              variant: PrismButtonVariant.prominent,
              onPressed: _focus.unfocus,
            ),
      slivers: [
        if (found.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: EmptyState(
                icon: CupertinoIcons.search,
                title: 'No Results for “$query”',
                message: 'Check the spelling or try a new search.',
              ),
            ),
          )
        else
          SliverToBoxAdapter(
            child: PrismFormSection(
              header: Text(query.isEmpty ? 'Suggestions' : 'Components'),
              children: [
                for (final entry in found)
                  LinkRow(
                    leading: SymbolTile(entry.icon, color: entry.color(colors)),
                    label: entry.title,
                    subtitle: entry.summary,
                    onTap: () => openEntry(context, entry),
                  ),
              ],
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
      ],
    );
  }
}
