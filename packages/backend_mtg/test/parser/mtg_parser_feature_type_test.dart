import 'package:backend_mtg/src/parser/mtg_parser.dart';
import 'package:test/test.dart';

void main() {
  group('MTGParser feature value types', () {
    test('accepts values matching their FEATURES types', () {
      final parsed = MTGParser(
        lines: [
          'FEATURES:',
          'NAME\tTYPE',
          'count\tINT',
          'height\tREAL',
          'alive\tBOOLEAN',
          'date\tDD/MM/YY',
          'MTG:',
          'ENTITY-CODE\tcount\theight\talive\tdate',
          'A\t12\t1.5\t1\t29/02/2024',
        ],
      ).parseMtgFile();

      final nodes = parsed['mtg'] as Map<int, Map<String, String?>>;
      expect(nodes[1], {
        'ENTITY-CODE': 'A',
        'count': '12',
        'height': '1.5',
        'alive': '1',
        'date': '29/02/2024',
      });
    });

    test('rejects a value that does not match its FEATURES type', () {
      final parser = MTGParser(
        lines: [
          'FEATURES:',
          'NAME\tTYPE',
          'count\tINT',
          'MTG:',
          'ENTITY-CODE\tcount',
          'A\tnot-an-integer',
        ],
      );

      expect(
        parser.parseMtgFile,
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('count'),
          ),
        ),
      );
    });

    test('allows empty values for typed attributes', () {
      final parsed = MTGParser(
        lines: [
          'FEATURES:',
          'NAME\tTYPE',
          'count\tINT',
          'MTG:',
          'ENTITY-CODE\tcount',
          'A\t',
        ],
      ).parseMtgFile();

      final nodes = parsed['mtg'] as Map<int, Map<String, String?>>;
      expect(nodes[1]?['count'], isNull);
    });
  });
}
