import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/database/app_database.dart';
import 'package:mtg_editor/features/parametres/screens/archive.dart';

void main() {
  late AppDatabase database;

  OrganicEntry sampleOrganic({int id = 1, String name = 'Olivier'}) {
    final now = DateTime(2026, 3, 15, 10, 0);
    return OrganicEntry(
      id: id,
      name: name,
      species: 'Olea europaea',
      nodeCount: 3,
      createdAt: now,
      updatedAt: now,
    );
  }

  setUp(() {
    ArchiveApp.mapArchive.clear();
    database = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
  });

  tearDown(() async {
    ArchiveApp.mapArchive.clear();
    await database.close();
  });

  Future<void> pumpArchive(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ArchiveApp(database: database)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('affiche la plante archivée avec la date formatée', (
      tester,
      ) async {
    ArchiveApp.mapArchive[DateTime(2026, 3, 15, 9, 5)] = sampleOrganic();

    await pumpArchive(tester);

    expect(find.text('15/03/2026 09:05'), findsOneWidget);
    expect(find.text('Olivier'), findsOneWidget);
    expect(find.text('RÉCUPÉRER'), findsOneWidget);
    expect(find.text('SUPPRIMER'), findsOneWidget);
  });

  testWidgets('RÉCUPÉRER restaure la plante en base et vide l\'archive', (
      tester,
      ) async {
    ArchiveApp.add(sampleOrganic(name: 'Ficus'));

    await pumpArchive(tester);
    await tester.tap(find.text('RÉCUPÉRER'));
    await tester.pumpAndSettle();

    expect(ArchiveApp.mapArchive, isEmpty);
    expect(find.text('Ficus'), findsNothing);

    final restored = await database.select(database.organics).get();
    expect(restored.map((e) => e.name), contains('Ficus'));
  });

  testWidgets('SUPPRIMER retire la plante de l\'archive sans la restaurer', (
      tester,
      ) async {
    ArchiveApp.add(sampleOrganic(name: 'Monstera'));

    await pumpArchive(tester);
    await tester.tap(find.text('SUPPRIMER'));
    await tester.pumpAndSettle();

    expect(ArchiveApp.mapArchive, isEmpty);
    expect(find.text('Monstera'), findsNothing);

    final plants = await database.select(database.organics).get();
    expect(plants, isEmpty);
  });
}