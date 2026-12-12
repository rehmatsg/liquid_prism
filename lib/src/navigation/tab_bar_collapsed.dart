part of 'prism_tab_bar.dart';

extension _TabBarCollapsed on _PrismTabBarState {
  Widget _collapsed({
    required Size barSize,
    required double gap,
    required double circle,
    required double height,
    required double width,
    required EdgeInsets padding,
    required double iconSize,
    required double labelShift,
    required PrismColors colors,
    required Color selectedAccent,
    required PrismTabBarStyle style,
    required PrismShape selectionShape,
    required Widget row,
    required Widget? badges,
  }) {
    final prominent = _circled;
    final barHeight = barSize.height;
    final groupWidth = barSize.width + (prominent == null ? 0 : gap + circle);
    final driven = _searchDriven;
    final searchProgress = driven
        ? math.max(_search!.progress.value, _searchBase)
        : 0.0;
    final progress = driven ? searchProgress : _minimize.value;
    final centring = driven ? searchProgress : _minimizeCentre.value;
    const extent = TabBarMetrics.minimizedExtent;
    final inset = TabBarMetrics.minimizedInset(
      barHeight,
      group: groupWidth,
      row: PrismChrome.maybeOf(context)?.tabBarRow,
    );
    Rect place(Rect rect) => _rtl
        ? Rect.fromLTWH(
            groupWidth - rect.right,
            rect.top,
            rect.width,
            rect.height,
          )
        : rect;
    Rect morph(Rect from, Rect to) => Rect.fromCenter(
      center: Offset.lerp(from.center, to.center, centring)!,
      width: math.max(0, ui.lerpDouble(from.width, to.width, progress)!),
      height: math.max(0, ui.lerpDouble(from.height, to.height, progress)!),
    );
    Rect circleAt(double x) => Rect.fromCenter(
      center: Offset(x, barHeight / 2),
      width: extent,
      height: extent,
    );
    final rest = place(Offset.zero & barSize);
    final target = place(circleAt(inset + extent / 2));
    final housing = morph(rest, target);
    Offset slotCentre(int index) =>
        rest.topLeft +
        Offset(
          padding.left + width * (_physical(index) + .5),
          padding.top + height / 2,
        );

    final leading = _leading;
    final tab = widget.tabs[leading];
    final selected = leading == widget.selectedIndex;
    final searching = _searchActive;
    final accented = selected || searching;
    final color = widget.onSelected == null
        ? colors.disabledLabel
        : accented
        ? selectedAccent
        : style.unselectedColor ?? colors.label;
    final glyph = Offset.lerp(
      slotCentre(leading) - Offset(0, labelShift),
      target.center,
      centring,
    )!;
    final faded = (1 - progress).clamp(0.0, 1.0);
    final pill = (prominent == null ? 1.0 : _pill.value) * faded;
    final blur = NativeMotion.tabMorphBlur * progress.clamp(0.0, 1.0);
    final contentScale = housing.height / barHeight;
    final contentShift = housing.center - rest.center;
    final pressScale = _circleHeld || _circlePress.isAnimating
        ? _circlePress.value
        : 1 + _pressCarry * progress;
    final body = PrismPressFeedback(
      progress: _circleGlow.value.clamp(0, 1) * NativeMotion.buttonGlowOpacity,
      scale: pressScale,
      stretch: PrismStretchTransform(scaleX: pressScale, scaleY: pressScale),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          RawPrismSurface(
            glass: style.glass,
            optics: style.optics,
            blur: style.blur,
            shape: style.shape,
            role: PrismRole.tabBar,
            child: SizedBox.fromSize(size: housing.size),
          ),
          if (pill > 0)
            Positioned.fromRect(
              key: const ValueKey('tab-selection'),
              rect: morph(
                Rect.fromCenter(
                  center: slotCentre(widget.selectedIndex),
                  width: width + 8,
                  height: height,
                ),
                target,
              ).shift(-housing.topLeft),
              child: IgnorePointer(
                child: Opacity(
                  opacity: pill,
                  child: PrismSelection(
                    selected: true,
                    shape: selectionShape,
                    color: style.selectionColor,
                    blur:
                        style.selectionBlur ??
                        selectionBlur(
                          context,
                          blur: style.blur,
                          optics: style.optics,
                          glass: style.glass,
                        ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          if (faded > 0)
            Positioned.fill(
              key: const ValueKey('tab-minimizing-content'),
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: ClipPath(
                    clipper: _ShapeClipper(style.shape ?? PrismShape.capsule),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fromRect(
                          rect: rest.shift(-housing.topLeft),
                          child: Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.translationValues(
                              contentShift.dx,
                              contentShift.dy,
                              0,
                            )..scaleByDouble(contentScale, contentScale, 1, 1),
                            child: ImageFiltered(
                              enabled: blur > 0,
                              imageFilter: ui.ImageFilter.blur(
                                sigmaX: blur,
                                sigmaY: blur,
                              ),
                              child: Opacity(
                                opacity: faded,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Positioned.fill(
                                      child: Padding(
                                        padding: padding,
                                        child: Stack(children: [row, ?badges]),
                                      ),
                                    ),
                                  ],
                                ),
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
          Positioned.fromRect(
            rect: Rect.fromCenter(
              center: glyph - housing.topLeft,
              width: extent,
              height: extent,
            ),
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Center(
                  child: IconTheme.merge(
                    data: IconThemeData(size: iconSize, color: color),
                    child: KeyedSubtree(
                      key: const ValueKey('tab-minimized-icon'),
                      child: accented ? tab.selectedIcon ?? tab.icon : tab.icon,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    final expandable =
        searching ||
        widget.onExpand != null ||
        PrismChrome.maybeOf(context)?.onTabBarExpand != null;
    final restore = searching ? _closeSearch : _expand;
    final search = prominent == null
        ? widget.tabs.indexWhere((tab) => tab.role == PrismTabRole.search)
        : -1;
    final trailing =
        prominent ?? (search < 0 || search == leading ? null : search);
    final trailingTarget = place(circleAt(groupWidth - inset - extent / 2));
    final trailingRect = trailing == null
        ? null
        : prominent != null
        ? morph(
            place(Rect.fromLTWH(barSize.width + gap, 0, circle, circle)),
            trailingTarget,
          )
        : morph(
            Rect.fromCenter(
              center: slotCentre(search),
              width: width + 8,
              height: height,
            ),
            trailingTarget,
          );
    return SizedBox(
      width: groupWidth,
      height: barHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fromRect(
            rect: housing,
            child: Semantics(
              key: const ValueKey('tab-minimized'),
              container: true,
              button: true,
              selected: selected,
              enabled: expandable,
              label: tab.label,
              value: PrismLocalizations.of(context).collapsedTabBarValue,
              sortKey: const OrdinalSortKey(0, name: _semanticOrder),
              excludeSemantics: true,
              onTap: expandable ? restore : null,
              child: FocusableActionDetector(
                focusNode: _focusNodes[leading],
                enabled: expandable,
                actions: {
                  ActivateIntent: CallbackAction<ActivateIntent>(
                    onInvoke: (_) {
                      restore();
                      return null;
                    },
                  ),
                },
                child: expandable
                    ? Listener(
                        onPointerDown: (_) => _pressMinimized(true),
                        onPointerUp: (_) => _pressMinimized(false),
                        onPointerCancel: (_) => _pressMinimized(false),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          excludeFromSemantics: true,
                          onTap: restore,
                          child: body,
                        ),
                      )
                    : body,
              ),
            ),
          ),
          if (trailing != null && trailingRect != null && !driven)
            Positioned.fromRect(
              rect: trailingRect,
              child: _circle(
                trailing,
                trailingRect.size,
                iconSize,
                colors,
                selectedAccent,
                style,
                vertical: false,
                collapsed: true,
                appearing: prominent == null ? progress.clamp(0.0, 1.0) : 1,
                capsule: prominent == null,
              ),
            ),
        ],
      ),
    );
  }

  Widget _searchCircle(Widget circle, Size size) =>
      _searchDriven ? SizedBox.fromSize(size: size) : circle;

  Widget _presence(Widget child) => _circled == null
      ? child
      : PrismPresence(
          progress: _pill,
          contentBlur: 0,
          materialize: false,
          child: child,
        );

  Widget _circle(
    int index,
    Size size,
    double iconSize,
    PrismColors colors,
    Color selectedAccent,
    PrismTabBarStyle style, {
    required bool vertical,
    bool collapsed = false,
    double appearing = 1,
    bool capsule = false,
  }) {
    final tab = widget.tabs[index];
    final enabled = widget.onSelected != null;
    final selected = widget.selectedIndex == index;
    final icon = selected ? tab.selectedIcon ?? tab.icon : tab.icon;
    void activate() {
      _commit(index);
      if (collapsed) _expand();
    }

    final color = !enabled
        ? colors.disabledLabel
        : selected
        ? selectedAccent
        : style.unselectedColor ?? colors.label;
    final glyph = IconTheme.merge(
      data: IconThemeData(size: iconSize, color: color),
      child: Center(
        child: ValueListenableBuilder<int?>(
          valueListenable: _circleDown,
          builder: (context, down, child) => Opacity(
            opacity:
                appearing *
                (down == index ? NativeMotion.pressedGlyphOpacity : 1),
            child: child,
          ),
          child: icon,
        ),
      ),
    );
    final body = Stack(
      clipBehavior: Clip.none,
      children: [
        RawPrismSurface(
          glass: style.glass,
          optics: style.optics,
          blur: style.blur,
          shape: capsule ? PrismShape.capsule : PrismShape.circle,
          role: PrismRole.tabBar,
          child: SizedBox.fromSize(size: size, child: glyph),
        ),
        if (tab.badge != null)
          Positioned.fill(
            key: const ValueKey('tab-prominent-badge'),
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Center(
                  child: IconTheme.merge(
                    data: IconThemeData(size: iconSize),
                    child: PrismBadgedIcon(
                      badge: tab.badge,
                      color: style.badgeColor,
                      textStyle: style.badgeTextStyle,
                      child: Visibility(
                        visible: false,
                        maintainSize: true,
                        maintainAnimation: true,
                        maintainState: true,
                        child: icon,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    void longPress() {
      _cancelled = false;
      _longPress(index);
    }

    final hold = enabled && widget.onLongPressed != null ? longPress : null;
    final focusable = FocusableActionDetector(
      focusNode: _focusNodes[index],
      enabled: enabled,
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            activate();
            return null;
          },
        ),
      },
      child: SizedBox.fromSize(
        size: size,
        child: enabled
            ? Listener(
                onPointerDown: (_) => _circleDown.value = index,
                onPointerUp: (_) => _circleDown.value = null,
                onPointerCancel: (_) => _circleDown.value = null,
                child: PrismPressable.feedback(
                  motion: style.motion,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTap: activate,
                    onLongPress: hold,
                    child: body,
                  ),
                ),
              )
            : body,
      ),
    );
    return Semantics(
      key: ValueKey(
        tab.role == PrismTabRole.search ? 'tab-search' : 'tab-prominent',
      ),
      container: true,
      button: true,
      selected: selected,
      enabled: enabled,
      label: tab.label,
      value: tab.badge?.semanticLabelOf(context),
      sortKey: OrdinalSortKey(
        collapsed ? 1 : index.toDouble(),
        name: _semanticOrder,
      ),
      excludeSemantics: true,
      onTap: enabled ? activate : null,
      onLongPress: hold,
      child: collapsed
          ? focusable
          : _arrows(
              index,
              enabled: enabled,
              vertical: vertical,
              child: focusable,
            ),
    );
  }
}
