import 'package:flutter/material.dart' hide Text;
import 'package:mychoice_app/core/localization/localized_text.dart';
import 'package:mychoice_app/core/localization/app_strings.dart';
import 'package:provider/provider.dart';

import '../../../core/localization/app_language.dart';
import '../../../core/localization/language_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/mobile_background.dart';
import '../../../core/widgets/page_app_bar.dart';

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  String? _selectedCode;
  bool _isSaving = false;

  LanguageController? _controller(BuildContext context) {
    try {
      return Provider.of<LanguageController?>(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  Future<void> _save(LanguageController? controller) async {
    final code = _selectedCode ?? 'en';
    final language = AppLanguage.fromCode(code);
    setState(() => _isSaving = true);
    await controller?.setLanguage(language);
    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppStrings.translate(
            'Language saved.',
            language,
          ),
        ),
        backgroundColor: AppColors.success80,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    LanguageController? watched;
    try {
      watched = Provider.of<LanguageController?>(context);
    } catch (_) {
      watched = null;
    }
    final current = watched?.language ?? AppLanguage.english;
    final selectedCode = _selectedCode ?? current.code;

    return MobileBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: PageAppBar(title: context.tr('Language')),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          children: [
            Text(
              context.tr('Select your language'),
              style: AppTypography.sectionInnerTitle,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.tr(
                'Choose the language used by the app on this device.',
              ),
              style: AppTypography.small.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            RadioGroup<String>(
              groupValue: selectedCode,
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedCode = value);
                }
              },
              child: Column(
                children: [
                  for (final language in AppLanguage.values)
                    Card(
                      color: Colors.white,
                      child: RadioListTile<String>(
                        key: Key('language-option-${language.code}'),
                        value: language.code,
                        title: Text(
                          language.label,
                          style: AppTypography.smallSemibold,
                        ),
                        activeColor: AppColors.primaryDark,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                key: const Key('language-save'),
                onPressed: _isSaving ? null : () => _save(_controller(context)),
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(context.tr('Save')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Entry point for the language screen from the guest area / login screen.
Future<void> openLanguageScreen(BuildContext context) {
  return Navigator.of(context).pushNamed('/language');
}
