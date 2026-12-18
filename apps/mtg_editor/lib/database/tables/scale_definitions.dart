import 'package:drift/drift.dart';

import 'organics.dart';

class ScaleDefinitions extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get templateId => integer().nullable().references(
    Organics,
    #id,
    onDelete: KeyAction.cascade,
  )();

  TextColumn get definition => text()();
}
