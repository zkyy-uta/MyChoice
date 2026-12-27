import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/supabase_config.dart';
import 'core/localization/language_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final isPasswordRecoveryRedirect =
      Uri.base.queryParameters['flow'] == 'reset-password';

  // Set preferred orientations (portrait only)
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // api supabase
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );

  // Language is stored per device for guests and per account when signed in.
  final languageController = LanguageController();
  await languageController.initialize(
    userId: Supabase.instance.client.auth.currentUser?.id,
  );

  runApp(
    MyChoiceApp(
      initialPasswordRecovery:
          isPasswordRecoveryRedirect &&
          Supabase.instance.client.auth.currentSession != null,
      languageController: languageController,
    ),
  );
}
