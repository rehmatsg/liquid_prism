import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Why a tip was dismissed.
///
/// {@category Controls}
enum PrismTipDismissal {
  /// The close button was tapped.
  close,

  /// Something outside the tip and its target was touched.
  outside,

  /// The control the tip points at was touched.
  target,

  /// One of the tip's actions was chosen.
  action,

  /// Assistive technology or a hardware key asked to leave.
  escape,
}

/// Side of its target a tip prefers.
///
/// {@category Controls}
enum PrismTipSide {
  /// Over the target, with the arrow pointing down.
  above,

  /// Under the target, with the arrow pointing up.
  below,

  /// Before the target in reading direction.
  leading,

  /// After the target in reading direction.
  trailing,
}

/// A button in a tip.
///
/// {@category Controls}
@immutable
class PrismTipAction with Diagnosticable {
  /// Creates a button that runs [onPressed], then dismisses the tip.
  const new({
    required this.label,
    required this.onPressed,
    this.dismisses = true,
  });

  /// Text of the button.
  final String label;

  /// Called when the button is tapped.
  final VoidCallback onPressed;

  /// Whether the tip closes afterwards.
  final bool dismisses;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label))
      ..add(ObjectFlagProperty<VoidCallback>.has('onPressed', onPressed))
      ..add(FlagProperty('dismisses', value: dismisses, ifFalse: 'stays'));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismTipAction &&
          other.label == label &&
          other.onPressed == onPressed &&
          other.dismisses == dismisses;

  @override
  int get hashCode => Object.hash(label, onPressed, dismisses);
}

/// Builds the content of a [PrismTip.custom]; `dismiss` closes it.
///
/// {@category Controls}
typedef PrismTipBuilder = Widget Function(
  BuildContext context,
  VoidCallback dismiss,
);

/// What a tip says: a feature's name, a line about it and what to do next.
///
/// Show it beside a control with a `PrismTipAnchor`, on a toolbar item or a tab
/// through its `tip`, or in the page with a `PrismTipCard`. The app decides who
/// sees it and when.
///
/// {@category Controls}
@immutable
class PrismTip with Diagnosticable {
  /// Creates a tip titled [title].
  const new({
    required String this.title,
    this.message,
    this.image,
    this.actions = const [],
    this.showsCloseButton = true,
  }) : builder = null,
       semanticLabel = null;

  /// Creates a tip with its own content in the bubble or card.
  const new custom({
    required PrismTipBuilder this.builder,
    required String this.semanticLabel,
  }) : title = null,
       message = null,
       image = null,
       actions = const [],
       showsCloseButton = false;

  /// Name of the feature.
  final String? title;

  /// What it does, in a sentence or two.
  final String? message;

  /// Symbol or picture before the text; an [Icon] takes the tint.
  final Widget? image;

  /// Buttons under the text; the first is prominent.
  final List<PrismTipAction> actions;

  /// Whether a close button is in the corner.
  final bool showsCloseButton;

  /// Builds custom content.
  final PrismTipBuilder? builder;

  /// What assistive technology announces for custom content.
  final String? semanticLabel;

  /// What is announced when the tip appears.
  String get announcement =>
      semanticLabel ?? [title, ?message].nonNulls.join('. ');

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('title', title, defaultValue: null))
      ..add(StringProperty('message', message, defaultValue: null))
      ..add(DiagnosticsProperty<Widget>('image', image, defaultValue: null))
      ..add(
        IterableProperty<PrismTipAction>(
          'actions',
          actions,
          defaultValue: const <PrismTipAction>[],
        ),
      )
      ..add(
        FlagProperty(
          'showsCloseButton',
          value: showsCloseButton,
          ifFalse: 'no close button',
        ),
      )
      ..add(ObjectFlagProperty<PrismTipBuilder>.has('builder', builder))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismTip &&
          other.title == title &&
          other.message == message &&
          other.image == image &&
          listEquals(other.actions, actions) &&
          other.showsCloseButton == showsCloseButton &&
          other.builder == builder &&
          other.semanticLabel == semanticLabel;

  @override
  int get hashCode => Object.hash(
    title,
    message,
    image,
    Object.hashAll(actions),
    showsCloseButton,
    builder,
    semanticLabel,
  );
}
