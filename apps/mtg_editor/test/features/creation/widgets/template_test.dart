import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/features/addon/notification_toast.dart';
import 'package:mtg_editor/features/creation/widgets/template.dart';
import 'package:network_image_mock/network_image_mock.dart';

void main() {
  Future<void> pumpTemplateView(
    WidgetTester tester, {
    required ValueChanged<String> onContinue,
  }) async {
    await mockNetworkImagesFor(() async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TemplateView(
              onContinue: onContinue,
              onImport: (_) async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    });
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
    expect(find.text('Plante 1'), findsOneWidget);
    expect(find.text('Importer MTG'), findsOneWidget);

    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    expect(
      find.text('Vous devez entrer l’échelle en premier.'),
      findsOneWidget,
    );
    expect(selectedScale, isNull);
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
