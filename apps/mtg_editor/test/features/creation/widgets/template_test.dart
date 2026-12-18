import 'package:backend_mtg/backend_mtg.dart';
import 'package:drift/native.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/database/app_database.dart';
import 'package:mtg_editor/features/addon/notification_toast.dart';
import 'package:mtg_editor/features/creation/models/scale_definition.dart';
import 'package:mtg_editor/features/creation/widgets/template.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> pumpTemplateView(
    WidgetTester tester, {
    required ValueChanged<String> onContinue,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TemplateView(
            database: database,
            onContinue: onContinue,
            onImport: (_) async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('affiche le formulaire et exige la sélection d\'une échelle', (
    tester,
  ) async {
    String? selectedScale;
    await pumpTemplateView(
      tester,
      onContinue: (scale) => selectedScale = scale,
    );

    expect(find.text('Échelle de la plante'), findsOneWidget);
    expect(find.text('Templates disponibles'), findsOneWidget);
    expect(find.text('Plante 1'), findsNothing);
    expect(find.text('Importer MTG'), findsOneWidget);

    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    expect(
      find.text('Vous devez entrer l’échelle en premier.'),
      findsOneWidget,
    );
    expect(selectedScale, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('synchronise les templates avec les plantes enregistrées', (
    tester,
  ) async {
    await pumpTemplateView(tester, onContinue: (_) {});
    expect(
      find.text(
        'Aucune plante enregistrée. Les échelles globales restent disponibles.',
      ),
      findsOneWidget,
    );
    await database.saveOrganic(name: 'Template ficus', mtgTree: MTGTree());
    await tester.pumpAndSettle();
    expect(find.text('Template ficus'), findsOneWidget);
    expect(find.text('0 nœuds'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('limite les échelles de template au template sélectionné', (
    tester,
  ) async {
    final templateId = await database.saveOrganic(
      name: 'Ficus',
      mtgTree: MTGTree(),
    );
    await database.saveScaleDefinition(
      const MtgScaleDefinition(
        name: 'Globale',
        requiredProperties: [],
        nodeTypes: [],
      ),
    );
    final specificId = await database.saveScaleDefinition(
      MtgScaleDefinition(
        templateId: templateId,
        name: 'Ficus seulement',
        requiredProperties: const [],
        nodeTypes: const [],
      ),
    );
    String? continuedScale;
    MtgScaleDefinition? selectedDefinition;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TemplateView(
            database: database,
            onContinue: (value) => continuedScale = value,
            onScaleDefinitionChanged: (value) => selectedDefinition = value,
            onImport: (_) async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FormBuilderDropdown<String>));
    await tester.pumpAndSettle();
    expect(find.text('Globale'), findsWidgets);
    expect(find.text('Ficus seulement'), findsNothing);
    await tester.tap(find.text('Globale').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ficus'));
    await tester.pumpAndSettle();
    expect(find.text('Ajouter une échelle à Ficus'), findsOneWidget);
    await tester.tap(find.byType(FormBuilderDropdown<String>));
    await tester.pumpAndSettle();
    expect(find.text('Globale'), findsWidgets);
    expect(find.text('Ficus seulement'), findsOneWidget);
    await tester.tap(find.text('Ficus seulement').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    expect(continuedScale, 'Ficus seulement');
    expect(selectedDefinition?.id, specificId);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('appelle onContinue avec l\'échelle choisie', (tester) async {
    String? selectedScale;
    await pumpTemplateView(
      tester,
      onContinue: (scale) => selectedScale = scale,
    );

    await tester.tap(find.byType(FormBuilderDropdown<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Phytomère').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    expect(selectedScale, 'Phytomère');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('affiche immédiatement la nouvelle notification', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                ElevatedButton(
                  onPressed: () => NotificationToast.show(
                    context,
                    isSuccess: true,
                    message: 'Import terminé',
                  ),
                  child: const Text('Afficher le succès'),
                ),
                ElevatedButton(
                  onPressed: () => NotificationToast.show(
                    context,
                    isSuccess: false,
                    message: 'Fichier MTG invalide',
                  ),
                  child: const Text('Afficher l’erreur'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Afficher le succès'));
    await tester.pump();
    expect(find.text('Import terminé'), findsOneWidget);

    await tester.tap(find.text('Afficher l’erreur'));
    await tester.pump();

    expect(find.text('Fichier MTG invalide'), findsOneWidget);
    expect(find.text('Import terminé'), findsNothing);
    expect(
      tester.widget<SnackBar>(find.byType(SnackBar)).behavior,
      SnackBarBehavior.floating,
    );
  });
}
