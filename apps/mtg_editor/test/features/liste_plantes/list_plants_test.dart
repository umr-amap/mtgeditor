import 'package:backend_mtg/backend_mtg.dart';
import 'package:drift/drift.dart'; // pour DatabaseConnection
import 'package:drift/native.dart';
import 'package:network_image_mock/network_image_mock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/database/app_database.dart';
import 'package:mtg_editor/features/parametres/screens/archive.dart';
import 'package:mtg_editor/features/liste_plantes/screens/list_plantes_screen.dart';
import 'package:mtg_editor/features/parametres/screens/parametre.dart';
import 'package:mtg_editor/features/parametres/viewmodels/setting_view_model.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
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

  Future<void> pumpListPlantesScreen(WidgetTester tester) async {
    await mockNetworkImagesFor(() async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => SettingViewModel(),
          child: MaterialApp(home: ListPlantesScreen(database: database)),
        ),
      );
      await tester.pumpAndSettle();
    });
  }

  testWidgets('affiche un message quand la liste est vide', (tester) async {
    await pumpListPlantesScreen(tester);

    expect(find.text('Aucune plante trouvée'), findsOneWidget);
    expect(find.text('Plantes'), findsOneWidget);
    expect(find.text('Création'), findsOneWidget);
    expect(find.text('Paramètres'), findsOneWidget);
  });

  testWidgets('filtre les plantes par nom ou espèce', (tester) async {
    await database.saveOrganic(
      name: 'Ficus',
      species: 'Ficus elastica',
      mtgTree: MTGTree(),
    );
    await database.saveOrganic(
      name: 'Monstera',
      species: 'Monstera deliciosa',
      mtgTree: MTGTree(),
    );

    await pumpListPlantesScreen(tester);
    expect(find.text('Ficus'), findsOneWidget);
    expect(find.text('Monstera'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '  ELASTICA  ');
    await tester.pumpAndSettle();

    expect(find.text('Ficus'), findsOneWidget);
    expect(find.text('Monstera'), findsNothing);

    await tester.tap(find.byTooltip('Effacer la recherche'));
    await tester.pumpAndSettle();
    expect(find.text('Ficus'), findsOneWidget);
    expect(find.text('Monstera'), findsOneWidget);
  });

  testWidgets('navigue vers la création puis revient à la liste', (
    tester,
  ) async {
    await pumpListPlantesScreen(tester);

    await tester.tap(find.text('Création'));
    await tester.pumpAndSettle();
    expect(find.text('Templates'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Templates'), findsNothing);
  });

  testWidgets('ouvre les paramètres depuis la navigation inférieure', (
    tester,
  ) async {
    await pumpListPlantesScreen(tester);

    await tester.tap(find.text('Paramètres'));
    await tester.pumpAndSettle();
    expect(find.byType(EcranSettings), findsOneWidget);

    await tester.tap(find.text('Plantes'));
    await tester.pumpAndSettle();
    expect(find.text('Aucune plante trouvée'), findsOneWidget);
  });

  testWidgets('archive une plante supprimée par balayage', (tester) async {
    ArchiveApp.mapArchive.clear();
    await database.saveOrganic(
      name: 'Ficus',
      species: 'Ficus elastica',
      mtgTree: MTGTree(),
    );
    await pumpListPlantesScreen(tester);

    await tester.drag(find.byType(Dismissible), const Offset(-700, 0));
    await tester.pumpAndSettle();

    expect(find.text('Ficus'), findsNothing);
    expect(ArchiveApp.mapArchive.values.single.name, 'Ficus');
  });
}
