import 'package:flutter_test/flutter_test.dart';
import 'package:mtg_editor/features/parametres/repositories/setting_repository.dart';
import 'package:mtg_editor/features/parametres/viewmodels/setting_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'charge la valeur initiale depuis SharedPreferences et notifie',
    () async {
      SharedPreferences.setMockInitialValues({
        SettingRepository.THEME_KEY: true,
      });

      final viewModel = SettingViewModel();
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      expect(viewModel.isDark, isFalse);
      await viewModel.getSettings();

      expect(viewModel.isDark, isTrue);
      expect(notifications, greaterThanOrEqualTo(1));
    },
  );

  test(
    'modifier isDark notifie les écouteurs et persiste la préférence',
    () async {
      SharedPreferences.setMockInitialValues({});
      final viewModel = SettingViewModel();
      await viewModel.getSettings();

      var notifications = 0;
      viewModel.addListener(() => notifications++);

      viewModel.isDark = true;

      expect(viewModel.isDark, isTrue);
      expect(notifications, 1);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(SettingRepository.THEME_KEY), isTrue);
    },
  );
}
