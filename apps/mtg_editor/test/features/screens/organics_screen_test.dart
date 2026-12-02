import 'package:backend_mtg/backend_mtg.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mtg_editor/database/app_database.dart';
import 'package:mtg_editor/screens/organics_screen.dart';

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

  Future<void> pumpOrganicsScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(home: OrganicsScreen(database: database)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('affiche un message quand la bibliothèque est vide', (
      tester,
      ) async {
    await pumpOrganicsScreen(tester);

    expect(find.text('Bibliothèque MTG'), findsOneWidget);
    expect(
      find.text('Aucune plante. Ajoute ta première plante.'),
      findsOneWidget,
    );
  });

  testWidgets('crée une nouvelle plante via la boîte de dialogue', (
      tester,
      ) async {
    await pumpOrganicsScreen(tester);

    await tester.tap(find.text('Nouvelle plante'));
    await tester.pumpAndSettle();

    // Validation nom vide
    await tester.tap(find.text('Créer'));
    await tester.pumpAndSettle();
    expect(find.text('Le nom est obligatoire.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Nom'),
      'Lavande',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Espèce'),
      'Lavandula angustifolia',
    );
    await tester.tap(find.text('Créer'));
    await tester.pumpAndSettle();

    expect(find.text('Lavande'), findsOneWidget);
    expect(find.text('Lavandula angustifolia • 0 nœuds'), findsOneWidget);
  });

  testWidgets('filtre, ouvre les détails et supprime une plante', (
      tester,
      ) async {
    final tree = MTGTree()..setRoot(MTGNode(id: 'P1'));
    await database.saveOrganic(
      name: 'Ficus',
      species: 'Ficus elastica',
      mtgTree: tree,
    );
    await database.saveOrganic(
      name: 'Monstera',
      species: 'Monstera deliciosa',
      mtgTree: MTGTree(),
    );

    await pumpOrganicsScreen(tester);

    // Filtre par recherche
    await tester.enterText(
      find.widgetWithText(TextField, 'Rechercher une plante'),
      'Ficus',
    );
    await tester.pumpAndSettle();
    final ficusTile = find.widgetWithText(ListTile, 'Ficus');
    expect(ficusTile, findsOneWidget);
    expect(find.text('Monstera'), findsNothing);

    // Ouvre OrganicDetailsScreen
    await tester.tap(ficusTile);
    await tester.pumpAndSettle();
    expect(find.byType(OrganicDetailsScreen), findsOneWidget);
    expect(find.text('Racine : P1'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    // Supprime la plante
    await tester.tap(find.byTooltip('Supprimer Ficus'));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer cette plante ?'), findsOneWidget);

    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'Ficus'), findsNothing);
  });
}