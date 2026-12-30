import 'package:intl/intl.dart';

final _rupees = NumberFormat.currency(locale: 'en_IN', symbol: '₹');
final _wholeRupees =
    NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

/// Paise as rupees: 123450 → ₹1,234.50; whole rupees drop the paise.
String money(int paise) => paise % 100 == 0
    ? _wholeRupees.format(paise ~/ 100)
    : _rupees.format(paise / 100);

/// What was typed as rupees ("1,234.5") in paise, or null if it isn't money.
int? paiseFrom(String typed) {
  final clean = typed.replaceAll(',', '').replaceAll('₹', '').trim();
  final value = double.tryParse(clean);
  if (value == null || value <= 0) return null;
  return (value * 100).round();
}
