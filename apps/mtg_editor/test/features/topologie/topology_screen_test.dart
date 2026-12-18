import 'package:backend_mtg/backend_mtg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/features/topologie/screens/topology_screen.dart';
import 'package:mtg_editor/features/topologie/widgets/node_widget.dart';
import 'package:mtg_editor/features/creation/models/scale_definition.dart';

void main() {
  testWidgets('adds, edits, deletes nodes and invokes save', (tester) async {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final root = MTGNode(
      id: '1',
      scale: MTGScale(symbol: 'P', echelle: 1),
    );
    final tree = MTGTree(root: root, nodes: {'1': root});
    var saved = false;
    await tester.pumpWidget(
      MaterialApp(
        home: TopologyScreen(tree: tree, onSave: () async => saved = true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Topologie MTG'), findsOneWidget);
    expect(find.text('Enregistrer la plante'), findsOneWidget);
    expect(find.text('Ajouter'), findsNothing);
    await tester.tap(find.byType(NodeWidget));
    await tester.pumpAndSettle();
    expect(find.text('Ajouter'), findsOneWidget);

    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    expect(find.text('Ajouter un nœud'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '1.1');
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      '1.1',
    );
    expect(find.text('Cet identifiant existe déjà.'), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Créer le nœud'),
          )
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Créer le nœud'));
    await tester.pumpAndSettle();
    expect(find.text('Ajouter un nœud'), findsNothing);
    expect(find.text('1.1'), findsWidgets);
    expect(find.text('Ajouter'), findsOneWidget);

    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    expect(find.text('Modifier un nœud'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '1.2');
    await tester.tap(find.text('Enregistrer les modifications'));
    await tester.pumpAndSettle();
    expect(find.text('1.2'), findsWidgets);

    await tester.tap(find.byTooltip('Supprimer le nœud sélectionné'));
    await tester.pumpAndSettle();
    expect(find.text('1.2'), findsNothing);
    expect(find.text('Ajouter'), findsNothing);

    await tester.tap(find.text('Enregistrer la plante'));
    await tester.pumpAndSettle();
    expect(saved, isTrue);
  });

  testWidgets('supports an empty tree and closing the details panel', (
    tester,
  ) async {
    final root = MTGNode(id: '1');
    await tester.pumpWidget(
      MaterialApp(
        home: TopologyScreen(tree: MTGTree(root: root)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(NodeWidget));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Désélectionner'), findsOneWidget);
    await tester.tap(find.byTooltip('Désélectionner'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Désélectionner'), findsNothing);

    await tester.pumpWidget(MaterialApp(home: TopologyScreen(tree: MTGTree())));
    await tester.pumpAndSettle();
    expect(find.text('Topologie MTG'), findsOneWidget);
    expect(find.text('Enregistrer la plante'), findsNothing);
  });

  testWidgets('applies the selected scale node type to topology nodes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final root = MTGNode(id: 'root');
    final tree = MTGTree(root: root, nodes: {'root': root});
    const definition = MtgScaleDefinition(
      name: 'Échelle personnalisée',
      requiredProperties: [],
      nodeTypes: [
        ScaleNodeTypeDefinition(
          name: 'Feuille',
          requiredProperties: [
            ScalePropertyDefinition(
              name: 'surface',
              type: MTGAttributeType.Int,
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: TopologyScreen(tree: tree, scaleDefinition: definition),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(NodeWidget));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();

    expect(find.text('Feuille'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'leaf');
    await tester.pump();
    await tester.enterText(find.byType(TextField).at(1), '14');
    await tester.tap(find.widgetWithText(FilledButton, 'Créer le nœud'));
    await tester.pumpAndSettle();

    final node = root.getDescendants()!.single;
    expect(node.getTypeName(), 'Feuille');
    expect(node.getAttributes()!.values.single, 14);
  });

  testWidgets('requires scale properties on the root before saving', (
    tester,
  ) async {
    final root = MTGNode(id: 'root');
    var saved = false;
    await tester.pumpWidget(
      MaterialApp(
        home: TopologyScreen(
          tree: MTGTree(root: root, nodes: {'root': root}),
          scaleDefinition: const MtgScaleDefinition(
            name: 'Échelle',
            requiredProperties: [
              ScalePropertyDefinition(
                name: 'Hauteur',
                type: MTGAttributeType.Int,
              ),
            ],
            nodeTypes: [],
          ),
          onSave: () async => saved = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Enregistrer la plante'));
    await tester.pumpAndSettle();

    expect(saved, isFalse);
    expect(
      find.textContaining('La propriété obligatoire « Hauteur »'),
      findsOneWidget,
    );
    expect(find.text('Modifier'), findsOneWidget);
  });

  testWidgets('reports duplicate ids introduced while editing is open', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final root = MTGNode(id: '1');
    final tree = MTGTree(root: root, nodes: {'1': root});
    await tester.pumpWidget(MaterialApp(home: TopologyScreen(tree: tree)));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(NodeWidget));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '1.1');
    await tester.pump();
    final firstDuplicate = MTGNode(id: '1.1');
    root.addDescendant(firstDuplicate);
    tree.getNodes()!['1.1'] = firstDuplicate;
    await tester.tap(find.text('Créer le nœud'));
    await tester.pumpAndSettle();
    expect(find.text('Cet identifiant existe déjà.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '1.2');
    await tester.pump();
    final secondDuplicate = MTGNode(id: '1.2');
    root.addDescendant(secondDuplicate);
    tree.getNodes()!['1.2'] = secondDuplicate;
    await tester.tap(find.text('Enregistrer les modifications'));
    await tester.pumpAndSettle();
    expect(find.text('Cet identifiant existe déjà.'), findsOneWidget);
  });

  testWidgets('lays out a root that appears after the screen is mounted', (
    tester,
  ) async {
    final tree = MTGTree();
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: Column(
              children: [
                TextButton(
                  onPressed: () =>
                      setState(() => tree.setRoot(MTGNode(id: 'late-root'))),
                  child: const Text('add root'),
                ),
                Expanded(child: TopologyScreen(tree: tree)),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('add root'));
    await tester.pumpAndSettle();
    expect(find.text('late-root'), findsOneWidget);
  });
}
