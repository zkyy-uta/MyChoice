import 'package:flutter/widgets.dart';

/// Language of the app UI. Each value keeps the English name so the option is
/// easy to find in the language list.
enum AppLanguage {
  english('en', 'English'),
  indonesian('id', 'Bahasa Indonesia');

  const AppLanguage(this.code, this.label);

  final String code;
  final String label;

  static AppLanguage fromCode(String? code) =>
      code == 'id' ? AppLanguage.indonesian : AppLanguage.english;
}

/// Makes the selected language available to every widget. Widgets that call
/// [AppStrings] through `context.tr(...)` rebuild when the language changes.
class AppLanguageScope extends InheritedWidget {
  const AppLanguageScope({
    super.key,
    required this.language,
    required super.child,
  });

  final AppLanguage language;

  static AppLanguage of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppLanguageScope>()?.language ??
      AppLanguage.english;

  static AppLanguage read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppLanguageScope>()?.language ??
      AppLanguage.english;

  @override
  bool updateShouldNotify(AppLanguageScope oldWidget) =>
      oldWidget.language != language;
}
