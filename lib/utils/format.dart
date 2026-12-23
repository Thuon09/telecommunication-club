/// Formats a whole number with thousands separators, e.g. 1847 -> 1,847.
String formatCount(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// Builds initials from a person's name, ignoring titles such as "Dr.".
String initialsFor(String name) {
  final cleaned = name.replaceAll(RegExp(r'^(Dr\.|Eng\.|Capt\.|Prof\.)\s*'), '').trim();
  final parts = cleaned.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return 'TC';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
}
