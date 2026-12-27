/// Builds a PostgREST `or` filter that matches [term] against any of [columns]
/// using case-insensitive `ilike`.
///
/// The search value is wrapped in double quotes and embedded double quotes and
/// backslashes are escaped. This keeps characters such as commas, parentheses
/// or quotes typed by the user as literal text instead of breaking the
/// PostgREST filter expression.
String orIlikeFilter(List<String> columns, String term) {
  final escaped = term.trim().replaceAll('\\', '\\\\').replaceAll('"', '\\"');
  final pattern = '"%$escaped%"';
  return columns.map((column) => '$column.ilike.$pattern').join(',');
}
