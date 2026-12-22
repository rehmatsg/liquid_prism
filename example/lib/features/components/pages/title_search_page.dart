import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/catalogue.dart';
import 'package:liquid_prism_example/features/components/catalogue_search.dart';

/// A page whose title is its search field, beside the back button, with
/// suggestions under it. The page lists what was searched for.
class TitleSearchPage extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<TitleSearchPage> createState() => _TitleSearchPageState();
}

class _TitleSearchPageState extends State<TitleSearchPage> {
  static const double _fieldHeight = 44;

  var _typed = '';
  var _searched = '';

  void _search(String query) => setState(() => _searched = query.trim());

  @override
  Widget build(BuildContext context) => PrismScaffold(
    backgroundColor: PrismColors.of(context).systemGroupedBackground,
    historyTitle: 'Search',
    navigationBarStyle: const PrismNavigationBarStyle(
      titleAlignment: PrismTitleAlignment.leading,
      minimizationBehavior: PrismMinimizationBehavior.never,
    ),
    title: PrismSearchField(
      key: const ValueKey('title-search-field'),
      placeholder: 'Components and APIs',
      autocorrect: false,
      style: const PrismSearchStyle(height: _fieldHeight),
      onChanged: (text) => setState(() => _typed = text),
      onSubmitted: _search,
      onCleared: () => _search(''),
      suggestions: PrismSearchSuggestions<ComponentEntry>(
        items: _typed.trim().isEmpty ? const [] : searchCatalogue(_typed),
        itemBuilder: entrySuggestion,
      ),
    ),
    body: CatalogueResults(query: _searched),
  );
}
