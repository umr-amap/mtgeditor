import 'package:backend_mtg/backend_mtg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/features/topologie/screens/node_creation_screen.dart';
import 'package:mtg_editor/features/topologie/screens/node_modification_screen.dart';
import 'package:mtg_editor/features/creation/models/scale_definition.dart';

void main() {
  Future<T?> openScreen<T>(
    WidgetTester tester,
    Widget screen,
    ValueChanged<T?> onResult,
  ) async {
    tester.view.physicalSize = const Size(1200, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                final result = await Navigator.of(context)
                    .push<T>(MaterialPageRoute<T>(builder: (_) => screen));
                onResult(result);
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return null;
  }

  Future<void> chooseType(WidgetTester tester, String type) async {
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(type).last);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'creation validates ids, adds typed attributes and returns data',
    (tester) async {
      NodeCreationResult? result;
      await openScreen<NodeCreationResult>(
        tester,
        const NodeCreationScreen(parentId: '1', existingIds: {'1', '1.1'}),
        (value) => result = value,
      );

      final idField = find.byType(TextField).first;
      expect(find.text('Saisissez un identifiant.'), findsOneWidget);
      await tester.enterText(idField, ' 1.1 ');
      await tester.pump();
      expect(find.text('Cet identifiant existe déjà.'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Créer le nœud'),
            )
            .onPressed,
        isNull,
      );

      await tester.enterText(idField, ' 1.2 ');
      await tester.pump();

      await tester.enterText(find.byType(TextField).at(1), '   ');
      await tester.tap(find.text('Ajouter un attribut'));
      await tester.pump();
      expect(find.byType(TextField), findsNWidgets(2));

      final attributes = <String, MTGAttributeType>{
        'height': MTGAttributeType.Int,
        'species': MTGAttributeType.String,
        'diameter': MTGAttributeType.double,
        'observedAt': MTGAttributeType.Date,
        'alive': MTGAttributeType.Bool,
      };
      const typeLabels = ['Entier', 'String', 'Decimal', 'Date', 'Bool'];
      var index = 0;
      for (final entry in attributes.entries) {
        await chooseType(tester, typeLabels[index++]);
        await tester.enterText(find.byType(TextField).last, entry.key);
        if (index == 1) {
          await tester.testTextInput.receiveAction(TextInputAction.done);
        } else {
          await tester.tap(find.text('Ajouter un attribut'));
        }
        await tester.pump();
        expect(find.byType(TextField), findsNWidgets(index + 2));
      }

      final attributeValueFields = find.byType(TextField);
      for (var field = 1; field <= attributes.length; field++) {
        final expectedHint = [
          'Exemple : 10',
          'Exemple : Nouveau',
          'Exemple : 10.5',
          '01/01/2026',
          'True',
        ][field - 1];
        expect(
          tester
              .widget<TextField>(attributeValueFields.at(field))
              .decoration!
              .hintText,
          expectedHint,
        );
        await tester.enterText(attributeValueFields.at(field), ' value$field ');
      }

      await tester.tap(find.text('Ramifier +'));
      await tester.pump();
      await tester.tap(find.byTooltip('Supprimer l’attribut').first);
      await tester.pump();
      expect(find.byType(TextField), findsNWidgets(6));

      await tester.tap(find.text('Créer le nœud'));
      await tester.pumpAndSettle();
      expect(result, isNotNull);
      expect(result!.id, '1.2');
      expect(result!.connexion, '+');
      expect(result!.attributes, hasLength(4));
      expect(
        result!.attributes!.keys.map((attribute) => attribute.type),
        containsAll([
          MTGAttributeType.String,
          MTGAttributeType.double,
          MTGAttributeType.Date,
          MTGAttributeType.Bool,
        ]),
      );
    },
  );

  testWidgets('creation enforces the selected node type properties', (
    tester,
  ) async {
    NodeCreationResult? result;
    await openScreen<NodeCreationResult>(
      tester,
      const NodeCreationScreen(
        parentId: 'root',
        existingIds: {'root'},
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
      ),
      (value) => result = value,
    );

    await tester.enterText(find.byType(TextField).first, 'leaf');
    await tester.pump();
    await tester.tap(find.text('Créer le nœud'));
    await tester.pump();
    expect(result, isNull);
    expect(
      find.text('Renseignez toutes les propriétés obligatoires.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField).at(1), '8');
    await tester.tap(find.text('Créer le nœud'));
    await tester.pumpAndSettle();
    expect(result?.typeName, 'Feuille');
    expect(result?.attributes?.values.single, 8);
  });

  testWidgets('creation requires scale and node type properties on each node', (
    tester,
  ) async {
    NodeCreationResult? result;
    await openScreen<NodeCreationResult>(
      tester,
      const NodeCreationScreen(
        parentId: 'root',
        existingIds: {'root'},
        scaleProperties: [
          ScalePropertyDefinition(
            name: 'Hauteur',
            type: MTGAttributeType.double,
          ),
        ],
        nodeTypes: [
          ScaleNodeTypeDefinition(
            name: 'Feuille',
            requiredProperties: [
              ScalePropertyDefinition(
                name: 'Surface',
                type: MTGAttributeType.Int,
              ),
            ],
          ),
        ],
      ),
      (value) => result = value,
    );

    await tester.enterText(find.byType(TextField).first, 'leaf');
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Créer le nœud'),
          )
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.text('Créer le nœud'));
    await tester.pump();
    expect(result, isNull);
    expect(
      find.text('Renseignez toutes les propriétés obligatoires.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField).at(1), '1.25');
    await tester.enterText(find.byType(TextField).at(2), '8');
    await tester.tap(find.text('Créer le nœud'));
    await tester.pumpAndSettle();
    expect(result!.attributes, hasLength(2));
    expect(result!.attributes!.values, containsAll([1.25, 8]));
  });

  testWidgets(
    'modification keeps the existing id, edits attributes and saves',
    (tester) async {
      NodeModificationResult? result;
      final node = MTGNode(
        id: '1.1',
        connexion: '+',
        attributes: {
          MTGAttribute(name: 'height', type: MTGAttributeType.Int): 12,
          MTGAttribute(name: 'name', type: MTGAttributeType.String): 'Ficus',
          MTGAttribute(name: 'diameter', type: MTGAttributeType.double): 1.5,
          MTGAttribute(name: 'date', type: MTGAttributeType.Date): '2026-01-01',
          MTGAttribute(name: 'alive', type: MTGAttributeType.Bool): true,
          MTGAttribute(name: 'unknown', type: null): null,
          MTGAttribute(name: null, type: MTGAttributeType.String): 'ignored',
        },
      );
      await openScreen<NodeModificationResult>(
        tester,
        NodeModificationScreen(node: node, existingIds: {'1', '1.1'}),
        (value) => result = value,
      );

      expect(find.text('Modification du nœud 1.1'), findsOneWidget);
      expect(find.text('Exemple : 10'), findsOneWidget);
      expect(find.text('Exemple : Nouveau'), findsWidgets);
      expect(find.text('Exemple : 10.5'), findsOneWidget);
      expect(find.text('01/01/2026'), findsOneWidget);
      expect(find.text('True'), findsOneWidget);
      expect(find.textContaining('unknown'), findsOneWidget);

      final idField = find.byType(TextField).first;
      await tester.enterText(idField, '1');
      await tester.pump();
      expect(find.text('Cet identifiant existe déjà.'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(
                FilledButton,
                'Enregistrer les modifications',
              ),
            )
            .onPressed,
        isNull,
      );

      await tester.enterText(idField, ' 1.1 ');
      await tester.pump();
      expect(find.text('Cet identifiant existe déjà.'), findsNothing);
      await tester.enterText(find.byType(TextField).at(1), ' 13 ');
      await tester.tap(find.text('Prolonger <'));
      await tester.pump();
      await tester.tap(find.text('Ramifier +'));
      await tester.pump();

      await tester.enterText(find.byType(TextField).last, '   ');
      await tester.tap(find.text('Ajouter un attribut'));
      await tester.pump();
      expect(find.byType(TextField), findsNWidgets(9));

      await chooseType(tester, 'Decimal');
      await tester.enterText(find.byType(TextField).last, 'custom');
      await tester.tap(find.text('Ajouter un attribut'));
      await tester.pump();
      await tester.enterText(find.byType(TextField).at(8), ' value ');

      await chooseType(tester, 'Date');
      await tester.enterText(find.byType(TextField).last, 'dateAdded');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await chooseType(tester, 'Bool');
      await tester.enterText(find.byType(TextField).last, 'isNew');
      await tester.tap(find.text('Ajouter un attribut'));
      await tester.pump();

      await tester.tap(find.byTooltip('Supprimer l’attribut').at(6));
      await tester.pump();
      await tester.tap(find.text('Enregistrer les modifications'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.id, '1.1');
      expect(result!.connexion, '+');
      expect(
        result!.attributes.entries
            .singleWhere((entry) => entry.key.getName() == 'height')
            .value,
        '13',
      );
      expect(
        result!.attributes.keys.any(
          (attribute) => attribute.getName() == 'custom',
        ),
        isTrue,
      );
      expect(
        result!.attributes.keys.map((attribute) => attribute.type),
        containsAll([MTGAttributeType.Date, MTGAttributeType.Bool]),
      );
      expect(result!.attributes.values, isNot(contains('ignored')));
    },
  );

  testWidgets('modification accepts nodes without an attributes map', (
    tester,
  ) async {
    NodeModificationResult? result;
    await openScreen<NodeModificationResult>(
      tester,
      NodeModificationScreen(
        node: MTGNode(id: 'leaf'),
        existingIds: {'leaf'},
      ),
      (value) => result = value,
    );

    expect(find.text('Modification du nœud leaf'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    await tester.enterText(find.byType(TextField).last, 'fromKeyboard');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.text('fromKeyboard'), findsOneWidget);
    await tester.tap(find.text('Enregistrer les modifications'));
    await tester.pumpAndSettle();
    expect(result!.attributes, hasLength(1));
  });

  testWidgets('modification adds missing scale properties to the root node', (
    tester,
  ) async {
    NodeModificationResult? result;
    await openScreen<NodeModificationResult>(
      tester,
      NodeModificationScreen(
        node: MTGNode(id: 'root'),
        existingIds: {'root'},
        scaleProperties: const [
          ScalePropertyDefinition(name: 'Hauteur', type: MTGAttributeType.Int),
        ],
      ),
      (value) => result = value,
    );

    expect(find.text('Hauteur *'), findsOneWidget);
    await tester.tap(find.text('Enregistrer les modifications'));
    await tester.pump();
    expect(
      find.text('Renseignez toutes les propriétés obligatoires.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField).at(1), '12');
    await tester.tap(find.text('Enregistrer les modifications'));
    await tester.pumpAndSettle();
    expect(result!.attributes.values, contains(12));
  });
}
