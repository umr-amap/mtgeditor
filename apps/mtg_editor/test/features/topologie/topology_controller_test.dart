import 'dart:ui';

import 'package:backend_mtg/backend_mtg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mtg_editor/features/topologie/controllers/topology_controller.dart';

void main() {
  MTGTree makeTree({bool indexed = true}) {
    final scale = MTGScale(symbol: 'P', echelle: 1);
    final root = MTGNode(id: '1', scale: scale);
    final left = MTGNode(id: '1.1', scale: scale, connexion: '+');
    final right = MTGNode(id: '1.2', scale: scale, connexion: '<');
    root.addDescendant(left);
    root.addDescendant(right);
    return MTGTree(
      root: root,
      nodes: indexed ? {'1': root, '1.1': left, '1.2': right} : null,
    );
  }

  test('handles an empty tree and inserts only a valid root', () {
    final controller = TopologyController(tree: MTGTree());
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);

    expect(controller.nodes, isEmpty);
    expect(controller.selectedNode, isNull);
    expect(controller.canvasWidth, TopologyController.minimumCanvasWidth);
    expect(controller.canvasHeight, TopologyController.minimumCanvasHeight);
    controller.layoutNodes();
    expect(controller.positions, isEmpty);

    expect(controller.addNode(node: MTGNode()), isFalse);
    final root = MTGNode(id: '1');
    expect(controller.addNode(node: root), isTrue);
    expect(controller.addNode(node: MTGNode(id: '1')), isFalse);
    expect(controller.addNode(node: MTGNode(id: '2')), isFalse);
    expect(controller.nodes, [root]);
    expect(notifications, 1);
  });

  test('lays out descendants and keeps nodes inside the canvas', () {
    final tree = makeTree();
    final controller = TopologyController(tree: tree);
    addTearDown(controller.dispose);

    controller.layoutNodes(origin: const Offset(-1000, -1000));
    expect(controller.positions.keys, containsAll(['1', '1.1', '1.2']));
    expect(controller.positions['1']!.dx, lessThan(0));
    expect(controller.positions['1']!.dy, lessThan(0));

    final child = tree.getNodes()!['1.1']!;
    controller.moveNode(child, const Offset(-20, 200));
    expect(
      controller.positions['1.1']!.dx,
      greaterThanOrEqualTo(TopologyController.canvasPadding),
    );

    controller.positions['1'] = const Offset(200, 200);
    controller.positions['1.1'] = const Offset(200, 200);
    controller.positions['1.2'] = const Offset(200, 200);
    controller.moveNode(tree.getRoot()!, const Offset(200, 200));
    expect(controller.positions['1.1']!.dx, greaterThan(200));
    expect(
      controller.positions['1.2']!.dx,
      greaterThan(controller.positions['1.1']!.dx),
    );
  });

  test('selection notifies listeners and resolves ids from the tree', () {
    final tree = makeTree();
    final controller = TopologyController(tree: tree);
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);

    final child = tree.getNodes()!['1.1']!;
    controller.selectNode(child);
    expect(controller.selectedNode, same(child));
    controller.selectNode(null);
    expect(controller.selectedNode, isNull);
    controller.selectNode(MTGNode(id: 'missing'));
    expect(controller.selectedNode, isNull);
    expect(notifications, 3);
  });

  test('rejects invalid updates and renames a selected node', () {
    final tree = makeTree();
    final controller = TopologyController(tree: tree);
    addTearDown(controller.dispose);
    final root = tree.getRoot()!;
    final child = tree.getNodes()!['1.1']!;
    final attribute = MTGAttribute(
      name: 'height',
      type: MTGAttributeType.double,
    );

    expect(
      controller.updateNode(
        node: child,
        id: '',
        connexion: '+',
        attributes: {},
      ),
      isFalse,
    );
    expect(
      controller.updateNode(
        node: child,
        id: '1',
        connexion: '+',
        attributes: {},
      ),
      isFalse,
    );

    controller.layoutNodes();
    controller.selectNode(child);
    final oldPosition = controller.positions['1.1'];
    expect(
      controller.updateNode(
        node: child,
        id: '1.3',
        connexion: '<',
        attributes: {attribute: 1.75},
      ),
      isTrue,
    );
    expect(child.getId(), '1.3');
    expect(child.getConnexion(), '<');
    expect(child.getAttributes(), {attribute: 1.75});
    expect(tree.getNodes()!['1.3'], same(child));
    expect(tree.getNodes()!.containsKey('1.1'), isFalse);
    expect(controller.selectedNodeId, '1.3');
    expect(controller.nodeRevision, 1);
    expect(oldPosition, isNotNull);

    expect(
      controller.updateNode(node: root, id: '1', connexion: '', attributes: {}),
      isTrue,
    );
  });

  test('updates nodes when the tree has no global index', () {
    final tree = makeTree(indexed: false);
    final controller = TopologyController(tree: tree);
    addTearDown(controller.dispose);
    final child = tree.getRoot()!.getDescendants()!.first;

    controller.layoutNodes();
    controller.selectNode(child);
    expect(
      controller.updateNode(
        node: child,
        id: 'renamed',
        connexion: '+',
        attributes: {},
      ),
      isTrue,
    );
    expect(child.getId(), 'renamed');
    expect(controller.selectedNodeId, 'renamed');
    expect(controller.positions.containsKey('renamed'), isTrue);
  });

  test('removes a selected subtree and clears its positions', () {
    final tree = makeTree();
    final controller = TopologyController(tree: tree);
    addTearDown(controller.dispose);
    final child = tree.getNodes()!['1.1']!;

    controller.layoutNodes();
    controller.selectNode(child);
    controller.removeNode(child);

    expect(controller.selectedNodeId, isNull);
    expect(controller.positions.containsKey('1.1'), isFalse);
    expect(tree.getNodes()!.containsKey('1.1'), isFalse);
    expect(tree.getRoot()!.getDescendants(), hasLength(1));
  });

  test('clamps a large tree to its calculated canvas dimensions', () {
    final root = MTGNode(id: 'root');
    final tree = MTGTree(root: root);
    for (var index = 0; index < 40; index++) {
      root.addDescendant(MTGNode(id: 'child-$index'));
    }

    final controller = TopologyController(tree: tree);
    addTearDown(controller.dispose);
    expect(
      controller.canvasWidth,
      greaterThan(TopologyController.minimumCanvasWidth),
    );
    expect(controller.canvasHeight, TopologyController.minimumCanvasHeight);
    controller.layoutNodes();
    expect(controller.positions, hasLength(41));
  });
}
