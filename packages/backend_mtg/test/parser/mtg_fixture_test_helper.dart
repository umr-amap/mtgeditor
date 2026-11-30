import 'dart:io';

import 'package:backend_mtg/src/parser/mtg_parser.dart';
import 'package:test/test.dart';

void expectMtgFixture({
  required String filename,
  required List<String> classSymbols,
  required int descriptionCount,
  required int featureCount,
  required int nodeCount,
  required String firstEntityCode,
}) {
  group('MTGParser with $filename', () {
    late Map<String, dynamic> parsed;

    setUpAll(() async {
      parsed = MTGParser(
        lines: await File('test/files/$filename').readAsLines(),
      ).parseMtgFile();
    });

    test('reads the MTG code and classes', () {
      expect(parsed['code'], 'FORM-A');

      final classes = (parsed['classes'] as Map<int, dynamic>)
          .entries
          .skip(1)
          .map((entry) => (entry.value as Map<String, String>)['SYMBOL'])
          .toList();
      expect(classes, classSymbols);
    });

    test('reads all descriptions and features', () {
      final descriptions = parsed['description'] as Map<int, dynamic>;
      final features = parsed['features'] as Map<int, dynamic>;

      expect(descriptions.length - 1, descriptionCount);
      expect(features.length - 1, featureCount);
    });

    test('reads all MTG entities in file order', () {
      final nodes = parsed['mtg'] as Map<int, dynamic>;

      expect(nodes, hasLength(nodeCount));
      expect(
        (nodes.values.first as Map<String, String?>)['ENTITY-CODE'],
        firstEntityCode,
      );
    });
  });
}
