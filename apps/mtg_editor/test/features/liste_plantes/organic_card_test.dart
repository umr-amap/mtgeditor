import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/database/app_database.dart';
import 'package:mtg_editor/features/liste_plantes/widgets/organic_card.dart';
import 'package:network_image_mock/network_image_mock.dart';

void main() {
  Future<void> pumpOrganicCardWidget(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OrganicCard(
            organic: OrganicEntry(
              id: 1,
              name: 'Organic Test',
              nodeCount: 0,
              createdAt: DateTime(2026, 1, 1),
              updatedAt: DateTime(2026, 2, 2),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('affiche les informations d\'une plantes', (tester) async {
    await pumpOrganicCardWidget(tester);

    expect(find.text('Organic Test'), findsOneWidget);
    expect(find.text('0 nœuds'), findsOneWidget);
  });
}
