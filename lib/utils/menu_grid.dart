// Kept in step by hand with the copy in the sibling app: the guest tablet
// and the till are meant to look like one product, so a token changed here
// is changed there too.
/// The proportions of the dish grid, shared by the till and the guest tablet.
///
/// Both used to pin the cell *height* at 268 and let the width fall out of
/// however much room the app had. The two apps have different room — the
/// tablet gives the grid 1137px, the console 964 — so the same 268 produced a
/// 218-wide card in one and a 232-wide card in the other, and the console's
/// looked squat beside it.
///
/// Height is derived from width instead. Whatever the sidebar or the basket
/// rail is doing, a dish card has the shape the design drew.
class MenuGrid {
  const MenuGrid._();

  /// Cells are at most this wide; the row takes as many as fit.
  ///
  /// Not the design's own 210: CSS `auto-fill` counts `floor(width / min)` and
  /// Flutter counts `ceil(width / max)`, so the same number here would give
  /// six to a row where the mock has five.
  static const double maxCrossAxisExtent = 260;

  /// 210 × 268 in the mock. Width over height, the way Flutter wants it.
  static const double cardAspectRatio = 210 / 268;

  /// The photo is 150 of the mock's 268, and scales with the card rather than
  /// staying 150 while the card around it grows.
  static const double photoAspectRatio = 210 / 150;

  static const double spacing = 12;
}
