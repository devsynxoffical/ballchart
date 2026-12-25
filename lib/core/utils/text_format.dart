/// Display formatting for values that arrive as raw identifiers.
extension DisplayCase on String {
  /// Capitalises each word and turns `head_coach` into `Head Coach`. Existing
  /// capitals (PG, U14, McKay) are kept.
  String get displayCase => replaceAll('_', ' ')
      .split(' ')
      .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
      .join(' ');
}
