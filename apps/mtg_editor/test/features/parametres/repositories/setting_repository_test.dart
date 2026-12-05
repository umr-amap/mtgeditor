import 'package:flutter_test/flutter_test.dart';
import 'package:mtg_editor/features/parametres/repositories/setting_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SettingRepository repository;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repository = SettingRepository();
  });

  test('getSettings retourne false par défaut', () async {
    expect(await repository.getSettings(), isFalse);
  });

  test('saveSettings enregistre et restitue la valeur du thème', () async {
    await repository.saveSettings(true);
    expect(await repository.getSettings(), isTrue);

    await repository.saveSettings(false);
    expect(await repository.getSettings(), isFalse);
  });
}
