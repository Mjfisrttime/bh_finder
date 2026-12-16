import 'package:intl/intl.dart';

final NumberFormat _pesoIntegerFormatter = NumberFormat.currency(
  locale: 'en_PH',
  symbol: '₱',
  decimalDigits: 0,
);

final NumberFormat _pesoDecimalFormatter = NumberFormat.currency(
  locale: 'en_PH',
  symbol: '₱',
  decimalDigits: 2,
);

final DateFormat _readableDateFormatter = DateFormat('MMM d, yyyy');
final DateFormat _readableDateTimeFormatter = DateFormat('MMM d, yyyy • h:mm a');

/// Formats a numeric amount in Philippine Pesos (e.g., `₱2,500`).
/// Pass [showDecimals] as `true` to include centavos (e.g., `₱2,500.50`).
String formatPeso(num amount, {bool showDecimals = false}) {
  if (showDecimals) {
    return _pesoDecimalFormatter.format(amount);
  }
  return _pesoIntegerFormatter.format(amount.round());
}

/// Normalizes Philippine phone numbers (e.g., `0917-123-4567`, `+63 917 123 4567`,
/// `639171234567`) into a `https://wa.me/...` deep link with URL-encoded [message].
String buildWhatsAppUrl(String phone, String message) {
  final digitsOnly = phone.replaceAll(RegExp(r'[^0-9]'), '');
  String normalized = digitsOnly;

  if (normalized.startsWith('0') && normalized.length == 11) {
    normalized = '63${normalized.substring(1)}';
  } else if (normalized.startsWith('9') && normalized.length == 10) {
    normalized = '63$normalized';
  } else if (normalized.startsWith('00')) {
    normalized = normalized.substring(2);
  }

  final encodedMessage = Uri.encodeComponent(message);
  if (normalized.isEmpty) {
    return 'https://wa.me/?text=$encodedMessage';
  }
  return 'https://wa.me/$normalized?text=$encodedMessage';
}

/// Formats an ISO-8601 or MySQL datetime string cleanly (e.g., `Dec 15, 2026`).
/// Set [includeTime] to `true` to append `• 6:30 PM`.
String formatDate(String? iso, {bool includeTime = false}) {
  if (iso == null || iso.trim().isEmpty) return '—';
  final normalized = iso.trim().contains(' ') && !iso.trim().contains('T')
      ? iso.trim().replaceFirst(' ', 'T')
      : iso.trim();
  final parsed = DateTime.tryParse(normalized);
  if (parsed == null) return iso.trim();
  final local = parsed.isUtc ? parsed.toLocal() : parsed;
  return includeTime
      ? _readableDateTimeFormatter.format(local)
      : _readableDateFormatter.format(local);
}

/// Formats a percentage value cleanly (e.g., `78.5%` or `79%`).
String formatPercent(num value, {int decimals = 0}) {
  return '${value.toStringAsFixed(decimals)}%';
}
