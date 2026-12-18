import 'dart:io';

import 'package:backend_mtg/backend_mtg.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mtg_editor/database/app_database.dart';
import 'package:mtg_editor/features/creation/models/scale_definition.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('saves searchable metadata and restores the MTG graph', () async {
    final scale = MTGScale(symbol: 'P', echelle: 1);
    final root = MTGNode(
      id: '1',
      scale: scale,
      attributes: {
        MTGAttribute(name: 'height', type: MTGAttributeType.double): 1.75,
        MTGAttribute(name: 'observedAt', type: MTGAttributeType.Date):
            DateTime.utc(2025, 3, 14),
      },
    );
    final child = MTGNode(
      id: '1.1',
      typeName: 'Feuille',
      scale: scale,
      connexion: '+',
    );
    root.addDescendant(child, connexion: '+');
    final tree = MTGTree(
      scales: [scale],
      root: root,
      nodes: {'1': root, '1.1': child},
      description: [
        MTGDescription(
          parents: [scale],
          enfants: [scale],
          operation: 'decomposition',
          limite: 2,
        ),
      ],
    );

    final id = await database.saveOrganic(
      name: 'Ficus',
      species: 'Ficus elastica',
      mtgTree: tree,
    );

    final entry = await database.watchOrganics(searchQuery: 'elastica').first;
    expect(entry, hasLength(1));
    expect(entry.single.id, id);
    expect(entry.single.nodeCount, 2);

    final restored = await database.loadOrganicGraph(id);
    expect(restored, isNotNull);
    expect(restored!.getRoot()!.getDescendants()!.single.getId(), '1.1');
    expect(restored.getRoot()!.getScale()!.getSymbol(), 'P');
    expect(
      restored.getRoot()!.getDescendants()!.single.getTypeName(),
      'Feuille',
    );
    expect(restored.getDescriptions()!.single.getOperation(), 'decomposition');
    expect(restored.getDescriptions()!.single.getLimite(), 2);
    expect(restored.getRoot()!.getAttributes()!.values, contains(1.75));
    expect(
      restored.getRoot()!.getAttributes()!.values,
      contains(DateTime.utc(2025, 3, 14)),
    );

    await database.saveOrganic(
      id: id,
      name: 'Ficus updated',
      species: 'Ficus elastica',
      mtgTree: tree,
    );
    final updated = await database.watchOrganics(searchQuery: 'updated').first;
    expect(updated.single.name, 'Ficus updated');
    expect(updated.single.nodeCount, 2);

    await database.deleteOrganic(id);
    expect(await database.loadOrganicGraph(id), isNull);
  });

  test('validates names and rejects updates for missing entries', () async {
    expect(
      () => database.saveOrganic(name: '  ', mtgTree: MTGTree()),
      throwsArgumentError,
    );
    await expectLater(
      database.saveOrganic(id: 404, name: 'Missing', mtgTree: MTGTree()),
      throwsStateError,
    );
  });

  test('normalizes empty species and can restore an archived entry', () async {
    final id = await database.saveOrganic(
      name: '  Rose  ',
      species: '   ',
      mtgTree: MTGTree(),
    );
    final entry = await (database.select(
      database.organics,
    )..where((row) => row.id.equals(id))).getSingle();

    expect(entry.name, 'Rose');
    expect(entry.species, isNull);

    await database.deleteOrganic(id);
    await database.restoreOrganic(entry);
    expect(await database.watchOrganics().first, hasLength(1));
  });

  test('scopes scale definitions globally or to a selected template', () async {
    final templateId = await database.saveOrganic(
      name: 'Ficus',
      mtgTree: MTGTree(),
    );
    final globalId = await database.saveScaleDefinition(
      const MtgScaleDefinition(
        name: 'Globale',
        requiredProperties: [],
        nodeTypes: [],
      ),
    );
    final templateScaleId = await database.saveScaleDefinition(
      MtgScaleDefinition(
        templateId: templateId,
        name: 'Spécifique',
        requiredProperties: const [
          ScalePropertyDefinition(name: 'Hauteur', type: MTGAttributeType.Int),
        ],
        nodeTypes: const [],
      ),
    );

    final global = await database.watchScaleDefinitions().first;
    final scoped = await database
        .watchScaleDefinitions(templateId: templateId)
        .first;
    expect(global.map((definition) => definition.id), [globalId]);
    expect(scoped.map((definition) => definition.id), [
      globalId,
      templateScaleId,
    ]);
    expect(scoped.last.requiredProperties.single.name, 'Hauteur');

    await database.deleteOrganic(templateId);
    expect(await database.watchScaleDefinitions().first, hasLength(1));
  });

  test(
    'updates and deletes a scale definition without changing its scope',
    () async {
      final templateId = await database.saveOrganic(
        name: 'Ficus',
        mtgTree: MTGTree(),
      );
      final id = await database.saveScaleDefinition(
        MtgScaleDefinition(
          templateId: templateId,
          name: 'Avant',
          requiredProperties: const [],
          nodeTypes: const [],
        ),
      );

      final updatedId = await database.saveScaleDefinition(
        MtgScaleDefinition(
          id: id,
          templateId: templateId,
          name: 'Après',
          requiredProperties: const [
            ScalePropertyDefinition(
              name: 'Hauteur',
              type: MTGAttributeType.Int,
            ),
          ],
          nodeTypes: const [],
        ),
      );
      final updated = await database
          .watchScaleDefinitions(templateId: templateId)
          .first;
      expect(updatedId, id);
      expect(updated.single.name, 'Après');
      expect(updated.single.templateId, templateId);
      expect(updated.single.requiredProperties.single.name, 'Hauteur');

      expect(await database.deleteScaleDefinition(id), 1);
      expect(
        await database.watchScaleDefinitions(templateId: templateId).first,
        isEmpty,
      );
    },
  );

  test(
    'upgrades a version 2 database without deleting existing data',
    () async {
      await database.close();
      final directory = await Directory.systemTemp.createTemp('mtg-migration-');
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/legacy.sqlite');
      final legacyDatabase = _VersionTwoDatabase(NativeDatabase(file));
      await legacyDatabase.saveOrganic(
        name: 'Ficus existant',
        mtgTree: MTGTree(),
      );
      await legacyDatabase.close();

      database = AppDatabase.forTesting(NativeDatabase(file));

      final existingPlants = await database.watchOrganics().first;
      expect(existingPlants.map((plant) => plant.name), ['Ficus existant']);

      final scaleId = await database.saveScaleDefinition(
        const MtgScaleDefinition(
          name: 'Nouvelle échelle',
          requiredProperties: [],
          nodeTypes: [],
        ),
      );
      final columns = await database
          .customSelect('PRAGMA table_info("scale_definitions")')
          .get();
      expect(
        columns.map((column) => column.read<String>('name')),
        containsAll(['id', 'template_id', 'definition']),
      );
      expect((await database.watchScaleDefinitions().first).single.id, scaleId);
    },
  );
}

class _VersionTwoDatabase extends AppDatabase {
  _VersionTwoDatabase(super.executor) : super.forTesting();

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createTable(organics);
      await migrator.createTable(organicPayloads);
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
