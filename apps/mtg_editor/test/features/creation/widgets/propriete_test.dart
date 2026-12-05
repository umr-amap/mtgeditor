import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter/services.dart';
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
      '   ',
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Nom attribut'), findsOneWidget);
    await tester.tap(find.text('ANNULER'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(addAttrBtn);
    await tester.tap(addAttrBtn);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Couleur',
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(FormBuilderTextField, 'Couleur'),
      findsOneWidget,
    );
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

      final locField = find.widgetWithText(
        FormBuilderTextField,
        'Localisation',
      );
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

  testWidgets('ignore les coordonnées incomplètes ou invalides', (
    tester,
  ) async {
    await mockNetworkImagesFor(() async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ProprieteView(onContinue: (_) {})),
        ),
      );
      await tester.pumpAndSettle();

      final locationField = find.widgetWithText(
        FormBuilderTextField,
        'Localisation',
      );
      await tester.ensureVisible(locationField);
      for (final value in [
        '',
        '43°36\'39"N',
        '91°00\'00"N, 3°00\'00"E',
        '43°60\'00"N, 3°00\'00"E',
        '43°00\'60"N, 3°00\'00"E',
        '43°00\'00"E, 3°00\'00"E',
        '90°00\'01"N, 180°00\'00"E',
        '-1°00\'00"S, 3°00\'00"E',
      ]) {
        await tester.enterText(locationField, value);
        await tester.pump(const Duration(milliseconds: 350));
      }

      await tester.enterText(locationField, '43°36\'39"S, 3°52\'38"O');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
    });

    final markerLayer = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
    final point = markerLayer.markers.first.point;
    expect(point.latitude, closeTo(-43.6108, 0.001));
    expect(point.longitude, closeTo(-3.8772, 0.001));
  });

  testWidgets(
    'handles cancelled gallery and camera picks and rejects invalid files',
    (tester) async {
      const channel = MethodChannel('plugins.flutter.io/image_picker');
      String? pickedPath;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async => pickedPath);
      addTearDown(() async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      await mockNetworkImagesFor(() async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: ProprieteView(onContinue: (_) {})),
          ),
        );
        await tester.pump(const Duration(milliseconds: 600));

        final galleryButton = find.widgetWithText(ElevatedButton, 'Ajouter');
        await tester.tap(galleryButton);
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text('Aucune image choisie'), findsOneWidget);

        pickedPath = r'C:\picked.txt';
        await tester.tap(galleryButton);
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text('Type de fichier incorrect'), findsOneWidget);
        await tester.tap(find.text('OK'));
        await tester.pump(const Duration(milliseconds: 600));

        pickedPath = null;
        await tester.ensureVisible(find.byIcon(Icons.photo_camera));
        await tester.tap(find.byIcon(Icons.photo_camera));
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text('Aucune image choisie'), findsOneWidget);
      });
    },
  );
}
