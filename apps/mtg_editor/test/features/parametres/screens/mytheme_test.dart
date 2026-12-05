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

  test('résout les couleurs sélectionnées et non sélectionnées des thèmes', () {
    final light = MyTheme.light();
    expect(light.switchTheme.thumbColor!.resolve({}), MyTheme.lightSwitchGrey);
    expect(
      light.switchTheme.thumbColor!.resolve({WidgetState.selected}),
      Colors.white,
    );
    expect(light.switchTheme.trackColor!.resolve({}), const Color(0xFFE6E0E9));
    expect(
      light.switchTheme.trackColor!.resolve({WidgetState.selected}),
      MyTheme.darkBackground,
    );
    expect(
      light.switchTheme.trackOutlineColor!.resolve({}),
      MyTheme.lightSwitchGrey,
    );
    expect(
      light.switchTheme.trackOutlineColor!.resolve({WidgetState.selected}),
      Colors.transparent,
    );

    final dark = MyTheme.dark();
    expect(dark.switchTheme.thumbColor!.resolve({}), const Color(0xFF938F99));
    expect(
      dark.switchTheme.thumbColor!.resolve({WidgetState.selected}),
      Colors.white,
    );
    expect(dark.switchTheme.trackColor!.resolve({}), MyTheme.darkSurface);
    expect(
      dark.switchTheme.trackColor!.resolve({WidgetState.selected}),
      MyTheme.darkBackground,
    );
    expect(
      dark.switchTheme.trackOutlineColor!.resolve({}),
      const Color(0xFF938F99),
    );
    expect(
      dark.switchTheme.trackOutlineColor!.resolve({WidgetState.selected}),
      MyTheme.darkBorder,
    );
  });
}
