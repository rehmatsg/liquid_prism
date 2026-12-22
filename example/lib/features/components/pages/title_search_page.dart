import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/catalogue.dart';
import 'package:liquid_prism_example/features/components/catalogue_tab.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/empty_state.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/page_layout.dart';
import 'package:liquid_prism_example/shared/symbol_tile.dart';

/// A page whose title is its search field, beside the back button, with
/// suggestions under it. The page lists what was searched for.
class TitleSearchPage extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<TitleSearchPage> createState() => _TitleSearchPageState();
}

class _TitleSearchPageState extends State<TitleSearchPage> {
  var _typed = '';
  var _searched = '';

  void _search(String query) => setState(() => _searched = query.trim());

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final found = searchCatalogue(_searched);
    return PrismScaffold(
      backgroundColor: colors.systemGroupedBackground,
      historyTitle: 'Search',
      navigationBarStyle: const PrismNavigationBarStyle(
        titleAlignment: PrismTitleAlignment.leading,
        minimizationBehavior: PrismMinimizationBehavior.never,
      ),
      title: PrismSearchBar(
        padding: EdgeInsets.zero,
        field: PrismSearchField(
          key: const ValueKey('title-search-field'),
          placeholder: 'Components and APIs',
          autocorrect: false,
          onChanged: (text) => setState(() => _typed = text),
          onSubmitted: _search,
          onCleared: () => _search(''),
          suggestions: PrismSearchSuggestions<ComponentEntry>(
            items: _typed.trim().isEmpty ? const [] : searchCatalogue(_typed),
            itemBuilder: (context, entry) => PrismSearchSuggestion(
              title: entry.title,
              subtitle: entry.summary,
              leading: Icon(entry.icon),
              trailing: const PrismSearchSuggestionAction.fill(),
            ),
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
                  title: 'No Results for “$_searched”',
                  message: 'Check the spelling or try a new search.',
                ),
              ),
            )
          else
            SliverToBoxAdapter(
              child: PrismFormSection(
                header: Text(
                  _searched.isEmpty
                      ? 'All Components'
                      : 'Results for “$_searched”',
                ),
                children: [
                  for (final entry in found)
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
