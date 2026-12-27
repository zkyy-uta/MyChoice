import 'package:flutter/material.dart' hide Text;
import 'package:mychoice_app/core/localization/localized_text.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/animated_gradient_background.dart';
import 'widgets/onboarding_page.dart';

/// Onboarding Screen
/// Shows 4 slides explaining MyChoice features
/// Users can skip or navigate through slides
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<OnboardingData> _pages = const [
    OnboardingData(
      title: 'Welcome to MyChoice',
      subtitle: 'Clarity Before You Decide.',
      description:
          'MyChoice helps you compare various choices based on your unique needs, priorities, and conditions.',
      illustration: 'assets/illustrations/onboarding_welcome.png',
      // Anjing disambung ke bawah → bottomCenter agar kaki ketemu white card
      imageScale: 1.2,
      imageAlignment: Alignment.bottomCenter,
    ),
    OnboardingData(
      title: '🔍 Understand Your Needs',
      subtitle: 'Know What Matters Most',
      description:
          'Not sure what matters most? MyChoice helps you understand your needs and suggests relevant criteria.',
      illustration: 'assets/illustrations/onboarding_understand.png',
      // Icon terlalu besar → dikecilkan
      imageScale: 0.72,
    ),
    OnboardingData(
      title: '⚖️ Compare Your Options',
      subtitle: 'Compare Without the Confusion',
      description:
          'Compare multiple options side-by-side based on the criteria that truly matter to you.',
      illustration: 'assets/illustrations/onboarding_compare.png',
    ),
    OnboardingData(
      title: '✨ Understand the Result',
      subtitle: 'You Decide. MyChoice Helps.',
      description:
          'MyChoice delivers data-driven results tailored to your priorities, explains the reasoning, and shows how outcomes shift if your priorities change.',
      illustration: 'assets/illustrations/onboarding_result.png',
      // Icon terlalu besar → dikecilkan
      imageScale: 0.72,
    ),
  ];

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
    });
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _navigateToAuth();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _skip() {
    _navigateToAuth();
  }

  void _navigateToAuth() {
    Navigator.of(context).pushReplacementNamed('/guest-home');
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLastPage = _currentPage == _pages.length - 1;

    return Scaffold(
      body: SoftGradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Skip Button
              if (!isLastPage)
                Align(
                  alignment: Alignment.topRight,
                  child: TextButton(
                    onPressed: _skip,
                    child: Text(
                      'Skip',
                      style: AppTypography.buttonMedium.copyWith(
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                )
              else
                const SizedBox(height: 48),

              // PageView
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: _onPageChanged,
                  itemCount: _pages.length,
                  itemBuilder: (context, index) {
                    return OnboardingPage(data: _pages[index]);
                  },
                ),
              ),

              // Bottom Section
              Container(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Page Indicator
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        _pages.length,
                        (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                          ),
                          width: _currentPage == index ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _currentPage == index
                                ? AppColors.indicatorActive
                                : AppColors.indicatorInactive,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxl),

                    // Title
                    Text(
                      _pages[_currentPage].title,
                      style: AppTypography.screenTitle,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    // Subtitle
                    Text(
                      _pages[_currentPage].subtitle,
                      style: AppTypography.sectionInnerTitle.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Description
                    Text(
                      _pages[_currentPage].description,
                      style: AppTypography.body.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xxl),

                    // Navigation Buttons
                    Row(
                      children: [
                        // Back Button
                        if (_currentPage > 0)
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _previousPage,
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                  color: AppColors.primary88,
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                'Back',
                                style: AppTypography.buttonLarge.copyWith(
                                  color: AppColors.primary88,
                                ),
                              ),
                            ),
                          ),
                        if (_currentPage > 0)
                          const SizedBox(width: AppSpacing.md),

                        // Next/Get Started Button
                        Expanded(
                          flex: _currentPage == 0 ? 1 : 1,
                          child: ElevatedButton(
                            onPressed: _nextPage,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                isLastPage ? "Let's Get Started" : 'Next',
                                style: AppTypography.buttonLarge,
                                maxLines: 1,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Onboarding Data Model
class OnboardingData {
  final String title;
  final String subtitle;
  final String description;
  final String illustration;
  /// Scale multiplier applied to the base imageSize (default 1.0)
  final double imageScale;
  /// Alignment of the image within its container (default center)
  final Alignment imageAlignment;

  const OnboardingData({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.illustration,
    this.imageScale = 1.0,
    this.imageAlignment = Alignment.center,
  });
}
