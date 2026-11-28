/// Security and redaction utilities for Safepay payment integration.
/// Complies with strict security policies to prevent logging temporary passport tokens.
class PaymentSecurityUtils {
  PaymentSecurityUtils._();

  /// Redacts query parameters (such as temporary passport tokens) from a checkout URL.
  /// Example:
  /// https://sandbox.api.getsafepay.com/checkout/pay?beacon=abc123xyz
  /// -> https://sandbox.api.getsafepay.com/checkout/pay?[REDACTED]
  static String sanitizeUrl(String? url) {
    if (url == null || url.trim().isEmpty) return 'null';
    try {
      final uri = Uri.parse(url);
      if (!uri.hasQuery) return url;
      return '${uri.origin}${uri.path}?[REDACTED]';
    } catch (_) {
      return '[REDACTED_URL]';
    }
  }

  /// Recursively scrubs sensitive payment fields from debug log payloads.
  static dynamic redactPayload(dynamic data) {
    if (data is Map<String, dynamic>) {
      final sanitized = <String, dynamic>{};
      for (final entry in data.entries) {
        if (entry.key.toLowerCase().contains('checkouturl') &&
            entry.value is String) {
          sanitized[entry.key] = sanitizeUrl(entry.value as String);
        } else if (entry.key.toLowerCase().contains('passport') ||
            entry.key.toLowerCase().contains('token') &&
                entry.value is String &&
                (entry.value as String).length > 20) {
          sanitized[entry.key] = '[REDACTED]';
        } else {
          sanitized[entry.key] = redactPayload(entry.value);
        }
      }
      return sanitized;
    } else if (data is List) {
      return data.map((item) => redactPayload(item)).toList();
    }
    return data;
  }
}
