import 'package:flutter/material.dart';
import 'package:mychoice_app/core/theme/app_colors.dart';
import 'package:mychoice_app/core/theme/app_spacing.dart';
import 'package:mychoice_app/core/theme/app_typography.dart';
import 'package:mychoice_app/core/widgets/mobile_background.dart';
import 'package:mychoice_app/features/katalog/data/repositories/supabase_katalog_repository.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_item.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_overview.dart';
import 'package:mychoice_app/features/katalog/domain/repositories/katalog_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Guest Explore Screen — browse categories and recommended options
/// without needing to log in.
class GuestExploreScreen extends StatefulWidget {
  const GuestExploreScreen({super.key});

  @override
  State<GuestExploreScreen> createState() => _GuestExploreScreenState();
}

class _GuestExploreScreenState extends State<GuestExploreScreen> {
  late final KatalogRepository _repository;
  late Future<_ExploreData> _catalogue;

  @override
  void initState() {
    super.initState();
    _repository = SupabaseKatalogRepository(Supabase.instance.client);
    _catalogue = _loadCatalogue();
  }

  Future<_ExploreData> _loadCatalogue() async {
    try {
      final overview = await _repository.getOverview();
      final items = await _repository.getKatalog();
      return _ExploreData(overview, items);
    } catch (error) {
      debugPrint('Guest Explore catalogue load failed: $error');
      rethrow;
    }
  }

  Future<void> _refresh() async {
    final next = _loadCatalogue();
    setState(() => _catalogue = next);
    try {
      await next;
    } catch (_) {
      // FutureBuilder displays the error and retry action.
    }
  }

  Future<void> _openCategory(String name) async {
    await Navigator.of(context).pushNamed(
      '/guest-category-detail',
      arguments: name,
    );
    if (mounted) await _refresh();
  }

  Future<void> _openSubcategory(String category, String subcategory) async {
    await Navigator.of(context).pushNamed(
      '/guest-category-detail',
      arguments: {'category': category, 'subcategory': subcategory},
    );
    if (mounted) await _refresh();
  }

  String _categoryIcon(String name) {
    switch (name.trim().toLowerCase()) {
      case 'technology':
        return 'assets/icons/laptop.png';
      case 'education':
        return 'assets/icons/education.png';
      case 'fashion':
        return 'assets/icons/fashion.png';
      default:
        return 'assets/icons/laptop.png';
    }
  }

  String _optionIcon(String subcategory, String category) {
    if (subcategory.trim().toLowerCase() == 'smartphone') {
      return 'assets/icons/smartphone.png';
    }
    return _categoryIcon(category);
  }

  Color _categoryColor(String name) {
    switch (name.trim().toLowerCase()) {
      case 'technology':
        return AppColors.categoryTechnology;
      case 'education':
        return AppColors.categoryEducation;
      case 'fashion':
        return AppColors.categoryFashion;
      default:
        return AppColors.primary88;
    }
  }

  // Editorial catalogue preview, not a personalised or rating-based ranking.
  List<KatalogItem> _highlights(_ExploreData data) {
    final selected = <KatalogItem>[];
    final ids = <String>{};
    final subcategoryIds = <int>{};
    void add(KatalogItem item) {
      if (selected.length >= 4 || !ids.add(item.id)) return;
      selected.add(item);
      subcategoryIds.add(item.idSubKategori);
    }

    // Give each available category a chance before filling remaining slots.
    for (final category in data.overview.categories) {
      for (final item in data.items) {
        if (item.namaKategori == category.name) {
          add(item);
          break;
        }
      }
    }
    for (final item in data.items) {
      if (!subcategoryIds.contains(item.idSubKategori)) add(item);
    }
    for (final item in data.items) {
      add(item);
    }
    return selected;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MobileBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── App Bar ────────────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.of(context).pop(),
                          child: Icon(
                            Icons.arrow_back_ios,
                            color: AppColors.textPrimary,
                            size: AppSpacing.iconSm,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Explore',
                            style: AppTypography.screenTitle.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        // Spacer to keep title centered despite back button
                        const SizedBox(width: 40),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.sm),

                  // Subtitle
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Text(
                      'Discover options for your next decision.',
                      style: AppTypography.body.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // ── Search Field ───────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(
                          AppSpacing.cardRadiusLarge,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.shadowLight,
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: TextField(
                          enabled: false,
                        decoration: InputDecoration(
                          hintText: 'Search categories or items...',
                          hintStyle: AppTypography.inputHint.copyWith(
                            color: AppColors.textTertiary,
                          ),
                          prefixIcon: const Icon(
                            Icons.search,
                            color: AppColors.textPurple,
                            size: AppSpacing.iconSm,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.md,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  _buildCatalogueSections(),

                  const SizedBox(height: AppSpacing.huge),

                  // ── CTA Card (at bottom of scrollable content) ─────────────
                  _buildCTACard(context),

                  const SizedBox(height: AppSpacing.xxl),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _GuestBottomNav(
        selectedIndex: 1,
        onTap: (index) {
          if (index == 0) {
            Navigator.of(context).pushNamed('/guest-home');
          } else if (index == 2) {
            Navigator.of(context).pushNamed('/login');
          }
        },
      ),
    );
  }

  Widget _buildCatalogueSections() {
    return FutureBuilder<_ExploreData>(
      future: _catalogue,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Center(
            child: Column(
              children: [
                const Text('Unable to load catalogue.'),
                TextButton(onPressed: _refresh, child: const Text('Retry')),
              ],
            ),
          );
        }
        final data = snapshot.data!;
        final popular = data.overview.popularSubcategories(3);
        final highlights = _highlights(data);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Browse Categories',
              style: AppTypography.sectionTitle.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (data.overview.categories.isEmpty)
              const Text('No categories available.')
            else
              ..._buildCategoryListTiles(context, data.overview.categories),
            const SizedBox(height: AppSpacing.xxl),
            Text(
              'Popular Subcategories',
              style: AppTypography.sectionTitle.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'Based on catalogue availability',
              style: AppTypography.small.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (popular.isEmpty)
              const Text('No subcategories available.')
            else
              _buildSubcategoryChips(data.overview, popular),
            const SizedBox(height: AppSpacing.xxl),
            Text(
              'Catalogue Highlights',
              style: AppTypography.sectionTitle.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'Explore a selection of available options',
              style: AppTypography.small.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (highlights.isEmpty)
              const Text('No options available.')
            else
              _buildRecommendedOptionsGrid(context, highlights),
          ],
        );
      },
    );
  }

  List<Widget> _buildCategoryListTiles(
    BuildContext context,
    List<KatalogCategory> categories,
  ) {
    return categories.map((cat) {
      return Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppSpacing.cardRadiusLarge),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadowLight,
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              _openCategory(cat.name);
            },
            borderRadius: BorderRadius.circular(AppSpacing.cardRadiusLarge),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  // Icon
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _categoryColor(cat.name).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Image.asset(
                      _categoryIcon(cat.name),
                      width: 32,
                      height: 32,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(
                          Icons.category,
                          color: _categoryColor(cat.name),
                          size: 32,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  // Content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cat.name,
                          style: AppTypography.sectionInnerTitle.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          cat.description ?? '',
                          style: AppTypography.small.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  // Arrow
                  Icon(
                    Icons.arrow_forward_ios,
                    color: AppColors.textTertiary,
                    size: AppSpacing.iconXs,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }).toList();
  }

  Widget _buildSubcategoryChips(
    KatalogOverview overview,
    List<KatalogSubcategory> subcategories,
  ) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: subcategories.map((sub) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _openSubcategory(overview.categoryFor(sub).name, sub.name),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppSpacing.cardRadiusLarge),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: AppColors.shadowLight,
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  _optionIcon(sub.name, overview.categoryFor(sub).name),
                  width: 20,
                  height: 20,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(Icons.category, size: 20);
                  },
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  sub.name,
                  style: AppTypography.smallSemibold.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }


  Widget _buildRecommendedOptionsGrid(
    BuildContext context,
    List<KatalogItem> items,
  ) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.9,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.md,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final color = _categoryColor(item.namaKategori);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _openSubcategory(item.namaKategori, item.namaSubKategori),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppSpacing.cardRadiusLarge),
              boxShadow: [
                BoxShadow(
                  color: AppColors.shadowLight,
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Image.asset(
                    _optionIcon(item.namaSubKategori, item.namaKategori),
                    width: 32,
                    height: 32,
                    errorBuilder: (context, error, stackTrace) {
                      return Icon(
                        Icons.device_unknown,
                        color: color,
                        size: 32,
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  item.namaPilihan,
                  style: AppTypography.sectionInnerTitle.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  item.namaSubKategori,
                  style: AppTypography.small.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    );
  }


  Widget _buildCTACard(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: AppColors.backgroundGradient,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadiusLarge),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'Ready to compare your options?',
            style: AppTypography.sectionTitle.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Create a decision and find what matters most to you.',
            style: AppTypography.body.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).pushNamed('/guest-create-decision');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primaryDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
                ),
              ),
              child: Text(
                'Create a Decision',
                style: AppTypography.buttonLarge.copyWith(
                  color: AppColors.primaryDark,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExploreData {
  const _ExploreData(this.overview, this.items);

  final KatalogOverview overview;
  final List<KatalogItem> items;
}

/// Guest Bottom Navigation — Home, Explore, Sign In
class _GuestBottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const _GuestBottomNav({required this.selectedIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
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
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _GuestNavItem(
                icon: Icons.home,
                label: 'Home',
                isSelected: selectedIndex == 0,
                onTap: () => onTap(0),
              ),
              _GuestNavItem(
                icon: Icons.explore,
                label: 'Explore',
                isSelected: selectedIndex == 1,
                onTap: () => onTap(1),
              ),
              _GuestNavItem(
                icon: Icons.login,
                label: 'Sign In',
                isSelected: selectedIndex == 2,
                onTap: () => onTap(2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuestNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _GuestNavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.primary88.withValues(alpha: 0.15)
                  : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isSelected ? AppColors.primary88 : AppColors.textTertiary,
              size: AppSpacing.iconMd,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTypography.extraSmallSemibold.copyWith(
              color: isSelected ? AppColors.primary88 : AppColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}