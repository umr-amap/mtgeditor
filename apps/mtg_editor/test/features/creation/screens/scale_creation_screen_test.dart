import 'package:backend_mtg/backend_mtg.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/database/app_database.dart';
import 'package:mtg_editor/features/creation/models/scale_definition.dart';
import 'package:mtg_editor/features/creation/screens/scale_creation_screen.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  testWidgets('creates a scale with required scale and node properties', (
    tester,
  ) async {
    final templateId = await database.saveOrganic(
      name: 'Ficus',
      mtgTree: MTGTree(),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<int>(
                MaterialPageRoute<int>(
                  builder: (_) => ScaleCreationScreen(
                    database: database,
                    templateId: templateId,
                    templateName: 'Ficus',
                  ),
                ),
              ),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Nom de l’échelle'),
      'Échelle de test',
    );
    await tester.tap(find.text('Ajouter propriété d’échelle'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nom de la propriété'),
      'Hauteur',
    );

    await tester.tap(find.text('Types de nœuds'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter type de nœud'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nom du type de nœud'),
      'Feuille',
    );
    await tester.tap(find.text('Ajouter propriété de nœud'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nom de la propriété').last,
      'Surface',
    );

    final saveButton = find.widgetWithText(FilledButton, 'Ajouter une échelle');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    final rows = await database.select(database.scaleDefinitions).get();
    expect(rows, hasLength(1));
    final definition = MtgScaleDefinition.decode(
      encoded: rows.single.definition,
      id: rows.single.id,
      templateId: rows.single.templateId,
    );
    expect(definition.name, 'Échelle de test');
    expect(definition.requiredProperties.single.name, 'Hauteur');
    expect(definition.nodeTypes.single.name, 'Feuille');
    expect(
      definition.nodeTypes.single.requiredProperties.single.name,
      'Surface',
    );
  });

  testWidgets('edits an existing scale definition', (tester) async {
    final templateId = await database.saveOrganic(
      name: 'Ficus',
      mtgTree: MTGTree(),
    );
    final id = await database.saveScaleDefinition(
      MtgScaleDefinition(
        templateId: templateId,
        name: 'Échelle initiale',
        requiredProperties: const [
          ScalePropertyDefinition(name: 'Hauteur', type: MTGAttributeType.Int),
        ],
        nodeTypes: const [],
      ),
    );
    final row = await (database.select(
      database.scaleDefinitions,
    )..where((scale) => scale.id.equals(id))).getSingle();
    final definition = MtgScaleDefinition.decode(
      encoded: row.definition,
      id: row.id,
      templateId: row.templateId,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<int>(
                MaterialPageRoute<int>(
                  builder: (_) => ScaleCreationScreen(
                    database: database,
                    definition: definition,
                    templateName: 'Ficus',
                  ),
                ),
              ),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();

    expect(find.text('Modifier l’échelle'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.widgetWithText(TextField, 'Nom de l’échelle'))
          .controller!
          .text,
      'Échelle initiale',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Nom de l’échelle'),
      'Échelle modifiée',
    );
    await tester.tap(find.text('Enregistrer les modifications'));
    await tester.pumpAndSettle();

    final updatedRow = await (database.select(
      database.scaleDefinitions,
    )..where((scale) => scale.id.equals(id))).getSingle();
    final updated = MtgScaleDefinition.decode(
      encoded: updatedRow.definition,
      id: updatedRow.id,
      templateId: updatedRow.templateId,
    );
    expect(updated.id, id);
    expect(updated.name, 'Échelle modifiée');
    expect(updated.templateId, templateId);
  });
}
