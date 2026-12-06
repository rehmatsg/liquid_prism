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

  /// 24 points: between groups of content.
  static const double xl = 24;

  /// 32 points: between sections.
  static const double xxl = 32;

  /// The smallest comfortable tap target.
  static const double tap = 44;

  /// The widest readable column on large windows.
  static const double readable = 680;
}

/// The iOS type ramp, in the app font, without colors.
abstract final class AppText {
  /// Large page titles.
  static const largeTitle = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w700,
    letterSpacing: .4,
    height: 1.2,
  );

  /// Prominent headings inside content.
  static const title1 = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: .36,
    height: 1.2,
  );

  /// Section headings inside content.
  static const title2 = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -.26,
    height: 1.27,
  );

  /// Minor headings.
  static const title3 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -.45,
    height: 1.25,
  );

  /// Emphasized body text.
  static const headline = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -.43,
    height: 1.29,
  );

  /// Body text.
  static const body = TextStyle(
    fontSize: 17,
    letterSpacing: -.43,
    height: 1.29,
  );

  /// Body text set for comfortable reading of long passages.
  static const reading = TextStyle(
    fontSize: 17,
    letterSpacing: -.43,
    height: 1.41,
  );

  /// Secondary body text.
  static const callout = TextStyle(
    fontSize: 16,
    letterSpacing: -.31,
    height: 1.31,
  );

  /// Supporting text under titles.
  static const subheadline = TextStyle(
    fontSize: 15,
    letterSpacing: -.23,
    height: 1.33,
  );

  /// Footnotes and timestamps.
  static const footnote = TextStyle(
    fontSize: 13,
    letterSpacing: -.08,
    height: 1.38,
  );

  /// The smallest legible labels.
  static const caption = TextStyle(fontSize: 12, height: 1.33);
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
