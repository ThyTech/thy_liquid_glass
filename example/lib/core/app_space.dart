/// Spacing tokens of the example app. Sections own their gap on the bottom
/// side only ([section]); items that belong together use [group].
abstract final class AppSpace {
  /// Horizontal page padding.
  static const double page = 16;

  /// Gap below a section / card.
  static const double section = 24;

  /// Gap inside a group (caption → card, input → its hint).
  static const double group = 10;

  /// Small gap (icon → text, chip → chip).
  static const double tight = 8;

  /// Card corner radius.
  static const double radius = 22;

  /// Nav bar height and the gap below it.
  static const double navBar = 64;
  static const double navGap = 10;

  /// Bottom padding of scrolling pages so the last item clears the
  /// floating nav bar (and the part of its lens that sticks out).
  static const double navClearance = navBar + navGap + section;
}
