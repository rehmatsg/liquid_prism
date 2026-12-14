/// Low-level optical, pressable, edge-blur, and system-chrome building blocks
/// for custom Liquid Prism surfaces and controls.
///
/// Most apps only need `package:liquid_prism/liquid_prism.dart`. Import this
/// library when composing custom interactive lenses (`PrismPressable`,
/// `PrismSelection`, `PrismOptics`, `PrismLensStyle`), custom scroll-edge
/// effects (`PrismEdgeBlur`, `PrismEdgeFade`), or observing platform chrome
/// metrics directly (`PrismSystemChrome`).
library;

export 'src/controls/prism_pressable.dart' show PrismPressable;
export 'src/controls/prism_selection.dart' show PrismSelection;
export 'src/core/prism_lens_style.dart' show PrismLensStyle;
export 'src/core/prism_optics.dart' show PrismOptics;
export 'src/navigation/prism_clear_of_fold.dart' show PrismClearOfFold;
export 'src/navigation/prism_foldable.dart' show PrismFoldInfo;
export 'src/navigation/prism_keyboard_inset.dart' show PrismKeyboardInset;
export 'src/navigation/prism_page_transition_style.dart'
    show PrismPageTransitionStyle;
export 'src/navigation/prism_page_transitions.dart'
    show
        PrismPageCornerClip,
        PrismPageCornerRadiusScope,
        PrismRouteTransitionMixin;
export 'src/navigation/prism_system_chrome.dart'
    show
        PrismFoldPosture,
        PrismReservedRegion,
        PrismSizeClass,
        PrismSystemChrome,
        PrismSystemChromeData,
        PrismSystemChromeScope,
        PrismVerticalBarBehavior;
export 'src/navigation/prism_tab_reselection.dart' show PrismTabReselection;
export 'src/rendering/edge_blur.dart' show PrismEdgeBlur, PrismEdgeBlurStrip;
export 'src/rendering/edge_fade.dart'
    show PrismEdge, PrismEdgeFade, PrismFadeCurve;
export 'src/rendering/prism_transition.dart' show PrismPresence;
export 'src/rendering/prism_transition_snapshot.dart'
    show PrismTransitionSnapshot;
