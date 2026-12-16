import 'dart:io';

import 'package:backend_mtg/src/parser/mtg_parser.dart';
import 'package:test/test.dart';

void main() {
  test('adds the scale to every parsed MTG entity dictionary', () async {
    final parsed = MTGParser(
      lines: await File('test/files/simple_plant.mtg').readAsLines(),
    ).parseMtgFile();
    final nodes = parsed['mtg'] as Map<int, dynamic>;
    final rows = nodes.values.cast<Map<String, String?>>();

    expect(
      rows.map((row) => row['SCALE-SYMBOL']).toList(),
      [
        r'$',
        'Individual',
        'Axis',
        'Internode',
        'Leaf',
        'Internode',
        'Leaf',
      ],
    );
    expect(
      rows.map((row) => row['SCALE']).toList(),
      ['0', '1', '2', '3', '3', '3', '3'],
    );
  });
}
