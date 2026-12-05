import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/database/app_database.dart';
import 'package:mtg_editor/features/parametres/screens/archive.dart';
import 'package:mtg_editor/features/parametres/screens/guide_utilisateur.dart';
import 'package:mtg_editor/features/parametres/screens/parametre.dart';
import 'package:mtg_editor/features/parametres/viewmodels/setting_view_model.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const pdfChannel = MethodChannel('syncfusion_flutter_pdfviewer');
  late AppDatabase database;

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    ArchiveApp.mapArchive.clear();
    database = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );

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

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pdfChannel, null);
    ArchiveApp.mapArchive.clear();
    await database.close();
  });

  Future<SettingViewModel> pumpSettings(WidgetTester tester) async {
    final viewModel = SettingViewModel();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: viewModel,
        child: MaterialApp(
          home: Scaffold(body: EcranSettings(database: database)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return viewModel;
  }

  testWidgets('affiche les options et bascule le Night Mode', (tester) async {
    final viewModel = await pumpSettings(tester);

    expect(find.text('Paramètres'), findsOneWidget);
    expect(find.text('Night Mode'), findsOneWidget);
    expect(find.text('Guide Utilisateur'), findsOneWidget);
    expect(find.text('Archive'), findsOneWidget);
    expect(viewModel.isDark, isFalse);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(viewModel.isDark, isTrue);
  });

  testWidgets('navigue vers Archive au clic sur Archive', (tester) async {
    await pumpSettings(tester);

    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();

    expect(find.byType(ArchiveApp), findsOneWidget);
  });

  testWidgets('navigue vers Guide Utilisateur au clic sur Guide Utilisateur', (
    tester,
  ) async {
    await pumpSettings(tester);

    await tester.tap(find.text('Guide Utilisateur'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.byWidgetPredicate((widget) => widget is GuideUtilisateurPage),
      findsOneWidget,
    );
  });
}
