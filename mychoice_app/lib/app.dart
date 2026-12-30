import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:mychoice_app/core/localization/localized_text.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import 'core/localization/app_language.dart';
import 'core/localization/language_controller.dart';
import 'core/routes/app_routes.dart';
import 'core/routes/app_routes_navigator.dart';
import 'core/theme/app_theme.dart';
import 'features/guided_tour/guided_tour_controller.dart';
import 'features/guided_tour/guided_tour_overlay.dart';
import 'features/guided_tour/guided_tour_status_repository.dart';
import 'features/auth/data/repositories/supabase_auth_repository.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/decision_history/data/repositories/supabase_decision_history_repository.dart';
import 'features/decision_history/domain/repositories/decision_history_repository.dart';
import 'features/decision_history/presentation/providers/decision_history_provider.dart';
import 'features/alternative_management/data/repositories/supabase_personal_alternative_repository.dart';
import 'features/alternative_management/domain/repositories/personal_alternative_repository.dart';
import 'features/criteria_selection/data/repositories/supabase_personal_criteria_repository.dart';
import 'features/criteria_selection/domain/repositories/personal_criteria_repository.dart';
import 'features/admin_catalog/data/repositories/supabase_admin_catalog_repository.dart';
import 'features/admin_catalog/domain/repositories/admin_catalog_repository.dart';
import 'features/admin_user_management/data/repositories/supabase_admin_user_repository.dart';
import 'features/admin_user_management/domain/repositories/admin_user_repository.dart';
import 'features/admin_user_management/presentation/providers/admin_user_provider.dart';
import 'features/admin_analytics/data/repositories/supabase_admin_analytics_repository.dart';
import 'features/admin_analytics/domain/repositories/admin_analytics_repository.dart';
import 'features/admin_analytics/presentation/providers/admin_analytics_provider.dart';
import 'features/keputusan/data/repositories/supabase_keputusan_repository.dart';
import 'features/keputusan/domain/repositories/keputusan_repository.dart';
import 'features/keputusan/presentation/providers/keputusan_provider.dart';
import 'features/user_profile/data/repositories/supabase_user_profile_repository.dart';
import 'features/user_profile/domain/repositories/user_profile_repository.dart';
import 'features/user_profile/presentation/providers/user_profile_provider.dart';
import 'features/category_selection/data/datasources/category_datasource.dart';
import 'features/category_selection/data/repositories/category_repository_impl.dart';
import 'features/category_selection/presentation/providers/category_provider.dart';
import 'features/katalog/data/repositories/supabase_katalog_repository.dart';
import 'features/katalog/domain/repositories/katalog_repository.dart';
import 'features/katalog/presentation/providers/katalog_provider.dart';
import 'features/comparison/presentation/providers/comparison_provider.dart';
import 'features/decision_engine/data/datasources/saw_backend_client.dart';
import 'features/decision_engine/data/repositories/decision_engine_repository_impl.dart';
import 'features/decision_engine/data/repositories/supabase_decision_explanation_template_repository.dart';
import 'features/decision_engine/domain/repositories/decision_explanation_template_repository.dart';
import 'features/decision_engine/domain/usecases/calculate_saw_usecase.dart';
import 'features/decision_engine/presentation/providers/result_provider.dart';
import 'features/priority_setting/domain/usecases/auto_balance_usecase.dart';
import 'features/what_if_simulation/data/repositories/supabase_what_if_usage_repository.dart';
import 'features/what_if_simulation/domain/repositories/what_if_usage_repository.dart';
import 'features/what_if_simulation/domain/usecases/recalculate_simulation_usecase.dart';
import 'features/what_if_simulation/presentation/providers/simulation_provider.dart';
import 'features/dashboard/data/repositories/supabase_dashboard_repository.dart';
import 'features/dashboard/domain/repositories/dashboard_repository.dart';
import 'features/dashboard/presentation/providers/dashboard_provider.dart';

final GlobalKey<ScaffoldMessengerState> appScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// MyChoice App
/// Main application widget with routing and theme configuration
class MyChoiceApp extends StatefulWidget {
  const MyChoiceApp({
    super.key,
    this.initialPasswordRecovery = false,
    this.languageController,
  });

  final bool initialPasswordRecovery;
  final LanguageController? languageController;

  @override
  State<MyChoiceApp> createState() => _MyChoiceAppState();
}

class _MyChoiceAppState extends State<MyChoiceApp> {
  late final StreamSubscription<supabase.AuthState> _authSubscription;
  late final LanguageController _languageController =
      widget.languageController ?? LanguageController();
  AuthProvider? _authProvider;

  @override
  void initState() {
    super.initState();
    _authSubscription = supabase.Supabase.instance.client.auth.onAuthStateChange
        .listen(
          (authState) {
            // Switch the language scope: account key when signed in, guest
            // device key when signed out.
            unawaited(
              _languageController.updateUser(authState.session?.user.id),
            );
            if (authState.event == supabase.AuthChangeEvent.passwordRecovery) {
              if (_authProvider?.isPasswordResetCodeVerified == true) {
                return;
              }
              appNavigatorKey.currentState?.pushNamedAndRemoveUntil(
                '/reset-password',
                (route) => false,
              );
            } else if (authState.event == supabase.AuthChangeEvent.signedIn) {
              final auth = _authProvider;
              if (auth == null) return;
              if (auth.isGoogleSignInPending) {
                unawaited(_completeGoogleSignIn(auth));
              }
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            _authProvider?.failGoogleSignIn(error);
          },
        );
  }

  Future<void> _completeGoogleSignIn(AuthProvider auth) async {
    await auth.completeGoogleSignIn();
    if (!auth.isAuthenticated) {
      if (auth.error != null) {
        appScaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(content: Text(auth.error!)),
        );
      }
      return;
    }

    final destination = auth.user!.isAdmin ? '/admin' : '/dashboard';
    appNavigatorKey.currentState?.pushNamedAndRemoveUntil(
      destination,
      (route) => false,
    );
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Auth Provider
        Provider<AuthRepository>(
          create: (_) =>
              SupabaseAuthRepository(supabase.Supabase.instance.client),
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (context) =>
              AuthProvider(repository: context.read<AuthRepository>()),
        ),
        // Category Provider
        Provider<MockCategoryDataSource>(
          create: (_) => MockCategoryDataSource(),
        ),
        ChangeNotifierProvider<CategoryProvider>(
          create: (context) => CategoryProvider(
            repository: CategoryRepositoryImpl(
              dataSource: context.read<MockCategoryDataSource>(),
            ),
          ),
        ),
        // Decision History Provider
        Provider<DecisionHistoryRepository>(
          create: (_) => SupabaseDecisionHistoryRepository(
            supabase.Supabase.instance.client,
          ),
        ),
        ChangeNotifierProvider<DecisionHistoryProvider>(
          create: (context) => DecisionHistoryProvider(
            repository: context.read<DecisionHistoryRepository>(),
          ),
        ),
        // Keputusan Provider
        Provider<KeputusanRepository>(
          create: (_) =>
              SupabaseKeputusanRepository(supabase.Supabase.instance.client),
        ),
        ChangeNotifierProvider<KeputusanProvider>(
          create: (context) => KeputusanProvider(
            repository: context.read<KeputusanRepository>(),
          ),
        ),
        // User Profile Provider
        Provider<UserProfileRepository>(
          create: (_) =>
              SupabaseUserProfileRepository(supabase.Supabase.instance.client),
        ),
        ChangeNotifierProvider<UserProfileProvider>(
          create: (context) => UserProfileProvider(
            repository: context.read<UserProfileRepository>(),
          ),
        ),
        // Katalog Provider
        Provider<PersonalAlternativeRepository>(
          create: (_) => SupabasePersonalAlternativeRepository(
            supabase.Supabase.instance.client,
          ),
        ),
        Provider<PersonalCriteriaRepository>(
          create: (_) => SupabasePersonalCriteriaRepository(
            supabase.Supabase.instance.client,
          ),
        ),
        Provider<AdminCatalogRepository>(
          create: (_) =>
              SupabaseAdminCatalogRepository(supabase.Supabase.instance.client),
        ),
        Provider<AdminUserRepository>(
          create: (_) =>
              SupabaseAdminUserRepository(supabase.Supabase.instance.client),
        ),
        ChangeNotifierProvider<AdminUserProvider>(
          create: (context) =>
              AdminUserProvider(context.read<AdminUserRepository>()),
        ),
        Provider<AdminAnalyticsRepository>(
          create: (_) => SupabaseAdminAnalyticsRepository(
            supabase.Supabase.instance.client,
          ),
        ),
        ChangeNotifierProvider<AdminAnalyticsProvider>(
          create: (context) =>
              AdminAnalyticsProvider(context.read<AdminAnalyticsRepository>()),
        ),
        Provider<KatalogRepository>(
          create: (_) =>
              SupabaseKatalogRepository(supabase.Supabase.instance.client),
        ),
        ChangeNotifierProvider<KatalogProvider>(
          create: (context) =>
              KatalogProvider(context.read<KatalogRepository>()),
        ),
        // Decision Engine Provider
        Provider<DecisionExplanationTemplateRepository>(
          create: (_) => SupabaseDecisionExplanationTemplateRepository(
            supabase.Supabase.instance.client,
          ),
        ),
        Provider<DecisionEngineRepositoryImpl>(
          create: (_) => DecisionEngineRepositoryImpl(
            backendClient: SawBackendClient(supabase.Supabase.instance.client),
          ),
        ),
        ChangeNotifierProvider<ResultProvider>(
          create: (context) => ResultProvider(
            calculateSAWUseCase: CalculateSAWUseCase(
              repository: context.read<DecisionEngineRepositoryImpl>(),
            ),
          ),
        ),
        // Dashboard user (Basic & Premium) – data dari backend
        Provider<DashboardRepository>(
          create: (_) =>
              SupabaseDashboardRepository(supabase.Supabase.instance.client),
        ),
        ChangeNotifierProvider<DashboardProvider>(
          create: (context) => DashboardProvider(
            repository: context.read<DashboardRepository>(),
          ),
        ),
        // Kuota What-If (Basic 1x, Premium 3x per keputusan)
        Provider<WhatIfUsageRepository>(
          create: (_) =>
              SupabaseWhatIfUsageRepository(supabase.Supabase.instance.client),
        ),
        // Phase 7: What-If Simulation Provider
        ChangeNotifierProvider<SimulationProvider>(
          create: (context) => SimulationProvider(
            recalculateUseCase: RecalculateSimulationUseCase(
              repository: context.read<DecisionEngineRepositoryImpl>(),
            ),
            autoBalanceUseCase: AutoBalanceUseCase(),
            usageRepository: context.read<WhatIfUsageRepository>(),
          ),
        ),
        // Phase 7: Comparison Provider
        ChangeNotifierProvider<ComparisonProvider>(
          create: (_) => ComparisonProvider(),
        ),
        // App language (guest device key / per-account key)
        ChangeNotifierProvider<LanguageController>.value(
          value: _languageController,
        ),
        // Interactive first-time guided tour
        ChangeNotifierProvider<GuidedTourController>(
          create: (_) => GuidedTourController(
            statusRepository: SupabaseGuidedTourStatusRepository(
              supabase.Supabase.instance.client,
            ),
          ),
        ),
      ],
      child: Consumer<LanguageController>(
        builder: (context, languageController, _) {
          return AppLanguageScope(
            language: languageController.language,
            child: MaterialApp(
              title: 'MyChoice',
              debugShowCheckedModeBanner: false,
              scaffoldMessengerKey: appScaffoldMessengerKey,
              navigatorKey: appNavigatorKey,
              builder: (context, child) {
                _authProvider = context.read<AuthProvider>();
                return GuidedTourHost(child: child!);
              },
              theme: AppTheme.lightTheme,
              initialRoute: widget.initialPasswordRecovery
                  ? '/reset-password'
                  : '/',
              routes: buildAppRoutes(),
            ),
          );
        },
      ),
    );
  }
}
