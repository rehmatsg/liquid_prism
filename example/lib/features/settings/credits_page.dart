import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/data/credits.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/page_layout.dart';

/// Credits for the bundled photographs.
class CreditsPage extends StatelessWidget {
  /// Creates the page.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    return PrismScaffold(
      backgroundColor: colors.systemGroupedBackground,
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
                    label: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(photographer),
                        Text(
                          '$file · $source',
                          style: AppText.footnote.copyWith(
                            color: colors.secondaryLabel,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
