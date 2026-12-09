import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_localizations.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/navigation/prism_tab_section.dart';
import 'package:liquid_prism/src/navigation/sidebar_edit.dart';
import 'package:liquid_prism/src/theme/foreground.dart';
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
    this.rowTabs = const [],
    this.reorder,
  });

  /// The section whose title the header shows.
  final PrismTabSection section;

  /// The section's rows, in order.
  final List<Widget> rows;

  /// Height of each row, used to settle the motion to a quarter pixel.
  final double rowExtent;

  /// Whether a gap separates the header from what is above it.
  final bool gap;

  /// Index in the tab bar's tabs of each row, in order.
  final List<int> rowTabs;

  /// Reorder handles and their callback while the sidebar is edited.
  final SidebarReorder? reorder;

  @override
  State<SidebarSection> createState() => _SidebarSectionState();
}

class _SidebarSectionState extends State<SidebarSection>
    with TickerProviderStateMixin {
  late final _open = RetargetablePrismSpring(vsync: this);
  late final _settle = RetargetablePrismSpring(vsync: this);
  int? _from;
  double _dy = 0;
  Map<int, double> _residual = const {};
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
    _settle.dispose();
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

  double _offset(int position) {
    final extent = widget.rowExtent;
    final settle = (_residual[widget.rowTabs[position]] ?? 0) * _settle.value;
    final from = _from;
    if (from == null) return settle;
    if (position == from) return _dy;
    final top = from * extent + _dy;
    if (position > from) {
      return -extent *
          ((top - (position - 1) * extent) / extent).clamp(0.0, 1.0);
    }
    return extent * (((position + 1) * extent - top) / extent).clamp(0.0, 1.0);
  }

  void _start(int position) {
    _settle.stop();
    setState(() {
      _from = position;
      _dy = _offset(position);
      _residual = const {};
    });
  }

  void _update(double delta) {
    final from = _from;
    if (from == null) return;
    final extent = widget.rowExtent;
    final count = widget.rows.length;
    setState(
      () => _dy = (_dy + delta).clamp(
        -from * extent,
        (count - 1 - from) * extent,
      ),
    );
  }

  void _end() {
    final from = _from;
    if (from == null) return;
    final extent = widget.rowExtent;
    final to = ((from * extent + _dy) / extent).round().clamp(
      0,
      widget.rows.length - 1,
    );
    final order = [...widget.rowTabs];
    order.insert(to, order.removeAt(from));
    final residual = <int, double>{
      for (var position = 0; position < order.length; position++)
        widget.rowTabs[position]:
            position * extent +
            _offset(position) -
            order.indexOf(widget.rowTabs[position]) * extent,
    };
    setState(() {
      _from = null;
      _dy = 0;
      _residual = residual;
    });
    _settle.value = 1;
    springPrism(
      _settle,
      0,
      NativeMotion.sidebarSectionDisclosure,
      immediate: prismReducedMotionOf(context),
      precision: PrismSettle.precision(
        pixelsPerUnit: extent * MediaQuery.devicePixelRatioOf(context),
      ),
    );
    _commit(from, to, order);
  }

  void _move(int from, int to) {
    if (to < 0 || to >= widget.rows.length || to == from) return;
    final order = [...widget.rowTabs];
    order.insert(to, order.removeAt(from));
    _commit(from, to, order);
  }

  void _commit(int from, int to, List<int> order) {
    final reorder = widget.reorder;
    if (reorder == null || from == to) return;
    reorder.onReorder(order);
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        PrismLocalizations.of(context)
            .tabMovedAnnouncement(reorder.labels[from], to + 1, order.length),
        Directionality.of(context),
      ),
    );
  }

  Widget _reorderable(BuildContext context, SidebarReorder reorder) {
    final extent = widget.rowExtent;
    final strings = PrismLocalizations.of(context);
    final accent = prismAccentForeground(context);
    Widget slot(int position) {
      final movable = reorder.movable[position];
      return Stack(
        children: [
          widget.rows[position],
          if (movable)
            AnimatedBuilder(
              animation: reorder.progress,
              builder: (context, child) {
                final shown = reorder.progress.value.clamp(0.0, 1.0);
                return PositionedDirectional(
                  end:
                      NativeSidebarEdit.handleEnd -
                      NativeSidebarEdit.slide * (1 - reorder.progress.value),
                  width: NativeSidebarEdit.handleTarget.width,
                  top: 0,
                  bottom: 0,
                  child: Opacity(opacity: shown, child: child),
                );
              },
              child: Semantics(
                container: true,
                label: strings.reorderTabLabel(reorder.labels[position]),
                customSemanticsActions: {
                  if (position > 0)
                    CustomSemanticsAction(
                      label: strings.moveTabUpActionLabel,
                    ): () =>
                        _move(position, position - 1),
                  if (position < widget.rows.length - 1)
                    CustomSemanticsAction(
                      label: strings.moveTabDownActionLabel,
                    ): () =>
                        _move(position, position + 1),
                },
                child: GestureDetector(
                  key: ValueKey(
                    'prism-sidebar-handle-${widget.rowTabs[position]}',
                  ),
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragStart: (_) => _start(position),
                  onVerticalDragUpdate: (details) => _update(details.delta.dy),
                  onVerticalDragEnd: (_) => _end(),
                  onVerticalDragCancel: _end,
                  child: Center(
                    child: CustomPaint(
                      size: NativeSidebarEdit.handleSize,
                      painter: SidebarHandleGlyph(accent),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    }

    final positions = [
      for (var position = 0; position < widget.rows.length; position++)
        if (position != _from) position,
      ?_from,
    ];
    return AnimatedBuilder(
      animation: _settle,
      builder: (context, _) => SizedBox(
        height: extent * widget.rows.length,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final position in positions)
              Positioned(
                key: ValueKey(widget.rowTabs[position]),
                top: position * extent,
                left: 0,
                right: 0,
                height: extent,
                child: Transform.translate(
                  offset: Offset(0, _offset(position)),
                  child: slot(position),
                ),
              ),
          ],
        ),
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
          child: widget.reorder == null
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: widget.rows,
                )
              : _reorderable(context, widget.reorder!),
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

/// Reorder handles of a section's rows and where a reorder goes.
@internal
@immutable
class SidebarReorder {
  /// Creates handles for the rows that are [movable].
  const new({
    required this.progress,
    required this.movable,
    required this.labels,
    required this.onReorder,
  });

  /// Edit mode progress that slides the handles in.
  final Animation<double> progress;

  /// Whether each row has a handle.
  final List<bool> movable;

  /// Label of each row's tab, for its handle and announcements.
  final List<String> labels;

  /// Receives the rows' tab indices in their new order.
  final ValueChanged<List<int>> onReorder;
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
