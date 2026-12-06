import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

/// The spacing scale every screen lays out with.
abstract final class Space {
  /// 4 points: hairline gaps, such as between a title and its subtitle.
  static const double xs = 4;

  /// 8 points: between related items.
  static const double s = 8;

  /// 12 points: between controls in a row.
  static const double m = 12;

  /// 16 points: inside cards and between list items.
  static const double l = 16;

  /// 20 points: the page margin, matching grouped form sections.
  static const double page = 20;

  /// 8 points: how far floating glass, such as the composer and the Studio's
  /// panels, sits from the edges of its pane, the bars and the keyboard.
  static const double floating = 8;

  /// 24 points: between groups of content.
  static const double xl = 24;

  /// 32 points: between sections.
  static const double xxl = 32;

  /// The smallest comfortable tap target.
  static const double tap = 44;

  /// The widest readable column on large windows.
  static const double readable = 680;

  /// The widest a floating panel grows.
  static const double panel = 380;
}

/// The corner radii of the app's own surfaces.
abstract final class Corner {
  /// The live preview at the top of a component page.
  static const double preview = 26;

  /// Floating glass panels, such as the Studio's controls.
  static const double panel = 28;

  /// A page shown as if in its own window.
  static const double window = 32;
}

/// The iOS type ramp, in the app font, without colors.
abstract final class AppText {
  /// Large page titles.
  static const largeTitle = TextStyle(
    fontFamily: 'CupertinoSystemDisplay',
    fontSize: 34,
    fontWeight: FontWeight.w700,
    letterSpacing: .4,
    height: 41 / 34,
  );

  /// Prominent headings inside content.
  static const title1 = TextStyle(
    fontFamily: 'CupertinoSystemDisplay',
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: .38,
    height: 34 / 28,
  );

  /// Section headings inside content.
  static const title2 = TextStyle(
    fontFamily: 'CupertinoSystemDisplay',
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -.26,
    height: 28 / 22,
  );

  /// Minor headings.
  static const title3 = TextStyle(
    fontFamily: 'CupertinoSystemText',
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -.45,
    height: 25 / 20,
  );

  /// Emphasized body text.
  static const headline = TextStyle(
    fontFamily: 'CupertinoSystemText',
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -.43,
    height: 22 / 17,
  );

  /// Body text.
  static const body = TextStyle(
    fontFamily: 'CupertinoSystemText',
    fontSize: 17,
    letterSpacing: -.43,
    height: 22 / 17,
  );

  /// Body text set for comfortable reading of long passages.
  static const reading = TextStyle(
    fontFamily: 'CupertinoSystemText',
    fontSize: 17,
    letterSpacing: -.43,
    height: 24 / 17,
  );

  /// Secondary body text.
  static const callout = TextStyle(
    fontFamily: 'CupertinoSystemText',
    fontSize: 16,
    letterSpacing: -.31,
    height: 21 / 16,
  );

  /// Supporting text under titles.
  static const subheadline = TextStyle(
    fontFamily: 'CupertinoSystemText',
    fontSize: 15,
    letterSpacing: -.23,
    height: 20 / 15,
  );

  /// Footnotes and timestamps.
  static const footnote = TextStyle(
    fontFamily: 'CupertinoSystemText',
    fontSize: 13,
    letterSpacing: -.08,
    height: 18 / 13,
  );

  /// The smallest legible labels.
  static const caption = TextStyle(
    fontFamily: 'CupertinoSystemText',
    fontSize: 12,
    letterSpacing: 0,
    height: 16 / 12,
  );
}

/// Surface colors the package palette leaves to the app.
extension AppColors on PrismColors {
  bool get _dark => brightness == Brightness.dark;

  /// The background of plain screens, such as a conversation.
  Color get background =>
      _dark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);

  /// The background behind grouped sections.
  Color get groupedBackground =>
      _dark ? const Color(0xFF000000) : const Color(0xFFF2F2F7);

  /// The fill of a grouped row or card.
  Color get cell => _dark ? const Color(0xFF1C1C1E) : const Color(0xFFFFFFFF);

  /// The fill of a pressed row.
  Color get cellPressed =>
      _dark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA);

  /// Hairlines between rows.
  Color get separator => _dark
      ? const Color.from(alpha: .6, red: .33, green: .33, blue: .35)
      : const Color.from(alpha: .29, red: .24, green: .24, blue: .26);

  /// The fill of messages from other people.
  Color get incomingBubble =>
      _dark ? const Color(0xFF26252A) : const Color(0xFFE9E9EB);
}
