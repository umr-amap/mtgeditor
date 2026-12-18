import 'dart:convert';

import 'package:backend_mtg/backend_mtg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mtg_editor/database/mtg_tree_converter.dart';

void main() {
  const converter = MtgTreeConverter();

  Map<String, Object?> document({
    Object? root = 'root',
    Object? scales = const [],
    Object? descriptions = const [],
    Object? nodeIndex = const {'1': 'root'},
    Object? nodes = const [
      {
        'key': 'root',
        'id': '1',
        'scale': null,
        'connection': null,
        'parent': null,
        'children': [],
        'attributes': null,
      },
    ],
  }) => {
    'version': 1,
    'root': root,
    'scales': scales,
    'descriptions': descriptions,
    'nodeIndex': nodeIndex,
    'nodes': nodes,
  };

  test('converter round-trips the MTG data through its SQL representation', () {
    final tree = MTGTree(root: MTGNode(id: '1'));

    final decoded = converter.fromSql(converter.toSql(tree));

    expect(decoded.getRoot()!.getId(), '1');
  });

  test('round-trips distinct nodes that share an MTG id', () {
    final root = MTGNode(id: 'Internode0');
    final firstLeaf = MTGNode(id: 'Leaf0');
    final secondLeaf = MTGNode(id: 'Leaf0');
    root
      ..addDescendant(firstLeaf, connexion: '+')
      ..addDescendant(secondLeaf, connexion: '<');
    final tree = MTGTree(
      root: root,
      nodes: {
        root.getInternalId(): root,
        firstLeaf.getInternalId(): firstLeaf,
        secondLeaf.getInternalId(): secondLeaf,
      },
    );

    final decoded = converter.fromSql(converter.toSql(tree));
    final leaves = decoded.getNodesById('Leaf0');

    expect(decoded.getNodes(), hasLength(3));
    expect(leaves, hasLength(2));
    expect(leaves[0].getInternalId(), isNot(leaves[1].getInternalId()));
    expect(leaves.map((node) => node.getParent()!.getId()), [
      'Internode0',
      'Internode0',
    ]);
  });

  test('restores duplicate MTG ids from a legacy payload', () {
    final encoded = jsonEncode(
      document(
        root: 'parent',
        nodeIndex: {'Internode0': 'parent', 'Leaf0': 'second-leaf'},
        nodes: [
          {
            'key': 'parent',
            'id': 'Internode0',
            'scale': null,
            'connection': null,
            'parent': null,
            'children': ['first-leaf', 'second-leaf'],
            'attributes': null,
          },
          {
            'key': 'first-leaf',
            'id': 'Leaf0',
            'scale': null,
            'connection': '+',
            'parent': 'parent',
            'children': [],
            'attributes': null,
          },
          {
            'key': 'second-leaf',
            'id': 'Leaf0',
            'scale': null,
            'connection': '<',
            'parent': 'parent',
            'children': [],
            'attributes': null,
          },
        ],
      ),
    );

    final tree = MtgTreeCodec.decode(encoded);

    expect(tree.getNodesById('Leaf0'), hasLength(2));
    expect(tree.getNodes()!.values.toSet(), hasLength(3));
  });

  test('codec restores links represented by parent references', () {
    final encoded = jsonEncode(
      document(
        nodes: [
          {
            'key': 'root',
            'id': '1',
            'scale': null,
            'connection': null,
            'parent': null,
            'children': [],
            'attributes': null,
          },
          {
            'key': 'child',
            'id': '1.1',
            'scale': null,
            'connection': '+',
            'parent': 'root',
            'children': [],
            'attributes': null,
          },
        ],
        nodeIndex: {'1': 'root', '1.1': 'child'},
      ),
    );

    final tree = MtgTreeCodec.decode(encoded);

    expect(tree.getRoot()!.getDescendants()!.single.getId(), '1.1');
  });

  test('rejects unsupported document and malformed references', () {
    final invalidDocuments = [
      jsonEncode({...document(), 'version': 2}),
      jsonEncode(document(scales: 'not a list')),
      jsonEncode(document(descriptions: 'not a list')),
      jsonEncode(
        document(
          scales: [
            {'symbol': 'P', 'level': 0},
          ],
          nodes: [
            {
              'key': 'root',
              'id': '1',
              'scale': 1,
              'connection': null,
              'parent': null,
              'children': [],
              'attributes': null,
            },
          ],
        ),
      ),
      jsonEncode(
        document(
          nodes: [
            {
              'key': 'root',
              'id': '1',
              'scale': null,
              'connection': null,
              'parent': null,
              'children': ['missing'],
              'attributes': null,
            },
          ],
        ),
      ),
      jsonEncode(
        document(
          nodes: [
            {
              'key': 'root',
              'id': '1',
              'scale': null,
              'connection': null,
              'parent': 'missing',
              'children': [],
              'attributes': null,
            },
          ],
        ),
      ),
      jsonEncode(document(nodeIndex: {'1': 'missing'})),
      jsonEncode(document(root: 'missing')),
      jsonEncode(
        document(
          descriptions: [
            {
              'parents': [-1],
              'children': [],
              'operation': null,
              'limit': null,
            },
          ],
        ),
      ),
    ];

    for (final encoded in invalidDocuments) {
      expect(() => MtgTreeCodec.decode(encoded), throwsFormatException);
    }
  });

  test('rejects malformed attribute values and unsupported runtime values', () {
    final unsupported = MTGTree(
      root: MTGNode(
        id: '1',
        attributes: {MTGAttribute(name: 'unsupported'): Object()},
      ),
    );
    expect(() => MtgTreeCodec.encode(unsupported), throwsFormatException);

    final invalidValue = jsonEncode(
      document(
        nodes: [
          {
            'key': 'root',
            'id': '1',
            'scale': null,
            'connection': null,
            'parent': null,
            'children': [],
            'attributes': [
              {
                'name': 'created',
                'type': 'Date',
                'value': {'kind': 'dateTime', 'value': 12},
              },
            ],
          },
        ],
      ),
    );
    expect(() => MtgTreeCodec.decode(invalidValue), throwsFormatException);

    final unknownKind = jsonEncode(
      document(
        nodes: [
          {
            'key': 'root',
            'id': '1',
            'scale': null,
            'connection': null,
            'parent': null,
            'children': [],
            'attributes': [
              {
                'name': 'value',
                'type': null,
                'value': {'kind': 'unknown', 'value': 12},
              },
            ],
          },
        ],
      ),
    );
    expect(() => MtgTreeCodec.decode(unknownKind), throwsFormatException);
  });
}
