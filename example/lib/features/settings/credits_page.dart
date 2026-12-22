import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/data/credits.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/page_layout.dart';

/// Credits for the bundled photographs.
class CreditsPage extends StatelessWidget {
  /// Creates the page.
  const new({super.key});

  @override
  Widget build(BuildContext context) => PrismScaffold(
    backgroundColor: PrismColors.of(context).systemGroupedBackground,
    title: const Text('Image Credits'),
    body: PageScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: PrismFormSection(
            footer: const Text(
              'Photographs from Unsplash, used under the Unsplash License. '
              'No photograph shows a person; contact pictures are animals.',
            ),
            children: [
              for (final (file, photographer, source) in credits)
                PrismFormRow(
                  label: TwoLineLabel(
                    title: photographer,
                    subtitle: '$file · $source',
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
