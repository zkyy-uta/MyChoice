import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/app_spacing.dart';

class GuestBottomNavigation extends StatelessWidget {
  const GuestBottomNavigation({required this.selectedIndex, required this.onTap, super.key});

  final int selectedIndex;

  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.home, 'Home'),
      (Icons.explore, 'Explore'),
      (Icons.login, 'Sign In'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (var index = 0; index < items.length; index++)
                InkWell(
                  onTap: () => onTap(index),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.sm,
                    ),
                    child: TweenAnimationBuilder<Color?>(
                      tween: ColorTween(
                        begin: AppColors.textTertiary,
                        end: selectedIndex == index
                            ? AppColors.primary88
                            : AppColors.textTertiary,
                      ),
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOut,
                      builder: (context, animatedColor, child) {
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              items[index].$1,
                              color: animatedColor,
                              size: AppSpacing.iconMd,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              items[index].$2,
                              maxLines: 1,
                              style: AppTypography.extraSmallSemibold.copyWith(
                                color: animatedColor,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
