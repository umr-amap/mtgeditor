import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/features/creation/widgets/propriete.dart';
import 'package:network_image_mock/network_image_mock.dart';

void main() {
  Future<void> pumpProprieteView(
      WidgetTester tester, {
        required ValueChanged<String> onContinue,
      }) async {
    await mockNetworkImagesFor(() async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ProprieteView(onContinue: onContinue)),
        ),
      );
      await tester.pumpAndSettle();
    });
  }

  testWidgets('affiche les champs initiaux et exige un nom non vide', (
      tester,
      ) async {
    String? submittedName;
    await pumpProprieteView(tester, onContinue: (name) => submittedName = name);

    expect(find.text('Nom'), findsOneWidget);
    expect(find.text('Hauteur'), findsOneWidget);
    expect(find.text('Diamètre'), findsOneWidget);
    expect(find.text('Surface des feuilles'), findsOneWidget);
    expect(find.text('Aucune image choisie'), findsOneWidget);

    final continueBtn = find.text('Continuer');
    await tester.ensureVisible(continueBtn);
    await tester.tap(continueBtn);
    await tester.pumpAndSettle();

    expect(find.text('Le nom est obligatoire.'), findsOneWidget);
    expect(submittedName, isNull);
  });

  testWidgets('soumet le nom nettoyé quand le formulaire est valide', (
      tester,
      ) async {
    String? submittedName;
    await pumpProprieteView(tester, onContinue: (name) => submittedName = name);

    await tester.enterText(
      find.widgetWithText(FormBuilderTextField, 'Nom'),
      '  Ficus  ',
    );

    final continueBtn = find.text('Continuer');
    await tester.ensureVisible(continueBtn);
    await tester.tap(continueBtn);
    await tester.pumpAndSettle();

    expect(submittedName, 'Ficus');
  });

  testWidgets('ajoute un attribut personnalisé via la boîte de dialogue', (
      tester,
      ) async {
    await pumpProprieteView(tester, onContinue: (_) {});

    final addAttrBtn = find.text('Ajouter un attribut');
    await tester.ensureVisible(addAttrBtn);
    await tester.tap(addAttrBtn);
    await tester.pumpAndSettle();

    expect(find.text('Nom attribut'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Couleur',
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FormBuilderTextField, 'Couleur'), findsOneWidget);
  });

  testWidgets('met à jour la carte après saisie de coordonnées DMS valides', (
      tester,
      ) async {
    await mockNetworkImagesFor(() async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ProprieteView(onContinue: (_) {})),
        ),
      );
      await tester.pumpAndSettle();

      final locField = find.widgetWithText(FormBuilderTextField, 'Localisation');
      await tester.ensureVisible(locField);
      await tester.enterText(locField, '43°36\'39"N, 3°52\'38"E');

      // Attend la fin du Timer de debounce (300 ms) et de l'animation de carte (450 ms)
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
    });

    final markerLayer = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
    final point = markerLayer.markers.first.point;
    expect(point.latitude, closeTo(43.6108, 0.001));
    expect(point.longitude, closeTo(3.8772, 0.001));
  });
}