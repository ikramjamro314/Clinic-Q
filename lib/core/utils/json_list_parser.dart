import 'dart:convert';

/// Parses a dynamic API or cached field (List, JSON-encoded array string, or
/// comma-separated string) into a clean list of non-empty strings.
List<String> parseStringList(dynamic field) {
  if (field is List) {
    return field
        .map((e) => _cleanToken(e.toString()))
        .where((e) => e.isNotEmpty)
        .toList();
  }

  if (field is String) {
    final trimmed = field.trim();
    if (trimmed.isEmpty) return const [];

    if (trimmed.startsWith('[') && trimmed.endsWith(']')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is List) {
          return decoded
              .map((e) => _cleanToken(e.toString()))
              .where((e) => e.isNotEmpty)
              .toList();
        }
      } catch (_) {
        // Fall through to delimiter splitting if JSON is malformed.
      }
    }

    return trimmed
        .split(',')
        .map(_cleanToken)
        .where((e) => e.isNotEmpty)
        .toList();
  }

  return const [];
}

String _cleanToken(String raw) {
  var value = raw.trim();
  while (value.isNotEmpty &&
      (value.startsWith('[') ||
          value.startsWith('"') ||
          value.startsWith("'"))) {
    value = value.substring(1).trim();
  }
  while (value.isNotEmpty &&
      (value.endsWith(']') || value.endsWith('"') || value.endsWith("'"))) {
    value = value.substring(0, value.length - 1).trim();
  }
  return value;
}
