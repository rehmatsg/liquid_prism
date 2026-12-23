/// Liquid Glass surfaces, spring-driven controls, adaptive iOS-style app
/// chrome, and native iOS popup menus for Flutter.
///
/// Call `Prism.initialize` before `runApp` to preload the Impeller fragment
/// shaders, then wrap your app in `PrismTheme` or build pages with
/// `PrismScaffold`.
///
/// ```dart
/// Future<void> main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///   await Prism.initialize();
///   runApp(const MyApp());
/// }
/// ```
///
/// For low-level optical and chrome building blocks, import
/// `package:liquid_prism/primitives.dart`. For test hooks and fakes, import
/// `package:liquid_prism/testing.dart`.
library;

export 'src/controls/prism_button.dart' show PrismButton;
export 'src/controls/prism_button_style.dart'
    show
        PrismButtonRole,
        PrismButtonSizing,
        PrismButtonStyle,
        PrismButtonVariant,
        PrismControlSize,
        PrismLabelPlacement;
export 'src/controls/prism_color_well.dart' show PrismColorWell;
export 'src/controls/prism_color_well_style.dart' show PrismColorWellStyle;
export 'src/controls/prism_form.dart'
    show
        PrismFormRow,
        PrismFormSection,
        PrismSliverFormSection,
        PrismTextFormField;
export 'src/controls/prism_form_style.dart' show PrismFormStyle;
export 'src/controls/prism_search_bar.dart' show PrismSearchBar;
export 'src/controls/prism_search_controller.dart'
    show PrismSearchController, PrismSearchToken;
export 'src/controls/prism_search_field.dart'
    show
        PrismSearchField,
        PrismSearchFieldBuilder,
        PrismSearchScopes,
        PrismSearchSuffixBuilder;
export 'src/controls/prism_search_state.dart' show PrismSearchState;
export 'src/controls/prism_search_style.dart'
    show PrismSearchCancelVisibility, PrismSearchStyle;
export 'src/controls/prism_search_suggestions.dart'
    show
        PrismSearchSuggestion,
        PrismSearchSuggestionAction,
        PrismSearchSuggestions,
        PrismSearchSuggestionsBuilder,
        PrismSearchSuggestionsLoader,
        PrismSearchSuggestionsPage,
        PrismSearchSuggestionsRequest;
export 'src/controls/prism_search_suggestions_style.dart'
    show PrismSearchSuggestionsStyle;
export 'src/controls/prism_segmented_control.dart' show PrismSegmentedControl;
export 'src/controls/prism_segmented_style.dart'
    show PrismSegmentedSizing, PrismSegmentedStyle, PrismSegmentedVariant;
export 'src/controls/prism_slider.dart' show PrismSlider, PrismSliderTick;
export 'src/controls/prism_slider_style.dart' show PrismSliderStyle;
export 'src/controls/prism_stretch_widget.dart'
    show PrismStretch, PrismStretchBuilder;
export 'src/controls/prism_switch.dart' show PrismSwitch;
export 'src/controls/prism_switch_style.dart' show PrismSwitchStyle;
export 'src/controls/prism_text_field.dart' show PrismTextField;
export 'src/controls/prism_text_field_style.dart' show PrismTextFieldStyle;
export 'src/controls/prism_tip.dart'
    show
        PrismTip,
        PrismTipAction,
        PrismTipBuilder,
        PrismTipDismissal,
        PrismTipSide;
export 'src/controls/prism_tip_anchor.dart'
    show PrismTipAnchor, PrismTipPresentation;
export 'src/controls/prism_tip_card.dart' show PrismTipCard;
export 'src/controls/prism_tip_sequence.dart' show PrismTipSequence;
export 'src/controls/prism_tip_style.dart' show PrismTipStyle;
export 'src/controls/prism_tooltip.dart' show PrismTooltip, PrismTooltipState;
export 'src/controls/prism_tooltip_style.dart' show PrismTooltipStyle;
export 'src/core/prism_badge.dart' show PrismBadge;
export 'src/core/prism_colors.dart' show PrismColors;
export 'src/core/prism_container_shape.dart' show PrismContainerShape;
export 'src/core/prism_glass.dart'
    show PrismGlass, PrismGlassVariant, PrismShape;
export 'src/core/prism_haptics.dart'
    show PrismHapticComponent, PrismHapticEvent, PrismHapticKind, PrismHaptics;
export 'src/core/prism_lens_style.dart' show PrismLensStyle;
export 'src/core/prism_localizations.dart'
    show
        PrismDefaultLocalizations,
        PrismLocalizations,
        PrismLocalizationsDelegate;
export 'src/core/prism_motion.dart'
    show PrismControlMotion, PrismMotion, PrismSpring;
export 'src/core/prism_optics.dart' show PrismOptics;
export 'src/core/prism_platform.dart' show PrismOSVersion, PrismPlatform;
export 'src/core/prism_stretch.dart'
    show
        PrismRubberBand,
        PrismStretchAxes,
        PrismStretchPhysics,
        PrismStretchTransform;
export 'src/menu/menu.dart' show PrismMenu;
export 'src/menu/menu_anchor.dart'
    show PrismMenuAnchor, PrismMenuPointAnchor, PrismMenuRectAnchor;
export 'src/menu/menu_elements.dart'
    show
        PrismMenuAction,
        PrismMenuDeferred,
        PrismMenuDivider,
        PrismMenuElement,
        PrismMenuElementSize,
        PrismMenuElementState,
        PrismMenuSection,
        PrismSubmenu;
export 'src/menu/menu_event.dart'
    show
        PrismMenuActionEvent,
        PrismMenuDismissed,
        PrismMenuEvent,
        PrismMenuPresented;
export 'src/menu/menu_icon.dart'
    show
        PrismMenuIcon,
        PrismMenuIconData,
        PrismMenuImage,
        PrismMenuSfSymbol,
        PrismSymbolRenderingMode,
        PrismSymbolScale,
        PrismSymbolWeight;
export 'src/menu/menu_region.dart'
    show PrismMenuAnchorMode, PrismMenuRegion, PrismMenuTrigger;
export 'src/menu/menus.dart' show PrismMenus, prismMenus;
export 'src/navigation/prism_clear_of_fold.dart' show PrismClearOfFold;
export 'src/navigation/prism_foldable.dart'
    show
        PrismFoldBuilder,
        PrismFoldInfo,
        PrismHingeAngleBuilder,
        PrismTwoPane,
        PrismTwoPaneAllowedBounds,
        PrismTwoPanePriority;
export 'src/navigation/prism_keyboard_inset.dart' show PrismKeyboardInset;
export 'src/navigation/prism_navigation_bar_style.dart'
    show
        PrismMinimizationBehavior,
        PrismMinimizationRestoration,
        PrismMinimizationSafeArea,
        PrismNavigationBarStyle,
        PrismTitleAlignment,
        PrismTitleDisplayMode;
export 'src/navigation/prism_page_transition_style.dart'
    show PrismPageTransitionStyle;
export 'src/navigation/prism_page_transitions.dart'
    show
        PrismCupertinoPageTransitionsBuilder,
        PrismPage,
        PrismPageCornerRadiusScope,
        PrismPageRoute,
        PrismPageTransitions,
        PrismPageTransitionsBuilder;
export 'src/navigation/prism_refresh.dart' show PrismRefreshController;
export 'src/navigation/prism_scaffold_style.dart' show PrismScaffoldStyle;
export 'src/navigation/prism_scroll_edge.dart' show PrismScrollEdge;
export 'src/navigation/prism_scroll_edge_style.dart'
    show PrismScrollEdgeStyle, PrismScrollEdgeVariant;
export 'src/navigation/prism_sidebar.dart' show PrismTabBarPlacement;
export 'src/navigation/prism_sliver_app_bar.dart' show PrismSliverAppBar;
export 'src/navigation/prism_sliver_edge_to_edge.dart'
    show PrismSliverEdgeToEdge;
export 'src/navigation/prism_system_chrome.dart'
    show
        PrismFoldPosture,
        PrismReservedRegion,
        PrismSizeClass,
        PrismSystemChromeData,
        PrismSystemChromeScope,
        PrismVerticalBarBehavior;
export 'src/navigation/prism_tab_bar.dart'
    show PrismTab, PrismTabBar, PrismTabBarMinimizeBehavior, PrismTabRole;
export 'src/navigation/prism_tab_bar_search.dart' show PrismTabBarSearch;
export 'src/navigation/prism_tab_bar_style.dart'
    show PrismTabBarSizing, PrismTabBarStyle, PrismTabLabelBehavior;
export 'src/navigation/prism_tab_reselection.dart' show PrismTabReselection;
export 'src/navigation/prism_title.dart' show PrismTitle;
export 'src/navigation/prism_title_style.dart' show PrismTitleStyle;
export 'src/navigation/prism_toast.dart'
    show
        PrismToast,
        PrismToastClosedReason,
        PrismToastController,
        PrismToastHandle,
        PrismToastHost,
        PrismToastKind,
        PrismToastPreset,
        PrismToastSafeArea;
export 'src/navigation/prism_toast_style.dart'
    show PrismToastLayout, PrismToastStyle;
export 'src/navigation/prism_toolbar.dart' show PrismToolbar;
export 'src/navigation/prism_toolbar_content.dart'
    show
        PrismToolbarAxisBehavior,
        PrismToolbarContent,
        PrismToolbarGroup,
        PrismToolbarItem,
        PrismToolbarOverflow,
        PrismToolbarPlacement,
        PrismToolbarSpacer;
export 'src/navigation/prism_toolbar_style.dart'
    show PrismToolbarSize, PrismToolbarStyle;
export 'src/navigation/scaffold/chrome_placement.dart'
    show PrismChromePlacement;
export 'src/navigation/scaffold/prism_scaffold.dart'
    show PrismScaffold, PrismScrollSource;
export 'src/navigation/scaffold/tab_bar_accessory.dart'
    show PrismTabBarAccessoryPlacement;
export 'src/navigation/toolbar_back_button.dart' show PrismBackButton;
export 'src/rendering/edge_fade.dart' show PrismEdge;
export 'src/rendering/glass_group.dart' show PrismGroup, PrismUnion;
export 'src/rendering/prism.dart' show Prism, PrismRenderMode;
export 'src/rendering/prism_transition.dart'
    show PrismTransition, PrismTransitionStyle, PrismVisibility;
export 'src/rendering/prism_transition_snapshot.dart'
    show PrismTransitionSnapshot;
export 'src/rendering/surface.dart' show PrismSurface;
export 'src/theme/prism_theme.dart'
    show PrismAnimatedTheme, PrismTheme, PrismThemeData;
