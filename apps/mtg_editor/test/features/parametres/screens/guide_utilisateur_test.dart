import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/features/parametres/screens/guide_utilisateur.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

void main() {
  const pdfChannel = MethodChannel('syncfusion_flutter_pdfviewer');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pdfChannel, (call) async {
          switch (call.method) {
            case 'loadPdfFromFile':
            case 'initializePdfRenderer':
              return '1';
            case 'getPagesHeight':
              return <double>[842.0];
            case 'getPagesWidth':
              return <double>[595.0];
            default:
              return null;
          }
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pdfChannel, null);
  });

  testWidgets('affiche l\'AppBar et le SfPdfViewer pour le guide PDF', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: GuideUtilisateurPage()));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Visionneuse PDF'), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) => widget is SfPdfViewer),
      findsOneWidget,
    );
  });
}