import 'package:drift/drift.dart';

import '../organic_data_converter.dart';
import 'organics.dart';
import '../mtg_tree_converter.dart';

class OrganicPayloads extends Table {
  IntColumn get organicId =>
      integer().references(Organics, #id, onDelete: KeyAction.cascade)();

  TextColumn get mtgData => text().map(const MtgTreeConverter())();

  TextColumn get organicData =>
      text().map(const OrganicDataConverter()).nullable()();

  @override
  Set<Column<Object>> get primaryKey => {organicId};
}
