import 'package:backend_mtg/backend_mtg.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'mtg_tree_converter.dart';
import 'tables/organic_payloads.dart';
import 'tables/organics.dart';
import 'tables/scale_definitions.dart';
import '../features/creation/models/scale_definition.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Organics, OrganicPayloads, ScaleDefinitions])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, to) async {
      if (to >= 3) {
        final table = await customSelect(
          "SELECT name FROM sqlite_master "
          "WHERE type = 'table' AND name = 'scale_definitions'",
        ).get();
        if (table.isEmpty) {
          await migrator.createTable(scaleDefinitions);
        }
      }
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'mtg_plants_database',
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    );
  }

  Stream<List<OrganicEntry>> watchOrganics({String searchQuery = ''}) {
    final query = select(organics);
    final search = searchQuery.trim();
    if (search.isNotEmpty) {
      final pattern = '%$search%';
      query.where((row) => row.name.like(pattern) | row.species.like(pattern));
    }
    query.orderBy([(row) => OrderingTerm.desc(row.updatedAt)]);
    return query.watch();
  }

  Stream<List<MtgScaleDefinition>> watchScaleDefinitions({int? templateId}) {
    final query = select(scaleDefinitions)
      ..where(
        (row) => templateId == null
            ? row.templateId.isNull()
            : row.templateId.isNull() | row.templateId.equals(templateId),
      )
      ..orderBy([(row) => OrderingTerm.asc(row.id)]);
    return query.watch().map(
      (rows) => rows
          .map(
            (row) => MtgScaleDefinition.decode(
              encoded: row.definition,
              id: row.id,
              templateId: row.templateId,
            ),
          )
          .toList(),
    );
  }

  Future<int> saveScaleDefinition(MtgScaleDefinition definition) async {
    final name = definition.name.trim();
    if (name.isEmpty) {
      throw ArgumentError.value(
        definition.name,
        'name',
        'Scale name must not be empty.',
      );
    }
    if (definition.templateId != null) {
      final template =
          await (select(organics)
                ..where((row) => row.id.equals(definition.templateId!)))
              .getSingleOrNull();
      if (template == null) {
        throw StateError(
          'Cannot add a scale to missing template ${definition.templateId}.',
        );
      }
    }

    final normalized = MtgScaleDefinition(
      id: definition.id,
      templateId: definition.templateId,
      name: name,
      requiredProperties: definition.requiredProperties,
      nodeTypes: definition.nodeTypes,
    );
    if (normalized.id case final id?) {
      final updated =
          await (update(
            scaleDefinitions,
          )..where((row) => row.id.equals(id))).write(
            ScaleDefinitionsCompanion(
              templateId: Value(normalized.templateId),
              definition: Value(normalized.encode()),
            ),
          );
      if (updated == 0) {
        throw StateError('Cannot update missing scale definition with id $id.');
      }
      return id;
    }

    return into(scaleDefinitions).insert(
      ScaleDefinitionsCompanion.insert(
        templateId: Value(normalized.templateId),
        definition: normalized.encode(),
      ),
    );
  }

  Future<int> deleteScaleDefinition(int id) {
    return (delete(scaleDefinitions)..where((row) => row.id.equals(id))).go();
  }

  Future<MTGTree?> loadOrganicGraph(int organicId) async {
    final row =
        await (select(organicPayloads)
              ..where((payload) => payload.organicId.equals(organicId)))
            .getSingleOrNull();
    return row?.mtgData;
  }

  Future<int> saveOrganic({
    int? id,
    required String name,
    String? species,
    required MTGTree mtgTree,
  }) {
    final normalizedName = name.trim();
    if (normalizedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Name must not be empty.');
    }

    return transaction(() async {
      final now = DateTime.now();
      final calculatedNodes = MtgTreeCodec.countNodes(mtgTree);
      late final int organicId;

      if (id == null) {
        organicId = await into(organics).insert(
          OrganicsCompanion.insert(
            name: normalizedName,
            species: Value(_normalizeSpecies(species)),
            nodeCount: Value(calculatedNodes),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      } else {
        final updated =
            await (update(organics)..where((row) => row.id.equals(id))).write(
              OrganicsCompanion(
                name: Value(normalizedName),
                species: Value(_normalizeSpecies(species)),
                nodeCount: Value(calculatedNodes),
                updatedAt: Value(now),
              ),
            );
        if (updated == 0) {
          throw StateError('Cannot update missing MTG entry with id $id.');
        }
        organicId = id;
      }

      await into(organicPayloads).insertOnConflictUpdate(
        OrganicPayloadsCompanion.insert(
          organicId: Value(organicId),
          mtgData: mtgTree,
        ),
      );
      return organicId;
    });
  }

  Future<int> deleteOrganic(int id) {
    return (delete(organics)..where((row) => row.id.equals(id))).go();
  }

  Future<int> restoreOrganic(OrganicEntry organic) {
    return into(organics).insertOnConflictUpdate(organic.toCompanion(false));
  }

  static String? _normalizeSpecies(String? species) {
    final normalized = species?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }
}
