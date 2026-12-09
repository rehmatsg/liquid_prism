import 'dart:math' as math;

import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/navigation/prism_tab_section.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';
import 'package:liquid_prism/src/theme/typography.dart';

@internal
abstract final class NativeSidebarSection {
  static const headerGap = 10.0;
  static const headerHeight = 44.0;
  static const titleStart = 16.0;
  static const disclosure = 44.0;
  static const disclosureEnd = 1.0;
  static const chevron = Size(10.5, 14);
}

/// A sidebar section: its header and the rows it collapses.
@internal
class SidebarSection extends StatefulWidget {
  /// Creates a section that lists [rows] under a header for [section].
  const new({
    super.key,
    required this.section,
    required this.rows,
    required this.rowExtent,
    this.gap = true,
  });

  /// The section whose title the header shows.
  final PrismTabSection section;

  /// The section's rows, in order.
  final List<Widget> rows;

  /// Height of each row, used to settle the motion to a quarter pixel.
  final double rowExtent;

  /// Whether a gap separates the header from what is above it.
  final bool gap;

  @override
  State<SidebarSection> createState() => _SidebarSectionState();
}

class _SidebarSectionState extends State<SidebarSection>
    with SingleTickerProviderStateMixin {
  late final _open = RetargetablePrismSpring(vsync: this);
  bool _collapsed = false;

  Object get _storageId =>
      (#prismSidebarSection, widget.section.title, widget.section.start);

  @override
  void initState() {
    super.initState();
    _collapsed =
        PageStorage.maybeOf(context)?.readState(context, identifier: _storageId)
            as bool? ??
        false;
    _open.value = _collapsed ? 0 : 1;
  }

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _collapsed = !_collapsed);
    PageStorage.maybeOf(context)
        ?.writeState(context, _collapsed, identifier: _storageId);
    springPrism(
      _open,
      _collapsed ? 0 : 1,
      NativeMotion.sidebarSectionDisclosure,
      immediate: prismReducedMotionOf(context),
      precision: PrismSettle.precision(
        pixelsPerUnit:
            widget.rowExtent *
            widget.rows.length *
            MediaQuery.devicePixelRatioOf(context),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = PrismTheme.colorsOf(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final rows = IgnorePointer(
      ignoring: _collapsed,
      child: ExcludeSemantics(
        excluding: _collapsed,
        child: ExcludeFocus(
          excluding: _collapsed,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: widget.rows,
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.gap) const SizedBox(height: NativeSidebarSection.headerGap),
        Semantics(
          container: true,
          button: true,
          expanded: !_collapsed,
          label: widget.section.title,
          excludeSemantics: true,
          onTap: _toggle,
          child: FocusableActionDetector(
            mouseCursor: SystemMouseCursors.click,
            actions: {
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) {
                  _toggle();
                  return null;
                },
              ),
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _toggle,
              child: SizedBox(
                height: NativeSidebarSection.headerHeight,
                child: Stack(
                  children: [
                    PositionedDirectional(
                      start: NativeSidebarSection.titleStart,
                      end:
                          NativeSidebarSection.disclosure +
                          NativeSidebarSection.disclosureEnd,
                      top: 0,
                      bottom: 0,
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          widget.section.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: prismTextStyle(
                            context,
                            TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w500,
                              color: colors.secondaryLabel,
                            ),
                          ),
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      end: NativeSidebarSection.disclosureEnd,
                      width: NativeSidebarSection.disclosure,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: AnimatedBuilder(
                          animation: _open,
                          builder: (context, child) => Transform.rotate(
                            angle: _open.value * math.pi / 2 * (rtl ? -1 : 1),
                            child: child,
                          ),
                          child: CustomPaint(
                            key: const ValueKey('prism-sidebar-chevron'),
                            size: NativeSidebarSection.chevron,
                            painter: _Chevron(colors.secondaryLabel, rtl: rtl),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _open,
          builder: (context, child) {
            final open = math.max<double>(0, _open.value);
            return ClipRect(
              clipBehavior: open < 1 ? Clip.hardEdge : Clip.none,
              child: Align(
                alignment: Alignment.bottomCenter,
                heightFactor: open,
                child: Offstage(
                  offstage: _collapsed && open == 0,
                  child: child,
                ),
              ),
            );
          },
          child: rows,
        ),
      ],
    );
  }
}

class _Chevron extends CustomPainter {
  const new(this.color, {required this.rtl});
  final Color color;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 2.2;
    final tip = rtl ? stroke / 2 + .2 : size.width - stroke / 2 - .2;
    final tail = rtl ? size.width - stroke / 2 - .2 : stroke / 2 + .2;
    canvas.drawPath(
      Path()
        ..moveTo(tail, stroke / 2 + .2)
        ..lineTo(tip, size.height / 2)
        ..lineTo(tail, size.height - stroke / 2 - .2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_Chevron oldDelegate) =>
      color != oldDelegate.color || rtl != oldDelegate.rtl;
}
