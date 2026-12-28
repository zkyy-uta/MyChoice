import 'guest_category_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:mychoice_app/core/theme/app_colors.dart';
import 'package:mychoice_app/core/theme/app_spacing.dart';
import 'package:mychoice_app/core/theme/app_typography.dart';
import 'package:mychoice_app/core/widgets/mobile_background.dart';
import 'package:mychoice_app/core/widgets/guest_bottom_navigation.dart';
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
  final _searchController = TextEditingController();
  String _query = '';

  bool get _isSearching => _query.trim().isNotEmpty;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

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
      final highlights = <_CatalogueHighlight>[];
      var highlightsUnavailable = false;
      try {
        final rows = await Supabase.instance.client.rpc(
          'get_catalogue_highlights',
        ) as List<dynamic>;
        final seen = <String>{};
        for (final row in rows) {
          final id = row['catalog_id'] as String;
          if (!seen.add(id)) continue;
          highlights.add(_CatalogueHighlight(
            id: id,
            namaPilihan: row['alternative_name'] as String,
            namaKategori: row['category_name'] as String,
            namaSubKategori: row['subcategory_name'] as String,
          ));
          if (highlights.length == 4) break;
        }
      } catch (error) {
        debugPrint('Guest highlights load failed: $error');
        highlights.clear();
        highlightsUnavailable = true;
      }
      return _ExploreData(overview, items, highlights, highlightsUnavailable);
    } catch (error) {
      debugPrint('Guest Explore catalogue load failed: $error');
      rethrow;
    }
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final next = _loadCatalogue();
    setState(() {
      _catalogue = next;
    });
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

  Future<void> _openSubcategory(String category, String subcategory, {String? alternativeId}) async {
    if (alternativeId != null) {
      await Navigator.of(context).push(MaterialPageRoute<void>(
        settings: RouteSettings(name: '/guest-category-detail', arguments: {
          'category': category, 'subcategory': subcategory,
          'alternativeId': alternativeId,
        }),
        builder: (_) => GuestCategoryDetailScreen(
          categoryName: category,
          subcategoryName: subcategory,
          alternativeId: alternativeId,
        ),
      ));
    } else {
      await Navigator.of(context).pushNamed(
        '/guest-category-detail',
        arguments: {'category': category, 'subcategory': subcategory},
      );
    }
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

  // RPC order first; fill unused slots with catalogue previews.
  List<_CatalogueHighlight> _highlights(_ExploreData data) {
    final selected = [...data.highlights];
    final ids = selected.map((item) => item.id).toSet();
    final subcategoryIds = <int>{};
    void add(KatalogItem item) {
      if (selected.length >= 4 || !ids.add(item.id)) return;
      selected.add(_CatalogueHighlight(
        id: item.id,
        namaPilihan: item.namaPilihan,
        namaKategori: item.namaKategori,
        namaSubKategori: item.namaSubKategori,
      ));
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 40, height: 40),
                        Expanded(
                          child: Text(
                            'Explore',
                            style: AppTypography.screenTitle.copyWith(
                              color: const Color(0xFF581845),
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        // Equal space on both sides keeps the title centered.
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
                    child: Center(
                      child: Text(
                        'Discover options for your next decision.',
                        style: AppTypography.body.copyWith(
                          color: const Color(0xFF60396E),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ── Search Field ───────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Container(
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: const Color(0xFF581845),
                          width: 1,
                        ),
                      ),
                      child: TextField(
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onChanged: (value) => setState(() => _query = value),
                        onSubmitted: (_) => FocusScope.of(context).unfocus(),
                        style: AppTypography.body.copyWith(
                          color: const Color(0xFF60396E),
                          fontSize: 13,
                        ),
                        textAlignVertical: TextAlignVertical.center,
                        decoration: InputDecoration(
                          isDense: true,
                          filled: false,
                          hintText: 'Search categories or items...',
                          hintStyle: AppTypography.inputHint.copyWith(
                            color: const Color(0xFF60396E),
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                          ),
                          prefixIcon: const Icon(
                            Icons.search,
                            color: Color(0xFF60396E),
                            size: 20,
                          ),
                          prefixIconConstraints: const BoxConstraints(
                            minWidth: 40,
                            minHeight: 36,
                          ),
                          suffixIcon: _query.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: _clearSearch,
                                  padding: EdgeInsets.zero,
                                  icon: const Icon(Icons.close, size: 18,
                                      color: Color(0xFF60396E)),
                                )
                              : null,
                          suffixIconConstraints: const BoxConstraints(
                            minWidth: 40, minHeight: 36,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 0,
                            vertical: 8,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  _buildCatalogueSections(),

                  const SizedBox(height: AppSpacing.huge),

                  // ── CTA Card (at bottom of scrollable content) ─────────────
                  if (!_isSearching) _buildCTACard(context),

                  const SizedBox(height: AppSpacing.xxl),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: GuestBottomNavigation(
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
        if (_isSearching) return _buildSearchResults(data);
        final popular = data.overview.popularSubcategories(3);
        final highlights = _highlights(data);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                'Browse Categories',
                style: AppTypography.sectionTitle.copyWith(
                  color: const Color(0xFF581845),
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (data.overview.categories.isEmpty)
              const Text('No categories available.')
            else
              ..._buildCategoryListTiles(context, data.overview.categories),
            const SizedBox(height: AppSpacing.xxl),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                'Popular Subcategories',
                style: AppTypography.sectionTitle.copyWith(
                  color: const Color(0xFF581845),
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (popular.isEmpty)
              const Text('No subcategories available.')
            else
              _buildSubcategoryChips(data.overview, popular),
            const SizedBox(height: AppSpacing.xxl),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                'Catalogue Highlights',
                style: AppTypography.sectionTitle.copyWith(
                  color: const Color(0xFF581845),
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (data.highlightsUnavailable)
              const Text('Live highlights unavailable. Showing catalogue preview.')
            else if (data.highlights.length < 4 && highlights.isNotEmpty)
              const Text('Includes catalogue previews when usage data is limited.'),
            if (highlights.isEmpty)
              const Text('No options available.')
            else
              _buildRecommendedOptionsGrid(highlights),
          ],
        );
      },
    );
  }

  Widget _buildSearchResults(_ExploreData data) {
    final tokens = _query.trim().toLowerCase().split(RegExp(r'\s+'));
    bool matches(String value) {
      final normalized = value.toLowerCase();
      return tokens.every((token) => normalized.contains(token));
    }

    final categories = data.overview.categories
        .where((cat) => matches(cat.name)).toList();
    final subcategories = data.overview.subcategories
        .where((sub) => matches(sub.name)).toList();
    final items = data.items.where((item) => matches(item.namaPilihan)).toList();
    final count = categories.length + subcategories.length + items.length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Search Results ($count)',
            style: AppTypography.sectionTitle.copyWith(
              color: const Color(0xFF581845), fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (count == 0)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Column(
                  children: [
                    const Icon(Icons.search_off, size: 40,
                        color: Color(0xFF60396E)),
                    const SizedBox(height: 12),
                    Text('No results found', style: AppTypography.sectionTitle),
                    const SizedBox(height: 6),
                    const Text('Try a different keyword.'),
                    TextButton(onPressed: _clearSearch,
                        child: const Text('Clear search')),
                  ],
                ),
              ),
            ),
          if (categories.isNotEmpty) ...[
            _searchHeading('Categories'),
            for (final cat in categories)
              _searchTile(cat.name, 'Category', Icons.category_outlined,
                  () => _openCategory(cat.name)),
          ],
          if (subcategories.isNotEmpty) ...[
            _searchHeading('Subcategories'),
            for (final sub in subcategories)
              _searchTile(sub.name, data.overview.categoryFor(sub).name,
                  Icons.layers_outlined, () => _openSubcategory(
                    data.overview.categoryFor(sub).name, sub.name)),
          ],
          if (items.isNotEmpty) ...[
            _searchHeading('Alternatives'),
            for (final item in items)
              _searchTile(item.namaPilihan,
                  '${item.namaKategori} • ${item.namaSubKategori}',
                  Icons.inventory_2_outlined, () => _openSubcategory(
                    item.namaKategori, item.namaSubKategori, alternativeId: item.id)),
          ],
        ],
      ),
    );
  }

  Widget _searchHeading(String label) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 8),
    child: Text(label, style: AppTypography.body.copyWith(
      color: const Color(0xFF60396E), fontWeight: FontWeight.w600,
    )),
  );

  Widget _searchTile(String title, String subtitle, IconData icon,
      VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: const Color(0xFFF1F4F5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Colors.white, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: Icon(icon, color: const Color(0xFF581845)),
          title: Text(title, style: AppTypography.body.copyWith(
            color: const Color(0xFF581845), fontWeight: FontWeight.w600,
          )),
          subtitle: Text(subtitle, style: AppTypography.small.copyWith(
            color: const Color(0xFF60396E),
          )),
          trailing: const Icon(Icons.chevron_right, color: Color(0xFF581845)),
          onTap: () {
            FocusScope.of(context).unfocus();
            onTap();
          },
        ),
      ),
    );
  }

  List<Widget> _buildCategoryListTiles(
    BuildContext context,
    List<KatalogCategory> categories,
  ) {
    return categories.map((cat) {
      return Container(
        margin: const EdgeInsets.only(
            left: 8,
            right: 8,
            bottom: AppSpacing.md,
          ),        decoration: BoxDecoration(
          color: const Color(0xFFF1F4F5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 7,
              offset: const Offset(4, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              _openCategory(cat.name);
            },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  // Icon
                  SizedBox(
                    width: 56,
                    height: 48,
                    child: Image.asset(
                      _categoryIcon(cat.name),
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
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
                            color: const Color(0xFF581845),
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          cat.description ?? '',
                          style: AppTypography.small.copyWith(
                            color: const Color(0xFF60396E),
                            fontSize: 12,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  // Arrow
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right,
                    color: Color(0xFF581845),
                    size: 22,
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
    const darkPurple = Color(0xFF581845);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth < 270 ? 2 : 3;
          const spacing = 10.0;
          final cardWidth =
              (constraints.maxWidth - spacing * (columns - 1)) / columns;

          return Wrap(
            spacing: spacing,
            runSpacing: 12,
            children: subcategories.map((sub) {
              final category = overview.categoryFor(sub).name;
              IconData subIcon;

              switch (sub.name.trim().toLowerCase()) {
                case 'laptop':
                  subIcon = Icons.laptop_mac_outlined;
                  break;
                case 'smartphone':
                  subIcon = Icons.smartphone_outlined;
                  break;
                case 'shoes':
                  subIcon = Icons.directions_run;
                  break;
                case 'course':
                case 'courses':
                  subIcon = Icons.menu_book;
                  break;
                case 'upperwear':
                case 'lowerwear':
                  subIcon = Icons.checkroom_outlined;
                  break;
                default:
                  switch (category.trim().toLowerCase()) {
                    case 'technology':
                      subIcon = Icons.devices;
                      break;
                    case 'education':
                      subIcon = Icons.school_outlined;
                      break;
                    case 'fashion':
                      subIcon = Icons.checkroom_outlined;
                      break;
                    default:
                      subIcon = Icons.category_outlined;
                  }
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _openSubcategory(category, sub.name),
                child: Container(
                  width: cardWidth,
                  height: 76,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F4F5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.22),
                        blurRadius: 7,
                        offset: const Offset(4, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(subIcon, color: darkPurple, size: 26),
                      const SizedBox(height: 6),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            sub.name,
                            style: AppTypography.smallSemibold.copyWith(
                              color: darkPurple,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }


  Widget _buildRecommendedOptionsGrid(
    List<_CatalogueHighlight> items,
  ) {
    const darkPurple = Color(0xFF3E2A78);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth < 240 ? 1 : 2;
          return GridView.builder(
            padding: const EdgeInsets.only(bottom: 4),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisExtent: 84,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final Color backgroundColor;

              switch (item.namaKategori.trim().toLowerCase()) {
                case 'technology':
                  backgroundColor = const Color(0xFFE7E6FF);
                  break;
                case 'fashion':
                  backgroundColor = const Color(0xFFF6D6D1);
                  break;
                case 'education':
                  backgroundColor = const Color(0xFFECE4F5);
                  break;
                default:
                  backgroundColor = const Color(0xFFF1F4F5);
              }

              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: darkPurple,
                    width: 2.5,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: darkPurple,
                      offset: Offset(4, 4),
                      blurRadius: 0,
                      spreadRadius: 0,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item.namaPilihan,
                      style: AppTypography.sectionInnerTitle.copyWith(
                        color: darkPurple,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.namaSubKategori,
                      style: AppTypography.small.copyWith(
                        color: darkPurple,
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        height: 1.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }


  Widget _buildCTACard(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFEDE9FA),
            Color(0xFFC5C0F2),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.7),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 7,
            offset: const Offset(4, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            'Ready to compare?',
            textAlign: TextAlign.center,
            style: AppTypography.sectionTitle.copyWith(
              color: const Color(0xFF581845),
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            'Make decisions based on what matters to you.',
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(
              color: const Color(0xFF60396E),
              fontSize: 12,
              fontWeight: FontWeight.w400,
            ),
          ),

          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).pushNamed(
                  '/guest-create-decision',
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF581845),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'Create a Decision',
                style: AppTypography.buttonLarge.copyWith(
                  color: const Color(0xFF581845),
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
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
  const _ExploreData(this.overview, this.items, this.highlights,
      this.highlightsUnavailable);

  final KatalogOverview overview;
  final List<KatalogItem> items;
  final List<_CatalogueHighlight> highlights;
  final bool highlightsUnavailable;
}

class _CatalogueHighlight {
  const _CatalogueHighlight({
    required this.id,
    required this.namaPilihan,
    required this.namaKategori,
    required this.namaSubKategori,
  });

  final String id;
  final String namaPilihan;
  final String namaKategori;
  final String namaSubKategori;
}
