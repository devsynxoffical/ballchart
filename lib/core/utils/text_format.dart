/// Display formatting for values that arrive as raw identifiers.
extension DisplayCase on String {
  /// Capitalises each word and turns `head_coach` into `Head Coach`. Existing
  /// capitals (PG, U14, McKay) are kept. Staff with their own role are `custom`.
  String get displayCase => this == 'custom'
      ? 'Staff'
      : replaceAll('_', ' ')
          .split(' ')
          .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
          .join(' ');
}
