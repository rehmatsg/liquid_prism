import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:liquid_prism/src/controls/prism_search_controller.dart';
import 'package:liquid_prism/src/controls/search_metrics.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

@internal
class TokenChip extends StatelessWidget {
  const new({
    super.key,
    required this.token,
    required this.selected,
    required this.style,
    required this.color,
    required this.selectedColor,
    required this.deleteLabel,
    required this.onSelect,
    required this.onDelete,
  });

  final PrismSearchToken<Object> token;
  final bool selected;
  final TextStyle style;
  final Color color;
  final Color selectedColor;
  final String deleteLabel;
  final VoidCallback? onSelect;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final foreground = selected
        ? const Color(0xFFFFFFFF)
        : style.color ?? PrismTheme.colorsOf(context).label;
    return Semantics(
      label: token.label,
      selected: selected,
      customSemanticsActions: onDelete == null
          ? null
          : {CustomSemanticsAction(label: deleteLabel): onDelete!},
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onSelect,
          child: Container(
            height: SearchMetrics.tokenHeight,
            padding: const EdgeInsets.symmetric(
              horizontal: SearchMetrics.tokenPadding,
            ),
            decoration: ShapeDecoration(
              shape: const StadiumBorder(),
              color: selected ? selectedColor : color,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (token.icon case final icon?) ...[
                  Icon(
                    icon,
                    size: SearchMetrics.tokenIconSize,
                    color: foreground,
                  ),
                  const SizedBox(width: SearchMetrics.tokenSpacing),
                ],
                Text(
                  token.label,
                  maxLines: 1,
                  style: style.copyWith(color: foreground),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
