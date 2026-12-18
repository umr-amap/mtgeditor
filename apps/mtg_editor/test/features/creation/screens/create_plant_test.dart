import 'package:backend_mtg/backend_mtg.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/database/app_database.dart';
import 'package:mtg_editor/features/creation/screens/create_plant.dart';
import 'package:mtg_editor/features/creation/models/scale_definition.dart';
import 'package:mtg_editor/features/creation/widgets/propriete.dart';
import 'package:mtg_editor/features/creation/widgets/template.dart';
import 'package:mtg_editor/features/topologie/screens/topology_screen.dart';
import 'package:network_image_mock/network_image_mock.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> pumpTabBarScreen(
    WidgetTester tester, {
    VoidCallback? onBackToPlants,
  }) async {
    await mockNetworkImagesFor(() async {
      await tester.pumpWidget(
        MaterialApp(
          home: TabBarScreen(
            database: database,
            onBackToPlants: onBackToPlants,
          ),
        ),
      );
      await tester.pumpAndSettle();
    });
  }

  testWidgets(
    'affiche les 3 onglets et appelle onBackToPlants au clic sur fermer',
    (tester) async {
      var closed = false;
      await pumpTabBarScreen(tester, onBackToPlants: () => closed = true);

      expect(find.text('Templates'), findsOneWidget);
      expect(find.text('Propriétés'), findsOneWidget);
      expect(find.text('Topologie'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(closed, isTrue);
    },
  );

  testWidgets(
    'parcourt Templates -> Propriétés -> Topologie et enregistre la plante',
    (tester) async {
      var backedToPlants = false;
      await pumpTabBarScreen(
        tester,
        onBackToPlants: () => backedToPlants = true,
      );

      // Étape 1 : Templates -> sélection de l'échelle
      await tester.tap(find.byType(FormBuilderDropdown<String>));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Plante').last);
      await tester.pump(const Duration(milliseconds: 300));

      final templateContinue = find.descendant(
        of: find.byType(TemplateView),
        matching: find.text('Continuer'),
      );
      await tester.tap(templateContinue);
      await tester.pump(const Duration(milliseconds: 300));

      // Étape 2 : Propriétés -> saisie du nom
      final nameField = find.descendant(
        of: find.byType(ProprieteView),
        matching: find.widgetWithText(FormBuilderTextField, 'Nom'),
      );
      await tester.enterText(nameField, 'Monstera');

      final proprieteContinue = find.descendant(
        of: find.byType(ProprieteView),
        matching: find.text('Continuer'),
      );
      await tester.ensureVisible(proprieteContinue);
      await tester.tap(proprieteContinue);
      await tester.pump(const Duration(milliseconds: 300));

      // Étape 3 : Topologie -> enregistrement
      expect(find.text('Topologie MTG'), findsOneWidget);
      await tester.tap(find.text('Enregistrer la plante'));
      await tester.pump(const Duration(milliseconds: 300));

      final plants = await database.select(database.organics).get();
      expect(plants, hasLength(1));
      expect(plants.first.name, 'Monstera');
      expect(backedToPlants, isTrue);
    },
  );

  testWidgets(
    'la flèche retour revient à Templates depuis Propriétés puis quitte',
    (tester) async {
      var backedToPlants = false;
      await pumpTabBarScreen(
        tester,
        onBackToPlants: () => backedToPlants = true,
      );

      await tester.tap(find.byType(FormBuilderDropdown<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Axe').last);
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(TemplateView),
          matching: find.text('Continuer'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(backedToPlants, isFalse);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(backedToPlants, isTrue);
    },
  );

  testWidgets('applique les propriétés obligatoires d’une échelle-template', (
    tester,
  ) async {
    final templateId = await database.saveOrganic(
      name: 'Ficus template',
      mtgTree: MTGTree(),
    );
    final definitionId = await database.saveScaleDefinition(
      MtgScaleDefinition(
        templateId: templateId,
        name: 'Échelle métier',
        requiredProperties: const [
          ScalePropertyDefinition(
            name: 'Hauteur minimale',
            type: MTGAttributeType.Int,
          ),
        ],
        nodeTypes: const [],
      ),
    );
    await pumpTabBarScreen(tester);

    await tester.tap(find.text('Ficus template'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FormBuilderDropdown<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Échelle métier').last);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(TemplateView),
        matching: find.text('Continuer'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(FormBuilderTextField, 'Hauteur minimale *'),
      findsOneWidget,
    );
    await tester.enterText(
      find.widgetWithText(FormBuilderTextField, 'Nom'),
      'Nouveau ficus',
    );
    await tester.enterText(
      find.widgetWithText(FormBuilderTextField, 'Hauteur minimale *'),
      '25',
    );
    final continueButton = find.descendant(
      of: find.byType(ProprieteView),
      matching: find.text('Continuer'),
    );
    await tester.ensureVisible(continueButton);
    await tester.tap(continueButton);
    await tester.pumpAndSettle();

    final topology = tester.widget<TopologyScreen>(find.byType(TopologyScreen));
    expect(topology.scaleDefinition?.id, definitionId);
    await tester.tap(find.text('Enregistrer la plante'));
    await tester.pumpAndSettle();

    final organic = await (database.select(
      database.organics,
    )..where((row) => row.name.equals('Nouveau ficus'))).getSingle();
    final tree = await database.loadOrganicGraph(organic.id);
    expect(tree!.getRoot()!.getAttributes()!.values.single, 25);
  });

  testWidgets('gère les onglets accessibles et enregistre sans callback', (
    tester,
  ) async {
    await mockNetworkImagesFor(() async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => TabBarScreen(database: database),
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

      await tester.tap(find.text('Topologie'));
      await tester.pumpAndSettle();
      expect(find.text('Templates'), findsOneWidget);

      await tester.tap(find.byType(FormBuilderDropdown<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Phytomère').last);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(TemplateView),
          matching: find.text('Continuer'),
        ),
      );
      await tester.pumpAndSettle();

      final nameField = find.descendant(
        of: find.byType(ProprieteView),
        matching: find.widgetWithText(FormBuilderTextField, 'Nom'),
      );
      await tester.enterText(nameField, 'Orchidée');
      final continueButton = find.descendant(
        of: find.byType(ProprieteView),
        matching: find.text('Continuer'),
      );
      await tester.ensureVisible(continueButton);
      await tester.tap(continueButton);
      await tester.pumpAndSettle();
      expect(find.text('Topologie MTG'), findsOneWidget);

      await tester.tap(find.text('Enregistrer la plante'));
      await tester.pumpAndSettle();
      expect(find.text('ouvrir'), findsOneWidget);
    });
  });

  testWidgets('permet de revenir à un onglet déjà visité', (tester) async {
    var backedToPlants = false;
    await pumpTabBarScreen(tester, onBackToPlants: () => backedToPlants = true);
    await tester.tap(find.text('Topologie'));
    await tester.pumpAndSettle();
    expect(find.text('Templates'), findsOneWidget);

    await tester.tap(find.byType(FormBuilderDropdown<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Axe').last);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(TemplateView),
        matching: find.text('Continuer'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(ProprieteView),
        matching: find.widgetWithText(FormBuilderTextField, 'Nom'),
      ),
      'Bambou',
    );
    await tester.tap(
      find.descendant(
        of: find.byType(ProprieteView),
        matching: find.text('Continuer'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Propriétés'));
    await tester.pumpAndSettle();
    expect(find.text('Surface des feuilles'), findsOneWidget);
    final continueButton = find.descendant(
      of: find.byType(ProprieteView),
      matching: find.text('Continuer'),
    );
    await tester.ensureVisible(continueButton);
    await tester.tap(continueButton);
    await tester.pumpAndSettle();
    expect(find.text('Topologie MTG'), findsOneWidget);

    await tester.tap(find.text('Templates'));
    await tester.pumpAndSettle();
    expect(find.byType(FormBuilderDropdown<String>), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(backedToPlants, isTrue);
  });
}
