import 'dart:ui' as ui;

import 'package:backend_mtg/backend_mtg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/features/topologie/controllers/topology_controller.dart';
import 'package:mtg_editor/features/topologie/painters/topology_painter.dart';
import 'package:mtg_editor/features/topologie/widgets/dropdown_button_type.dart';
import 'package:mtg_editor/features/topologie/widgets/node_details_sheet.dart';
import 'package:mtg_editor/features/topologie/widgets/node_widget.dart';
import 'package:mtg_editor/features/topologie/widgets/topology_canvas.dart';
import 'package:mtg_editor/features/topologie/widgets/topology_toolbar.dart';

void main() {
  testWidgets('node widget shows the id and responds to taps', (tester) async {
    final node = MTGNode(id: '1.1');
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NodeWidget(
            node: node,
            selected: true,
            color: Colors.blue,
            onTap: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('1.1'), findsOneWidget);
    await tester.tap(find.byType(NodeWidget));
    expect(tapped, isTrue);
  });

  testWidgets('node widget falls back from id to scale symbol and bullet', (
    tester,
  ) async {
    Widget buildNode(MTGNode node) => MaterialApp(
      home: Scaffold(
        body: NodeWidget(
          node: node,
          selected: false,
          color: Colors.blue,
          onTap: () {},
        ),
      ),
    );

    await tester.pumpWidget(buildNode(MTGNode(scale: MTGScale(symbol: 'P'))));
    expect(find.text('P'), findsOneWidget);

    await tester.pumpWidget(buildNode(MTGNode()));
    expect(find.text('•'), findsOneWidget);
  });

  testWidgets('toolbar hides actions until a node is selected', (tester) async {
    var adds = 0;
    var edits = 0;
    var deletes = 0;
    Widget buildToolbar(bool visible) => MaterialApp(
      home: Scaffold(
        body: TopologyToolbar(
          onAdd: () => adds++,
          onEdit: () => edits++,
          onDelete: () => deletes++,
          visible: visible,
        ),
      ),
    );

    await tester.pumpWidget(buildToolbar(false));
    expect(find.text('Ajouter'), findsNothing);
    await tester.pumpWidget(buildToolbar(true));
    await tester.tap(find.text('Ajouter'));
    await tester.tap(find.text('Modifier'));
    await tester.tap(find.byTooltip('Supprimer le nœud sélectionné'));
    expect([adds, edits, deletes], [1, 1, 1]);
  });

  testWidgets('dropdown forwards the selected type and ignores null values', (
    tester,
  ) async {
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DropdownButtonType(onChanged: (value) => selected = value),
        ),
      ),
    );

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Decimal').last);
    await tester.pumpAndSettle();
    expect(selected, 'Decimal');
    expect(find.text('Decimal'), findsOneWidget);
  });

  testWidgets('canvas paints nodes and forwards node taps', (tester) async {
    final root = MTGNode(id: '1');
    final child = MTGNode(id: '1.1');
    root.addDescendant(child, connexion: '+');
    final controller = TopologyController(
      tree: MTGTree(root: root, nodes: {'1': root, '1.1': child}),
    )..layoutNodes();
    addTearDown(controller.dispose);
    var selected = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 600,
            child: TopologyCanvas(
              onRelationTap: (_) {},
              controller: controller,
              onNodeTap: (node) => selected = identical(node, root),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(NodeWidget), findsNWidgets(2));
    await tester.tap(find.text('1'));
    expect(selected, isTrue);
  });

  testWidgets('details panel displays node and attributes and closes', (
    tester,
  ) async {
    final node = MTGNode(
      id: '1.1',
      attributes: {
        MTGAttribute(name: 'height', type: MTGAttributeType.double): 1.75,
        MTGAttribute(name: null, type: MTGAttributeType.String): 'hidden',
      },
    );
    var closed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NodeDetailsPanel(
            node: node,
            revision: 0,
            onClose: () => closed = true,
          ),
        ),
      ),
    );

    expect(find.text('1.1'), findsOneWidget);
    expect(find.text('height : '), findsOneWidget);
    expect(find.text('hidden'), findsNothing);
    await tester.tap(find.byTooltip('Désélectionner'));
    expect(closed, isTrue);
  });

  testWidgets(
    'details panel recreates controllers when node or revision changes',
    (tester) async {
      MTGNode makeNode(String id, String value) => MTGNode(
        id: id,
        attributes: {
          MTGAttribute(name: 'height', type: MTGAttributeType.Int): value,
        },
      );
      var node = makeNode('1', '10');
      var revision = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              body: Column(
                children: [
                  TextButton(
                    onPressed: () => setState(() {
                      node = makeNode('1', '20');
                      revision++;
                    }),
                    child: const Text('update'),
                  ),
                  Expanded(
                    child: NodeDetailsPanel(
                      node: node,
                      revision: revision,
                      onClose: () {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '10',
      );
      await tester.tap(find.text('update'));
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '20',
      );
    },
  );

  test('painter draws parent edges and compares both input references', () {
    final root = MTGNode(id: '1');
    final child = MTGNode(id: '1.1', connexion: '+');
    root.addDescendant(child);
    final positions = {
      root.getInternalId(): const Offset(100, 100),
      child.getInternalId(): const Offset(100, 300),
    };
    final nodes = [root, child];
    final painter = TopologyPainter(nodes: nodes, positions: positions);
    final recorder = ui.PictureRecorder();
    painter.paint(ui.Canvas(recorder), const Size(500, 500));
    recorder.endRecording().dispose();

    expect(
      painter.shouldRepaint(
        TopologyPainter(nodes: nodes, positions: positions),
      ),
      isFalse,
    );
    expect(
      painter.shouldRepaint(
        TopologyPainter(nodes: [root], positions: positions),
      ),
      isTrue,
    );
    expect(
      painter.shouldRepaint(
        TopologyPainter(
          nodes: nodes,
          positions: {root.getInternalId(): Offset.zero},
        ),
      ),
      isTrue,
    );
  });

  test('painter skips nodes without a parent id or available positions', () {
    final rootWithoutId = MTGNode();
    final childWithoutParentId = MTGNode(id: 'child');
    rootWithoutId.addDescendant(childWithoutParentId);
    final root = MTGNode(id: 'root');
    final child = MTGNode(id: 'child');
    root.addDescendant(child, connexion: '');

    final recorder = ui.PictureRecorder();
    TopologyPainter(
      nodes: [rootWithoutId, childWithoutParentId, root, child],
      positions: {root.getInternalId(): Offset.zero},
    ).paint(ui.Canvas(recorder), const Size(200, 200));
    recorder.endRecording().dispose();
  });
}
