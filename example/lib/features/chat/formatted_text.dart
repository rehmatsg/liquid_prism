import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/shared/design.dart';

/// Renders the reply markup: headings, bullet and numbered lists, paragraphs
/// and bold runs.
class FormattedText extends StatelessWidget {
  /// Creates formatted text from [markup].
  const new(this.markup, {super.key});

  /// `# ` and `## ` headings, `- ` and `1. ` list items, `**bold**` runs.
  final String markup;

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final body = AppText.reading.copyWith(color: colors.label);
    final lines = markup.split('\n').where((line) => line.trim().isNotEmpty);
    final blocks = <Widget>[];
    for (final line in lines) {
      final gap = blocks.isEmpty ? 0.0 : Space.m;
      if (line.startsWith('## ')) {
        blocks.add(
          _block(
            gap + Space.xs,
            Semantics(
              header: true,
              child: Text.rich(
                _spans(
                  line.substring(3),
                  AppText.headline.copyWith(color: colors.label),
                ),
              ),
            ),
          ),
        );
      } else if (line.startsWith('# ')) {
        blocks.add(
          _block(
            gap,
            Semantics(
              header: true,
              child: Text.rich(
                _spans(
                  line.substring(2),
                  AppText.title3.copyWith(color: colors.label),
                ),
              ),
            ),
          ),
        );
      } else if (_listMarker.firstMatch(line) case final match?) {
        final numbered = match.group(1) != '-';
        blocks.add(
          _block(
            gap - Space.xs,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: Space.xl,
                  child: Text(
                    numbered ? match.group(1)! : '•',
                    style: body.copyWith(
                      color: numbered ? colors.secondaryLabel : colors.label,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                Expanded(
                  child: Text.rich(_spans(line.substring(match.end), body)),
                ),
              ],
            ),
          ),
        );
      } else {
        blocks.add(_block(gap, Text.rich(_spans(line, body))));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: blocks,
    );
  }

  static final _listMarker = RegExp(r'^(-|\d+\.) ');

  static Widget _block(double top, Widget child) => Padding(
    padding: EdgeInsets.only(top: top < 0 ? 0 : top),
    child: child,
  );

  static TextSpan _spans(String text, TextStyle style) {
    final parts = text.split('**');
    final closed = parts.length.isOdd;
    return TextSpan(
      style: style,
      children: [
        for (final (index, part) in parts.indexed)
          if (part.isNotEmpty)
            TextSpan(
              text: part,
              style: index.isOdd && (closed || index < parts.length - 1)
                  ? const TextStyle(fontWeight: FontWeight.w600)
                  : null,
            ),
      ],
    );
  }
}
