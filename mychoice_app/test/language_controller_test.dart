import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/core/localization/app_language.dart';
import 'package:mychoice_app/core/localization/language_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('language is saved on the device and stays after login or logout',
      () async {
    SharedPreferences.setMockInitialValues({});
    final controller = LanguageController();
    await controller.initialize();

    await controller.setLanguage(AppLanguage.indonesian);
    expect(controller.language, AppLanguage.indonesian);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(LanguageController.key), 'id');

    // Signing in does not change the language chosen on the Language page.
    await controller.updateUser('user-a');
    expect(controller.language, AppLanguage.indonesian);

    // Signing out keeps the same device-wide language for guest screens.
    await controller.updateUser(null);
    expect(controller.language, AppLanguage.indonesian);

    // A fresh start (for example after the app restarts) reads the same key.
    final restarted = LanguageController();
    await restarted.initialize();
    expect(restarted.language, AppLanguage.indonesian);
    await restarted.updateUser('user-b');
    expect(restarted.language, AppLanguage.indonesian);
  });

  test('reads the old per-scope key once after an update', () async {
    SharedPreferences.setMockInitialValues({
      LanguageController.accountKey('user-a'): 'id',
    });
    final controller = LanguageController();
    await controller.initialize(userId: 'user-a');
    expect(controller.language, AppLanguage.indonesian);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(LanguageController.key), 'id');
  });
}
