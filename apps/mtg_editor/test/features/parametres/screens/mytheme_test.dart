import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/features/parametres/screens/mytheme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('MyTheme.light retourne un thème clair Material 3 cohérent', () {
    final theme = MyTheme.light();

    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.light);
    expect(theme.scaffoldBackgroundColor, MyTheme.lightBackground);
    expect(theme.colorScheme.primary, MyTheme.lightOnSurface);
    expect(theme.cardTheme.color, MyTheme.lightSurface);
  });

  test('MyTheme.dark retourne un thème sombre Material 3 cohérent', () {
    final theme = MyTheme.dark();

    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, MyTheme.darkBackground);
    expect(theme.colorScheme.primary, Colors.white);
    expect(theme.cardTheme.color, MyTheme.darkSurface);
  });
}