import 'package:flutter/material.dart';
import 'package:mychoice_app/core/theme/app_colors.dart';
import 'package:mychoice_app/core/theme/app_spacing.dart';
import 'package:mychoice_app/core/theme/app_typography.dart';
import 'package:mychoice_app/core/widgets/mobile_background.dart';
import 'package:mychoice_app/features/katalog/data/repositories/supabase_katalog_repository.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_item.dart';
import 'package:mychoice_app/features/katalog/domain/repositories/katalog_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Public catalogue browser. With a subcategory, shows its options directly.
class GuestCategoryDetailScreen extends StatefulWidget {
  final String categoryName;
  final String? subcategoryName;

  const GuestCategoryDetailScreen({
    super.key,
    required this.categoryName,
    this.subcategoryName,
  });

  @override
  State<GuestCategoryDetailScreen> createState() => _GuestCategoryDetailScreenState();
}

class _GuestCategoryDetailScreenState extends State<GuestCategoryDetailScreen> {
  late final KatalogRepository _repository;
  late Future<List<_CatalogueRow>> _rows;

  bool get _isOptions => widget.subcategoryName != null;
  String get _title => widget.subcategoryName ?? widget.categoryName;

  @override
  void initState() {
    super.initState();
    _repository = SupabaseKatalogRepository(Supabase.instance.client);
    _rows = _loadRows();
  }

  Future<List<_CatalogueRow>> _loadRows() async {
    try {
      if (_isOptions) {
        final items = await _repository.getKatalog(
          kategori: widget.categoryName,
          subKategori: widget.subcategoryName,
        );
        // Also check the returned labels and avoid repeated catalogue IDs.
        final seen = <String>{};
        return items.where((item) =>
            item.namaKategori == widget.categoryName &&
            item.namaSubKategori == widget.subcategoryName &&
            seen.add(item.id)).map((item) => _CatalogueRow(
              title: item.namaPilihan,
              icon: _subcategoryIcon(item.namaSubKategori),
              item: item,
            )).toList();
      }
      final data = await _repository.getOverview();
      final categoryIds = data.categories
          .where((category) => category.name == widget.categoryName)
          .map((category) => category.id).toSet();
      final subcategories = data.subcategories
          .where((sub) => categoryIds.contains(sub.categoryId)).toList()
        ..sort((a, b) => a.id.compareTo(b.id));
      return subcategories.map((sub) => _CatalogueRow(
        title: sub.name,
        icon: _subcategoryIcon(sub.name),
      )).toList();
    } catch (error) {
      debugPrint('Guest catalogue detail load failed: $error');
      rethrow;
    }
  }

  Future<void> _refresh() async {
    final next = _loadRows();
    setState(() => _rows = next);
    try {
      await next;
    } catch (_) {
      // FutureBuilder shows an error and retry action.
    }
  }

  Future<void> _openSubcategory(String name) async {
    await Navigator.of(context).pushNamed(
      '/guest-category-detail',
      arguments: {'category': widget.categoryName, 'subcategory': name},
    );
    if (mounted) await _refresh();
  }

  Color get _categoryColor {
    switch (widget.categoryName.toLowerCase()) {
      case 'technology': return AppColors.categoryTechnology;
      case 'education': return AppColors.categoryEducation;
      case 'fashion': return AppColors.categoryFashion;
      default: return AppColors.primary88;
    }
  }

  String _subcategoryIcon(String name) {
    switch (name.trim().toLowerCase()) {
      case 'laptop': case 'laptops': return 'assets/icons/laptop.png';
      case 'smartphone': case 'smartphones': return 'assets/icons/smartphone.png';
      case 'tablet': case 'tablets': return 'assets/icons/tablet.png';
      case 'gaming pc': case 'desktop pc': case 'desktop pcs':
      case 'processor': case 'graphics card': return 'assets/icons/pc_desktop.png';
      case 'monitor': case 'monitors': return 'assets/icons/monitor.png';
    }
    switch (widget.categoryName.toLowerCase()) {
      case 'technology': return 'assets/icons/laptop.png';
      case 'education': return 'assets/icons/education.png';
      case 'fashion': return 'assets/icons/fashion.png';
      default: return '';
    }
  }

  void _showOption(KatalogItem item) {
    final specification = item.spesifikasi?.trim();
    final currency = item.mataUang?.trim() ?? '';
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(item.namaPilihan),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${item.namaKategori} / ${item.namaSubKategori}'),
              const SizedBox(height: 12),
              Text(item.harga == null ? 'Price: Not available' :
                  'Price: $currency ${item.harga}'),
              const SizedBox(height: 8),
              Text(item.rating == null ? 'Rating: Not available' :
                  'Rating: ${item.rating}'),
              const SizedBox(height: 12),
              Text(specification == null || specification.isEmpty
                  ? 'Specifications: Not available' : specification),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MobileBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).maybePop(),
                      child: Icon(Icons.arrow_back_ios,
                        color: AppColors.textPrimary, size: AppSpacing.iconSm),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: Text(_title,
                      style: AppTypography.screenTitle.copyWith(
                        color: AppColors.textPrimary, fontWeight: FontWeight.w800),
                      textAlign: TextAlign.center)),
                    const SizedBox(width: 40),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Text(_isOptions
                    ? 'Explore available ${_title.toLowerCase()} options.'
                    : 'Explore ${widget.categoryName.toLowerCase()} alternatives for your needs.',
                  style: AppTypography.body.copyWith(color: AppColors.textSecondary),
                  textAlign: TextAlign.center),
              ),
              const SizedBox(height: AppSpacing.lg),
              Expanded(
                child: FutureBuilder<List<_CatalogueRow>>(
                  future: _rows,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Unable to load catalogue.'),
                          TextButton(onPressed: _refresh, child: const Text('Retry')),
                        ],
                      ));
                    }
                    final rows = snapshot.data ?? const <_CatalogueRow>[];
                    return RefreshIndicator(
                      onRefresh: _refresh,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                        children: [
                          if (rows.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: Text(_isOptions ? 'No options available.' :
                                  'No subcategories available.', textAlign: TextAlign.center),
                            ),
                          if (_isOptions && rows.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: AppSpacing.md),
                              child: Text('${rows.length} available options',
                                style: AppTypography.small.copyWith(color: AppColors.textSecondary)),
                            ),
                          ...rows.map(_buildRow),
                          const SizedBox(height: AppSpacing.huge),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _GuestBottomNav(
        selectedIndex: 1,
        onTap: (index) {
          if (index == 0) {
            Navigator.of(context).pushNamed('/guest-home');
          } else if (index == 1) {
            Navigator.of(context).pushNamed('/guest-explore');
          } else if (index == 2) {
            Navigator.of(context).pushNamed('/login');
          }
        },
      ),
    );
  }

  Widget _buildRow(_CatalogueRow row) {
    final item = row.item;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadiusLarge),
        boxShadow: [BoxShadow(color: AppColors.shadowLight,
          blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (item == null) {
              _openSubcategory(row.title);
            } else {
              _showOption(item);
            }
          },
          borderRadius: BorderRadius.circular(AppSpacing.cardRadiusLarge),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: _categoryColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: row.icon.isEmpty
                      ? Icon(Icons.category, color: _categoryColor)
                      : Image.asset(row.icon, width: 32, height: 32,
                          errorBuilder: (context, error, stackTrace) =>
                              Icon(Icons.category, color: _categoryColor, size: 32)),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: Text(row.title,
                  style: AppTypography.sectionInnerTitle.copyWith(
                    color: AppColors.textPrimary, fontWeight: FontWeight.w700))),
                Icon(Icons.arrow_forward_ios, color: AppColors.textTertiary,
                  size: AppSpacing.iconXs),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CatalogueRow {
  const _CatalogueRow({required this.title, required this.icon, this.item});
  final String title;
  final String icon;
  final KatalogItem? item;
}

/// Guest Bottom Navigation — shared across guest screens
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
