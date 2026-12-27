import 'package:flutter_test/flutter_test.dart';
import 'package:telecommunication_web/utils/postgrest_filter.dart';

void main() {
  group('orIlikeFilter', () {
    test('builds a quoted ilike filter for each column', () {
      expect(
        orIlikeFilter(['title', 'description'], 'tcp'),
        'title.ilike."%tcp%",description.ilike."%tcp%"',
      );
    });

    test('keeps commas and spaces inside the quoted pattern', () {
      expect(
        orIlikeFilter(['title', 'description'], 'tcp, ip'),
        'title.ilike."%tcp, ip%",description.ilike."%tcp, ip%"',
      );
    });

    test('escapes double quotes and backslashes', () {
      expect(orIlikeFilter(['title'], 'a"b\\c'), 'title.ilike."%a\\"b\\\\c%"');
    });

    test('trims surrounding whitespace', () {
      expect(orIlikeFilter(['title'], '  tcp  '), 'title.ilike."%tcp%"');
    });
  });
}
