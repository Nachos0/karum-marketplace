// Format IQD integers for display.
// All amounts are stored as integers (IQD).
abstract final class MoneyFormatter {
  // Arabic-Indic digit map
  static const _map = ['٠','١','٢','٣','٤','٥','٦','٧','٨','٩'];

  /// Convert Latin digits in [s] to Arabic-Indic equivalents.
  static String arn(Object n) {
    return n.toString().replaceAllMapped(
      RegExp(r'[0-9]'),
      (m) => _map[int.parse(m.group(0)!)],
    );
  }

  /// Format [amount] as localized IQD string with Arabic-Indic digits.
  /// e.g. 42000 → "٤٢٬٠٠٠"
  static String fmtIQD(int amount) {
    final formatted = amount.abs().toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m.group(1)}٬',
    );
    return arn(formatted);
  }

  /// Format with د.ع suffix. e.g. "٤٢٬٠٠٠ د.ع"
  static String fmtIQDFull(int amount) => '${fmtIQD(amount)} د.ع';

  /// Short thousands format. e.g. 75000 → "٧٥ك"
  static String fmtIQDShort(int amount) {
    if (amount >= 1000000) return '${arn((amount / 1000000).toStringAsFixed(1))}م';
    if (amount >= 1000)    return '${arn((amount / 1000).round())}ك';
    return fmtIQD(amount);
  }
}
