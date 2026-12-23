import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/catalogue.dart';
import 'package:liquid_prism_example/shared/empty_state.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/page_layout.dart';
import 'package:liquid_prism_example/shared/symbol_tile.dart';

/// A form row that opens the catalogue page of [entry].
class EntryRow extends StatelessWidget {
  /// Creates the row.
  const new({super.key, required this.entry});

  /// The page to open.
  final ComponentEntry entry;

  void _open(BuildContext context) {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).push<void>(
      PrismPageRoute(
        settings: RouteSettings(name: '/components/${entry.id}'),
        builder: entry.builder,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LinkRow(
    leading: SymbolTile(
      entry.icon,
      color: entry.color(PrismColors.of(context)),
    ),
    label: entry.title,
    subtitle: entry.summary,
    onTap: () => _open(context),
  );
}

/// The suggestion a search field shows for [entry].
PrismSearchSuggestion entrySuggestion(
  BuildContext context,
  ComponentEntry entry,
) => PrismSearchSuggestion(
  title: entry.title,
  subtitle: entry.summary,
  leading: Icon(entry.icon),
  trailing: const PrismSearchSuggestionAction.fill(),
);

/// The body of a search page: the catalogue pages matching [query].
class CatalogueResults extends StatelessWidget {
  /// Creates the results; an empty [query] lists every page.
  const new({super.key, required this.query});

  /// What was searched for.
  final String query;

  @override
  Widget build(BuildContext context) {
    final found = searchCatalogue(query);
    return PageScrollView(
      slivers: [
        if (found.isEmpty)
          SliverEmptyState(
            child: EmptyState(
              icon: CupertinoIcons.search,
              title: 'No Results for “$query”',
              message: 'Check the spelling or try a new search.',
            ),
          )
        else
          SliverToBoxAdapter(
            child: PrismFormSection(
              header: Text(
                query.isEmpty ? 'All Components' : 'Results for “$query”',
              ),
              children: [for (final entry in found) EntryRow(entry: entry)],
            ),
          ),
      ],
    );
  }
}
