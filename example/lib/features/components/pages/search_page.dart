import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/catalogue.dart';
import 'package:liquid_prism_example/features/components/catalogue_tab.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/empty_state.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/page_layout.dart';
import 'package:liquid_prism_example/shared/symbol_tile.dart';

/// A search screen: a field pinned in the bar's accessory whose cancel stays
/// visible and closes the screen, with live results in the body.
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
    final found = searchCatalogue(query);
    return PrismScaffold(
      backgroundColor: colors.systemGroupedBackground,
      title: const Text('Search'),
      automaticallyImplyLeading: false,
      accessory: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.page,
            Space.s,
            Space.page,
            Space.s,
          ),
          child: PrismSearchField(
            key: const ValueKey('search-page-field'),
            controller: _query,
            focusNode: _focus,
            placeholder: 'Components and APIs',
            autofocus: true,
            autocorrect: false,
            style: const PrismSearchStyle(
              cancelVisibility: PrismSearchCancelVisibility.always,
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _focus.unfocus(),
            onCancel: () => Navigator.of(context).maybePop(),
          ),
        ),
      ),
      body: PageScrollView(
        slivers: [
          if (found.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.only(top: Space.xxl * 2),
              sliver: SliverToBoxAdapter(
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
                  for (final entry in query.isEmpty ? found.take(5) : found)
                    LinkRow(
                      leading: SymbolTile(
                        entry.icon,
                        color: entry.color(colors),
                      ),
                      label: entry.title,
                      subtitle: entry.summary,
                      onTap: () => openEntry(context, entry),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
