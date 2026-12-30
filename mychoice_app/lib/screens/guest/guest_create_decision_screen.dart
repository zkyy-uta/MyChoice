import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart' hide Text;
import 'package:mychoice_app/core/localization/localized_text.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mychoice_app/features/katalog/data/repositories/supabase_katalog_repository.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_item.dart';
import 'package:provider/provider.dart';
import 'package:mychoice_app/core/theme/app_colors.dart';
import 'package:mychoice_app/core/theme/app_typography.dart';
import 'package:mychoice_app/core/theme/app_spacing.dart';
import 'package:mychoice_app/core/widgets/mobile_background.dart';
import 'package:mychoice_app/core/widgets/guest_bottom_navigation.dart';
import 'package:mychoice_app/core/utils/decision_key.dart';
import 'package:mychoice_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:mychoice_app/screens/user/decision/result_screen.dart';

/// Guest Create New Decision Screen
/// Guest dapat mencoba membuat keputusan, tetapi harus login terlebih dahulu
/// untuk menyimpan hasil keputusan ke akun.
class GuestCreateDecisionScreen extends StatefulWidget {
  const GuestCreateDecisionScreen({super.key});

  @override
  State<GuestCreateDecisionScreen> createState() =>
      _GuestCreateDecisionScreenState();
}

class _GuestCreateDecisionScreenState extends State<GuestCreateDecisionScreen> {
  static const int _maxComparedCriteria = 6;
  static const _heading = Color(0xFF581845);
  static const _ink = Color(0xFF60396E);
  static const _line = Color(0xFFDCD5E1);
  bool _showUnlockBackdrop = false;
  bool _openingGate = false;

  // Selected values
  String? _selectedCategory;
  String? _selectedSubcategory;
  final List<String> _selectedOptions = [];
  String? _expandedOption;
  bool _selectedOnly = false;
  final TextEditingController _newCriteriaController = TextEditingController();
  final Map<String, bool> _selectedCriteria = {
    'Price': false,
    'Performance': false,
    'Battery': false,
    'Weight': false,
    'Storage': false,
  };
  final Map<String, double> _priorities = {};

  final _repository = SupabaseKatalogRepository(Supabase.instance.client);
  final _searchController = TextEditingController();
  final _optionsSectionKey = GlobalKey();
  final Map<String, List<String>> _subcategories = {};
  final Map<String, KatalogItem> _items = {};
  bool _loadingCategories = true;
  bool _categoryError = false;
  bool _loadingOptions = false;
  bool _optionsError = false;
  int _request = 0;

  static const _categoryIcons = {
    'Technology': 'assets/icons/laptop.png',
    'Education': 'assets/icons/education.png',
    'Fashion': 'assets/icons/fashion.png',
  };

  @override
  void initState() {
    super.initState();
    unawaited(_loadCategories());
  }

  Future<void> _loadCategories() async {
    setState(() {
      _loadingCategories = true;
      _categoryError = false;
    });
    try {
      final overview = await _repository.getOverview().timeout(
        const Duration(seconds: 20),
      );
      final grouped = <String, List<String>>{
        for (final category in overview.categories) category.name: [],
      };
      for (final sub in overview.subcategories) {
        grouped[overview.categoryFor(sub).name]?.add(sub.name);
      }
      if (!mounted) return;
      setState(() {
        _subcategories..clear()..addAll(grouped);
        _loadingCategories = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingCategories = false;
        _categoryError = true;
      });
    }
  }

  List<String> get _availableOptions {
    final query = _searchController.text.trim().toLowerCase();
    return _items.values.where((item) {
      return item.namaPilihan.toLowerCase().contains(query) ||
          (item.brand ?? '').toLowerCase().contains(query);
    }).map((item) => item.id).toList();
  }

  String _optionName(String id) => _items[id]?.namaPilihan ?? '';

  void _resetOptions() {
    _items.clear();
    _selectedOptions.clear();
    _selectedCriteria.updateAll((key, value) => false);
    _priorities.clear();
    for (final controller in _weightControllers.values) {
      controller.text = '0';
    }
    _expandedOption = null;
    _selectedOnly = false;
    _searchController.clear();
    _optionsError = false;
    _loadingOptions = false;
  }

  void _selectCategory(String category) {
    if (_selectedCategory == category) return;
    setState(() {
      _request++;
      _selectedCategory = category;
      _selectedSubcategory = null;
      _resetOptions();
    });
  }

  void _selectSubcategory(String subcategory) {
    if (_selectedSubcategory == subcategory) return;
    setState(() {
      _selectedSubcategory = subcategory;
      _resetOptions();
    });
    unawaited(_loadOptions());
  }

  Future<void> _loadOptions() async {
    final category = _selectedCategory;
    final subcategory = _selectedSubcategory;
    if (category == null || subcategory == null) return;
    final request = ++_request;
    setState(() {
      _loadingOptions = true;
      _optionsError = false;
    });
    try {
      final items = await _repository.getKatalog(
        kategori: category,
        subKategori: subcategory,
      ).timeout(const Duration(seconds: 20));
      if (!mounted || request != _request) return;
      setState(() {
        _items..clear()..addEntries(items
            .where((item) => item.namaKategori == category &&
                item.namaSubKategori == subcategory)
            .map((item) => MapEntry(item.id, item)));
        _loadingOptions = false;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() {
        _loadingOptions = false;
        _optionsError = true;
      });
    }
  }

  void _addOption(String option) {
    if (!_items.containsKey(option) || _selectedOptions.contains(option)) return;
    setState(() => _selectedOptions.add(option));
  }

  void _removeOption(String option) {
    setState(() {
      _selectedOptions.remove(option);
      if (_selectedOptions.isEmpty) _selectedOnly = false;
    });
  }

  void _toggleCriteria(String criteria) {
    final nowSelected = !(_selectedCriteria[criteria] ?? false);
    final selectedCount = _selectedCriteria.values
        .where((value) => value)
        .length;
    if (nowSelected && selectedCount >= _maxComparedCriteria) {
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Maximum criteria reached'),
          content: const Text(
            'You can compare using up to 6 criteria. Remove a selected '
            'criterion before adding another.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    setState(() {
      _selectedCriteria[criteria] = nowSelected;
    });
  }

  final Map<String, TextEditingController> _weightControllers = {};

  List<String> get _activeWeights => _selectedCriteria.entries
      .where((entry) => entry.value).map((entry) => entry.key).toList();

  Map<String, double> get _activePriorities => {
    for (final key in _activeWeights) key: _priorities[key] ?? 0,
  };

  String _weightLabel(double value) => value.toStringAsFixed(2)
      .replaceFirst(RegExp(r'\.?0+$'), '');

  void _splitEvenly() {
    final keys = _activeWeights;
    if (keys.isEmpty) return;
    setState(() {
      for (var i = 0; i < keys.length; i++) {
        final value = (10000 ~/ keys.length +
            (i < 10000 % keys.length ? 1 : 0)) / 100;
        _priorities[keys[i]] = value;
        _weightControllers[keys[i]]?.text = _weightLabel(value);
      }
    });
  }

  double get _totalPriority {
    return _activePriorities.values.fold(0, (sum, value) => sum + value);
  }

  bool get _isPriorityTotalValid => (_totalPriority - 100).abs() < 0.000001 &&
      _activeWeights.every((key) => (_weightControllers[key]?.text ?? "0").isNotEmpty);

  void _showAddCriteriaDialog() {
    _newCriteriaController.clear();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.dialogRadius),
        ),
        title: Text(
          'Add New Criteria',
          style: AppTypography.sectionInnerTitle.copyWith(
            color: AppColors.textPurple,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('add-criteria-name'),
              controller: _newCriteriaController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Enter criteria name (e.g., Price, Quality)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                  borderSide: const BorderSide(color: AppColors.primary88),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.md,
                ),
              ),
              onSubmitted: (_) => _saveNewCriteria(context),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Cancel',
              style: AppTypography.smallSemibold.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => _saveNewCriteria(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary88,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
              ),
            ),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _saveNewCriteria(BuildContext context) {
    final name = _newCriteriaController.text.trim();
    if (name.isEmpty || _selectedCriteria.containsKey(name)) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _selectedCriteria[name] = false; // Not selected by default
      _priorities[name] = 0; // Weight starts at 0
    });
    Navigator.of(context).pop();
  }

  Future<String?> _showDecisionUnlock() async {
    setState(() => _showUnlockBackdrop = true);
    try {
      return await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        isDismissible: true,
        enableDrag: true,
        barrierColor: const Color(0x26000000),
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        clipBehavior: Clip.antiAlias,
        builder: (sheetContext) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _line,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Unlock your decision',
                  textAlign: TextAlign.center,
                  style: AppTypography.sectionTitle.copyWith(
                    color: _heading,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Sign in to compare your options, calculate results based on your priorities, and save your decisions.',
                  textAlign: TextAlign.center,
                  style: _small(color: _ink).copyWith(height: 1.45),
                ),
                const SizedBox(height: 18),
                _unlockBenefit('Side-by-side specs with stronger values marked'),
                const SizedBox(height: 10),
                _unlockBenefit('A score and ranking based on your priorities'),
                const SizedBox(height: 10),
                _unlockBenefit('Decision history and what-if simulation'),
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop('/login'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary88,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 48),
                    shape: const StadiumBorder(),
                  ),
                  child: Text('Sign In', style: _small(
                    color: Colors.white, weight: FontWeight.w700,
                  ).copyWith(fontSize: 14)),
                ),
                const SizedBox(height: 9),
                OutlinedButton(
                  onPressed: () => Navigator.of(sheetContext).pop('/register'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _heading,
                    minimumSize: const Size(0, 48),
                    side: const BorderSide(color: AppColors.primary88, width: 1.3),
                    shape: const StadiumBorder(),
                  ),
                  child: Text('Create Account', style: _small(
                    color: _heading, weight: FontWeight.w600,
                  ).copyWith(fontSize: 14)),
                ),
                const SizedBox(height: 3),
                TextButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: Text('Not now', style: _small(
                    color: AppColors.primary88, weight: FontWeight.w600,
                  )),
                ),
              ],
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _showUnlockBackdrop = false);
    }
  }

  Widget _unlockBenefit(String label) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Container(
        width: 25,
        height: 25,
        decoration: const BoxDecoration(
          color: Color(0xFFE0F3E7),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check_rounded, size: 15, color: Color(0xFF43875A)),
      ),
      const SizedBox(width: 11),
      Expanded(child: Text(label, style: _small(color: _heading).copyWith(height: 1.35))),
    ],
  );

  TextStyle _small({Color color = _ink, FontWeight weight = FontWeight.w400}) =>
      AppTypography.small.copyWith(color: color, fontSize: 12, fontWeight: weight);

  /// Guest cannot save decision without login — show authentication gate
  Future<void> _makeDecision() async {
    // Authentication gate: guest must login first
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) {
      if (_openingGate) return;
      _openingGate = true;
      try {
        final route = await _showDecisionUnlock();
        if (!mounted || route == null) return;
        await Navigator.of(context).pushNamed(route);
      } finally {
        _openingGate = false;
      }
      return;
    }

    if (_selectedOptions.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add at least two options before making a decision.'),
          backgroundColor: AppColors.error80,
        ),
      );
      return;
    }

    if (!_isPriorityTotalValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Total priority must equal 100%!'),
          backgroundColor: AppColors.error80,
        ),
      );
      return;
    }

    final shouldCalculate = await showDialog<bool>(
      context: context,
      builder: (_) => _DecisionReviewDialog(
        category: _selectedCategory,
        subcategory: _selectedSubcategory,
        options: List.unmodifiable(_selectedOptions.map(_optionName)),
        criteria: Map.unmodifiable(_selectedCriteria),
        priorities: Map.unmodifiable(_activePriorities),
        totalPriority: _totalPriority,
      ),
    );
    if (shouldCalculate != true || !mounted) return;

    final calculationComplete = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _ProcessingDecisionDialog(),
    );
    if (calculationComplete != true || !mounted) return;

    // Kunci kuota dibuat sekali untuk hasil keputusan ini, lalu dipakai ulang
    // oleh layar hasil dan semua simulasi What-If.
    final decisionKey = newDecisionKey();

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          decisionKey: decisionKey,
          category: _selectedCategory ?? 'Technology',
          subcategory: _selectedSubcategory ?? 'Laptop',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      enabled: _showUnlockBackdrop,
      imageFilter: ImageFilter.blur(sigmaX: 3.0, sigmaY: 3.0),
      child: MobileBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          leading: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back, color: AppColors.textPurple),
          ),
          title: Text(
            'Create New Decision',
            style: AppTypography.sectionTitle.copyWith(
              color: AppColors.textPurple,
              fontWeight: FontWeight.w800,
            ),
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Subtitle
              Text(
                'Make a Decision: Select the options you want to compare and set your priorities based on your needs.',
                style: AppTypography.small.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xxl),

              // 1. Choose Category
              _buildSectionTitle('Choose Category'),
              const SizedBox(height: AppSpacing.md),
              _buildCategoryCards(),
              const SizedBox(height: AppSpacing.xxl),

              // 2. Choose Subcategory
              if (_selectedCategory != null) ...[
                _buildSectionTitle('Choose Subcategory'),
                const SizedBox(height: AppSpacing.md),
                _buildSubcategoryChips(),
                const SizedBox(height: AppSpacing.xxl),
              ],

              // 3. Options Compared
              KeyedSubtree(
                key: _optionsSectionKey,
                child: _buildSectionTitle('Options Compared'),
              ),
              const SizedBox(height: AppSpacing.md),
              _buildOptionsSection(),
              const SizedBox(height: AppSpacing.xxl),

              // 4. Criteria
              if (_selectedOptions.isNotEmpty) ...[
              _buildSectionTitle('Criteria'),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Suggested criteria for comparing your options:',
                style: AppTypography.small.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _buildCriteriaCheckboxes(),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton(
                  onPressed: _showAddCriteriaDialog,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFA99ACD), width: 1.3),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.buttonRadius,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.add,
                        size: 20,
                        color: AppColors.textPurple,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Add Criteria',
                        style: AppTypography.buttonMedium.copyWith(
                          color: AppColors.textPurple,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              ],
              // 5. Set Priorities
              if (_selectedOptions.isNotEmpty && _activeWeights.isNotEmpty) ...[
              _buildSectionTitle('Set Priorities'),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Enter a percentage for each criterion (0–100). The total must equal 100%.',
                style: AppTypography.small.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _buildPriorityInputs(),
              const SizedBox(height: AppSpacing.xxl),

              // 6. Make a Decision Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _makeDecision,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDark,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.buttonRadius,
                      ),
                    ),
                  ),
                  child: Text(
                    'Make a Decision',
                    style: AppTypography.buttonLarge,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              ],
            ],
          ),
        ),
        bottomNavigationBar: GuestBottomNavigation(
          selectedIndex: -1,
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
      ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTypography.sectionTitle.copyWith(color: AppColors.textPurple),
    );
  }

  Widget _buildCategoryCards() {
    if (_loadingCategories) return const Center(child: CircularProgressIndicator());
    if (_categoryError) return _loadError('Unable to load categories.', _loadCategories);
    if (_subcategories.isEmpty) return const Text('No categories available.');
    return LayoutBuilder(builder: (context, constraints) => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _subcategories.keys.map((category) {
        final isSelected = _selectedCategory == category;
        return SizedBox(
          width: (constraints.maxWidth - 16) / 3,
          child: Padding(
            padding: EdgeInsets.zero,
            child: _CategoryCard(
              label: category,
              iconAsset: _categoryIcons[category] ?? '',
              isSelected: isSelected,
              onTap: () => _selectCategory(category),
            ),
          ),
        );
      }).toList(),
    ));
  }

  Widget _buildSubcategoryChips() {
    final subcategories = _subcategories[_selectedCategory] ?? [];
    if (subcategories.isEmpty) return const Text('No subcategories available.');
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: subcategories.map((sub) {
        final isSelected = _selectedSubcategory == sub;
        return _SubcategoryChip(
          label: sub,
          isSelected: isSelected,
          onTap: () => _selectSubcategory(sub),
        );
      }).toList(),
    );
  }

  Widget _loadError(String message, Future<void> Function() retry) {
    return Column(children: [Text(message), TextButton(onPressed: retry, child: const Text('Retry'))]);
  }

  String _catalogPrice(KatalogItem item) {
    final price = item.harga;
    if (price == null || !price.isFinite || price < 0) return 'Not available';
    final currency = (item.mataUang ?? '').trim();
    final number = price.toStringAsFixed(price % 1 == 0 ? 0 : 2);
    if (const {'idr', 'rp', 'rp.'}.contains(currency.toLowerCase())) {
      final parts = number.split('.');
      final whole = parts.first.replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.',
      );
      return 'Rp $whole${parts.length > 1 ? ',${parts[1]}' : ''}';
    }
    return currency.isEmpty ? '$number (currency unspecified)' : '$currency $number';
  }

  String _detailValue(dynamic value) {
    if (value == null) return '';
    if (value is List) {
      return value.map(_detailValue).where((v) => v.isNotEmpty).join('; ');
    }
    if (value is Map) {
      return value.entries.map((e) {
        final text = _detailValue(e.value);
        return text.isEmpty ? '' : '${e.key}: $text';
      }).where((v) => v.isNotEmpty).join('; ');
    }
    final text = value.toString().trim();
    return const {'', 'null', 'n/a', 'unknown', '-', 'not available'}
        .contains(text.toLowerCase()) ? '' : text;
  }

  Widget _optionSummary(KatalogItem item, {bool selected = false}) {
    final brand = (item.brand ?? '').trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(item.namaPilihan, style: AppTypography.body.copyWith(
          color: selected ? AppColors.primary88 : AppColors.textPrimary,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        )),
        const SizedBox(height: 4),
        Text([if (brand.isNotEmpty) brand, _catalogPrice(item)].join(' · '),
          style: AppTypography.small.copyWith(color: AppColors.textSecondary)),
      ],
    );
  }

  String _detailKey(String key) {
    final normalized = key.trim().toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '_');
    return const {'colors': 'color', 'sizes': 'size', 'harga': 'price'}[normalized] ?? normalized;
  }

  String _detailLabel(String key) => key.split('_').map((word) {
    if (word.isEmpty) return '';
    if (const {'ram', 'vram', 'cpu', 'gpu', 'tdp', 'ssd', 'hdd'}.contains(word)) {
      return word.toUpperCase();
    }
    return '${word[0].toUpperCase()}${word.substring(1)}';
  }).join(' ');

  String _detailComparison(String value) => value.toLowerCase()
      .replaceAll(RegExp(r'\s+'), '').replaceAll(RegExp(r'[;,.]+$'), '');

  String _displayDetail(String key, String value) {
    if (key == 'color') {
      return value.split(';').map((part) {
        final text = part.trim();
        if (text.isEmpty || text != text.toUpperCase()) return text;
        return text.toLowerCase().split(' ').map((word) => word.isEmpty
            ? word : '${word[0].toUpperCase()}${word.substring(1)}').join(' ');
      }).join('; ');
    }
    if (key == 'fit' && value.toLowerCase() == 'relaxed fit') return 'Relaxed Fit';
    return value;
  }

  Widget _detailRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(flex: 2, child: Text(label, style: AppTypography.small.copyWith(color: AppColors.textSecondary))),
      const SizedBox(width: 12),
      Expanded(flex: 3, child: Text(value, style: AppTypography.body)),
    ]),
  );

  IconData _keyDetailIcon(String key) {
    switch (key) {
      case 'type': return Icons.category_outlined;
      case 'fit': case 'weight': case 'screen_size': return Icons.straighten;
      case 'gender': return Icons.person_outline;
      case 'material': return Icons.layers_outlined;
      case 'processor': case 'cpu': case 'gpu': case 'cores': case 'threads': return Icons.memory;
      case 'ram': case 'vram': case 'storage': case 'memory': return Icons.storage;
      case 'display': case 'resolution': case 'panel_type': return Icons.monitor;
      case 'battery': case 'battery_life': return Icons.battery_std;
      case 'duration': case 'workload': case 'clock_speed': return Icons.schedule;
      case 'certificate': case 'accreditation': return Icons.verified_outlined;
      case 'level': case 'degree': case 'program': return Icons.school_outlined;
      case 'location': return Icons.location_on_outlined;
      default: return Icons.info_outline;
    }
  }

  Widget _keyDetailTile(String key, String value) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(_keyDetailIcon(key), size: 16, color: AppColors.primary88),
        const SizedBox(width: 5),
        Expanded(child: Text(_detailLabel(key), style: _small(color: AppColors.textSecondary))),
      ]),
      const SizedBox(height: 5),
      Text(value, style: _small(color: AppColors.textPrimary, weight: FontWeight.w600)),
    ]),
  );

  Color? _variantSwatch(String value) => const <String, Color>{
    'brown': Color(0xFF88634C), 'white': Colors.white,
    'dark gray': Color(0xFF555555), 'black': Color(0xFF202020),
    'light blue': Color(0xFFADC7DF), 'red': Colors.red,
    'blue': Colors.blue, 'green': Colors.green, 'beige': Color(0xFFD9C9AE),
    'gray': Colors.grey, 'pink': Colors.pink, 'yellow': Colors.yellow,
  }[value.trim().toLowerCase()];

  Widget _variantDetails(String key, String value) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(key == 'size' ? 'Available sizes' : 'Available colors', style: _small(color: AppColors.textSecondary, weight: FontWeight.w600)),
      const SizedBox(height: 6),
      Wrap(spacing: 5, runSpacing: 5, children: [
        for (final part in value.split(';').map((v) => v.trim()).where((v) => v.isNotEmpty).toSet())
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(7)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (key == 'color' && _variantSwatch(part) != null) ...[
                Container(width: 10, height: 10, decoration: BoxDecoration(color: _variantSwatch(part), shape: BoxShape.circle, border: Border.all(color: AppColors.border))),
                const SizedBox(width: 5),
              ],
              Flexible(child: Text(part, style: _small(color: AppColors.textPrimary))),
            ]),
          ),
      ]),
    ]),
  );

  Widget _buildInlineDetails(KatalogItem item) {
    final source = item.sourceLabel;
    final checked = item.priceCheckedAt;
    final price = _catalogPrice(item);
    final note = _detailValue(item.priceNote);
    final url = _detailValue(item.sourceProductUrl ?? item.sumberUrl);
    final details = <String, String>{};
    final additional = <String>[];
    void addAdditional(String text) {
      if (!additional.any((v) => _detailComparison(v) == _detailComparison(text))) additional.add(text);
    }
    for (final entry in item.atribut.entries) {
      final key = _detailKey(entry.key);
      final value = _detailValue(entry.value);
      if (value.isEmpty) continue;
      if (key == 'price' && _detailComparison(value) == _detailComparison(price)) continue;
      if (details.containsKey(key)) {
        if (_detailComparison(details[key]!) != _detailComparison(value)) addAdditional('${_detailLabel(key)}: $value');
      } else {
        details[key] = value;
      }
    }
    // Split only at labelled field boundaries, preserving semicolon lists.
    final specs = _detailValue(item.spesifikasi);
    for (final segment in specs.split(RegExp(r';\s*(?=[A-Za-z][A-Za-z0-9 _/-]{0,45}:)'))) {
      final text = segment.trim();
      if (text.isEmpty) continue;
      final colon = text.indexOf(':');
      if (colon > 0 && colon < 46) {
        final key = _detailKey(text.substring(0, colon));
        final value = text.substring(colon + 1).trim();
        if (key == 'price' && _detailComparison(value) == _detailComparison(price)) continue;
        if (details.containsKey(key) && _detailComparison(details[key]!) == _detailComparison(value)) continue;
      }
      addAdditional(text);
    }
    final preferred = <String, List<String>>{
      'Laptop': ['processor', 'cpu', 'ram', 'storage', 'display', 'battery_life', 'weight'],
      'Smartphone': ['processor', 'ram', 'storage', 'display', 'battery', 'camera'],
      'Tablet': ['processor', 'ram', 'storage', 'display', 'battery', 'weight'],
      'Monitor': ['screen_size', 'resolution', 'panel_type', 'refresh_rate', 'response_time'],
      'Gaming PC': ['processor', 'cpu', 'gpu', 'ram', 'storage'],
      'Processor': ['socket', 'cores', 'threads', 'clock_speed', 'tdp'],
      'Graphics Card': ['gpu', 'vram', 'memory', 'clock_speed', 'tdp'],
      'Course': ['duration', 'level', 'format', 'language', 'certificate', 'workload'],
      'Certification': ['duration', 'level', 'validity', 'format', 'exam_fee'],
      'Bootcamp': ['duration', 'format', 'level', 'learning_track', 'certificate'],
      'University': ['degree', 'program', 'major', 'location', 'accreditation', 'duration'],
      'Training Program': ['duration', 'format', 'level', 'certificate', 'language'],
    }[item.namaSubKategori] ?? (item.namaKategori == 'Fashion'
        ? ['type', 'fit', 'gender', 'material', 'size', 'color']
        : <String>[]);
    final keys = <String>[
      for (final key in preferred) if (details.containsKey(key)) key,
    ];
    final remaining = details.keys.where((key) => !keys.contains(key)).toList();
    // Unknown schemas still get a short preview, without dropping other data.
    if (keys.isEmpty) {
      keys.addAll(remaining.take(4));
      remaining.removeWhere(keys.contains);
    }
    final extraKeys = [...keys.skip(6), ...remaining];
    final keyDetails = keys.take(6).toList();
    final added = _selectedOptions.contains(item.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 20),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Catalogue price', style: _small(color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            Text(price, style: AppTypography.sectionTitle.copyWith(color: AppColors.textPurple)),
            if (price != 'Not available') ...[
              const SizedBox(height: 5),
              Row(children: [
                Icon(item.hasVerifiedPrice ? Icons.verified_outlined : Icons.info_outline,
                  size: 16, color: item.hasVerifiedPrice ? AppColors.success80 : AppColors.textSecondary),
                const SizedBox(width: 5),
                Expanded(child: Text(item.hasVerifiedPrice ? 'Verified catalogue price' : 'Unverified catalogue price', style: _small(color: item.hasVerifiedPrice ? AppColors.success80 : AppColors.textSecondary))),
              ]),
            ],
            if (source != null || checked != null || note.isNotEmpty || url.isNotEmpty) const Divider(height: 18),
            if (source != null) _detailRow('Source', source),
            if (checked != null) _detailRow('Last checked', '${checked.day.toString().padLeft(2, '0')}/${checked.month.toString().padLeft(2, '0')}/${checked.year}'),
            if (note.isNotEmpty) Text(note, style: _small(color: AppColors.textSecondary)),
            if (url.isNotEmpty) TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: url));
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Source link copied.')));
              }, icon: const Icon(Icons.copy, size: 15), label: const Text('Copy source link'),
            ),
          ]),
        ),
        if (keyDetails.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text('Key details', style: AppTypography.smallSemibold),
          const SizedBox(height: 8),
          LayoutBuilder(builder: (context, constraints) {
            final width = constraints.maxWidth < 210 ? constraints.maxWidth : (constraints.maxWidth - 8) / 2;
            return Wrap(spacing: 8, runSpacing: 8, children: [
              for (final key in keyDetails.where((k) => item.namaKategori != 'Fashion' || (k != 'size' && k != 'color')))
                SizedBox(width: width, child: _keyDetailTile(key, _displayDetail(key, details[key]!))),
            ]);
          }),
          for (final key in keyDetails.where((k) => item.namaKategori == 'Fashion' && (k == 'size' || k == 'color')))
            _variantDetails(key, _displayDetail(key, details[key]!)),
        ],
        if (extraKeys.isNotEmpty || additional.isNotEmpty)
          ExpansionTile(
            key: ValueKey('extra-${item.id}'),
            tilePadding: EdgeInsets.zero,
            title: Text('More details', style: AppTypography.smallSemibold),
            children: [
              for (final key in extraKeys) _detailRow(_detailLabel(key), _displayDetail(key, details[key]!)),
              for (final text in additional) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(text, style: AppTypography.small)),
            ],
          ),
        if (keyDetails.isEmpty && extraKeys.isEmpty && additional.isEmpty)
          const Text('No additional specifications available.'),
        const SizedBox(height: 8),
        if (added)
          OutlinedButton(
            onPressed: _selectAnotherOption,
            child: const Text('Select another option'),
          )
        else FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary88, foregroundColor: Colors.white, minimumSize: const Size(0, 44)),
          onPressed: () {
            _addOption(item.id);
            final messenger = ScaffoldMessenger.of(context);
            messenger.hideCurrentSnackBar();
            messenger.showSnackBar(const SnackBar(content: Text('Option added to comparison.'), backgroundColor: AppColors.success80));
          },
          icon: const Icon(Icons.add_circle_outline, size: 18),
          label: const Text('Add Option'),
        ),
      ],
    );
  }

  void _selectAnotherOption() {
    setState(() {
      _expandedOption = null;
      _selectedOnly = false;
      _searchController.clear();
    });
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    // Wait for the expanded card to collapse before measuring the target.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = _optionsSectionKey.currentContext;
      if (target == null) return;
      unawaited(Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOutCubic,
        alignment: 0.0,
      ));
    });
  }

  Widget _buildOptionsSection() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowLight,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enter Your Selection...',
            style: AppTypography.small.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  enabled: _selectedSubcategory != null && !_loadingOptions && !_optionsError && _items.isNotEmpty,
                  onChanged: (_) => setState(() { _selectedOnly = false; _expandedOption = null; }),
                  decoration: InputDecoration(
                    hintText: 'Search for options',
                    prefixIcon: const Icon(
                      Icons.search,
                      size: 20,
                      color: AppColors.textTertiary,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.inputRadius,
                      ),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.inputRadius,
                      ),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.inputRadius,
                      ),
                      borderSide: const BorderSide(color: AppColors.primary88),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          if (_selectedSubcategory == null)
            _optionsPlaceholder(_selectedCategory == null
                ? 'Choose a category and subcategory to explore available options.'
                : 'Choose a subcategory to explore available options.')
          else if (_loadingOptions)
            const Center(child: CircularProgressIndicator())
          else if (_optionsError)
            _loadError('Unable to load options.', _loadOptions)
          else if (_items.isEmpty)
            _optionsPlaceholder('No catalogue options available for this subcategory.')
          else ...[
          Row(children: [
            Expanded(child: Text('${_availableOptions.length} of ${_items.length} options', style: AppTypography.small.copyWith(color: AppColors.textSecondary))),
            TextButton(
              onPressed: _selectedOptions.isEmpty ? null : () => setState(() {
                _selectedOnly = !_selectedOnly;
                _expandedOption = null;
              }),
              child: Text(_selectedOnly ? 'Show all' : '${_selectedOptions.length} selected'),
            ),
          ]),
          if (_selectedOnly && _selectedOptions.isEmpty) const Text('No selected options.'),
          if (!_selectedOnly && _availableOptions.isEmpty) const Text('No matching options.'),
          for (final option in (_selectedOnly ? _selectedOptions : _availableOptions))
            _buildOptionCard(option),
          ],

        ],
      ),
    );
  }

  Widget _optionsPlaceholder(String message) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
    decoration: BoxDecoration(
      color: const Color(0xFFF6F3FB),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFE5DFF0)),
    ),
    child: Column(children: [
      const Icon(Icons.inventory_2_outlined, color: AppColors.primary88, size: 32),
      const SizedBox(height: 12),
      Text(message, textAlign: TextAlign.center,
        style: AppTypography.small.copyWith(color: AppColors.textSecondary)),
    ]),
  );

  Widget _buildOptionCard(String option) {
    final item = _items[option]!;
    final added = _selectedOptions.contains(option);
    final expanded = _expandedOption == option;
    return Container(
      key: ValueKey(option),
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: added || expanded ? AppColors.primary20 : Colors.white,
        borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
        border: Border.all(color: added || expanded ? AppColors.primary88 : AppColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
          onTap: () => setState(() => _expandedOption = expanded ? null : option),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _optionSummary(item, selected: added || expanded),
                if (added) ...[
                  const SizedBox(height: 5),
                  Row(children: [
                    const Icon(Icons.check_circle, color: AppColors.success80, size: 15),
                    const SizedBox(width: 5),
                    Expanded(child: Text('Added to comparison', style: AppTypography.small.copyWith(color: AppColors.success80))),
                  ]),
                ],
              ])),
              if (added) IconButton(
                tooltip: 'Remove option',
                onPressed: () => _removeOption(option),
                icon: const Icon(Icons.delete_outline, color: AppColors.error80, size: 19),
              ) else Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(expanded ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: expanded ? AppColors.primary88 : AppColors.textSecondary, size: 19),
              ),
            ]),
          ),
        ),
        if (expanded) Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: _buildInlineDetails(item),
        ),
      ]),
    );
  }

  Widget _buildCriteriaCheckboxes() {
    return Column(
      children: [
        ..._selectedCriteria.entries.map((entry) {
          return CheckboxListTile(
            value: entry.value,
            onChanged: (value) => _toggleCriteria(entry.key),
            title: Text(entry.key, style: AppTypography.body),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            dense: true,
            activeColor: AppColors.primary88,
            checkColor: Colors.white,
            side: const BorderSide(color: Color(0xFF9182AD), width: 1.5),
          );
        }),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }

  Widget _buildPriorityInputs() {
    final keys = _activeWeights;
    final total = _totalPriority;
    final valid = _isPriorityTotalValid;
    final statusColor = valid ? AppColors.success80 : const Color(0xFF98602D);
    final message = keys.isEmpty ? 'Select a criterion first.' :
        valid ? 'Your priorities are balanced.' :
        total > 100 ? 'Reduce your weight by ${_weightLabel(total - 100)}%.' :
        total < 100 ? '${_weightLabel(100 - total)}% remaining to reach 100%.' :
        'Enter a weight for every selected criterion.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: keys.isEmpty ? null : _splitEvenly,
            icon: const Icon(Icons.balance, size: 17),
            label: const Text('Split evenly'),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary88),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(children: [
            for (final key in keys) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  Expanded(child: Text(key, style: AppTypography.body)),
                  const SizedBox(width: 12),
                  SizedBox(width: 100, child: TextField(
                    key: ValueKey('priority-$key'),
                    controller: _weightControllers.putIfAbsent(key, () =>
                        TextEditingController(text: _weightLabel(_priorities[key] ?? 0))),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textAlign: TextAlign.end,
                    style: AppTypography.body.copyWith(color: AppColors.textPurple, fontWeight: FontWeight.w600),
                    inputFormatters: [TextInputFormatter.withFunction((oldValue, newValue) {
                      final text = newValue.text;
                      if (text.isEmpty) return newValue;
                      final number = double.tryParse(text);
                      return RegExp(r'^\d{1,3}(\.\d{0,2})?$').hasMatch(text) &&
                          number != null && number >= 0 && number <= 100 ? newValue : oldValue;
                    })],
                    onChanged: (value) => setState(() => _priorities[key] = double.tryParse(value) ?? 0),
                    decoration: InputDecoration(
                      isDense: true,
                      suffixText: '%',
                      filled: true,
                      fillColor: const Color(0xFFF3EFFB),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
                    ),
                  )),
                ]),
              ),
              const Divider(height: 12),
            ],
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: Text('Total weight', style: AppTypography.sectionInnerTitle)),
              Text('${_weightLabel(total)}%', style: AppTypography.sectionTitle.copyWith(color: statusColor)),
            ]),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (total / 100).clamp(0.0, 1.0).toDouble(),
                minHeight: 7,
                backgroundColor: const Color(0xFFEDE9F4),
                color: valid ? AppColors.success80 : total > 100 ? statusColor : AppColors.primary88,
              ),
            ),
            const SizedBox(height: 10),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(valid ? Icons.check_circle_outline : Icons.info_outline, size: 16, color: statusColor),
              const SizedBox(width: 7),
              Expanded(child: Text(message, style: AppTypography.small.copyWith(color: statusColor))),
            ]),
          ]),
        ),
      ],
    );
  }

  @override
  void dispose() {
    for (final controller in _weightControllers.values) {
      controller.dispose();
    }
    _searchController.dispose();
    _newCriteriaController.dispose();
    super.dispose();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sub-widgets (shared with user version)
// ─────────────────────────────────────────────────────────────────────────────

/// Category Card Widget with image asset
class _CategoryCard extends StatelessWidget {
  final String label;
  final String iconAsset;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.label,
    required this.iconAsset,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary20 : Colors.white,
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          border: Border.all(
            color: isSelected ? AppColors.primary88 : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadowLight,
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.shadowLight,
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Image.asset(
                iconAsset,
                width: 32,
                height: 32,
                errorBuilder: (context, error, stackTrace) {
                  return Icon(
                    _getFallbackIcon(label),
                    size: 32,
                    color: isSelected
                        ? AppColors.primary88
                        : AppColors.textSecondary,
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              label,
              style: AppTypography.small.copyWith(
                color: isSelected ? AppColors.primary88 : AppColors.textPrimary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  IconData _getFallbackIcon(String label) {
    switch (label) {
      case 'Technology':
        return Icons.laptop_mac;
      case 'Education':
        return Icons.school;
      case 'Fashion':
        return Icons.checkroom;
      default:
        return Icons.category;
    }
  }
}

/// Subcategory Chip Widget
class _SubcategoryChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SubcategoryChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary88 : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Colors.transparent : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.small.copyWith(
            color: isSelected ? Colors.white : AppColors.textPrimary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }


}

class _DecisionReviewDialog extends StatelessWidget {
  const _DecisionReviewDialog({
    required this.category,
    required this.subcategory,
    required this.options,
    required this.criteria,
    required this.priorities,
    required this.totalPriority,
  });

  final String? category;
  final String? subcategory;
  final List<String> options;
  final Map<String, bool> criteria;
  final Map<String, double> priorities;
  final double totalPriority;

  @override
  Widget build(BuildContext context) {
    final selectedCriteria = criteria.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 620),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: const Icon(Icons.close, color: AppColors.textPurple),
                ),
              ),
              Text(
                'Almost done! 🎉',
                style: AppTypography.smallSemibold.copyWith(
                  color: AppColors.textPurple,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Double-check your choices and priorities before MyChoice calculates your results.',
                style: AppTypography.small.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const Divider(height: 22),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ReviewSection(
                        title: 'Category',
                        child: Row(
                          children: [
                            const Icon(
                              Icons.laptop_mac,
                              size: 19,
                              color: AppColors.textPurple,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                '${category ?? 'Not selected'}  ›  ${subcategory ?? 'Not selected'}',
                                style: AppTypography.small.copyWith(
                                  color: AppColors.textPurple,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _ReviewSection(
                        title: 'Options Compared',
                        child: options.isEmpty
                            ? Text(
                                'No options selected',
                                style: AppTypography.small.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (
                                    var index = 0;
                                    index < options.length;
                                    index++
                                  )
                                    Padding(
                                      padding: const EdgeInsets.only(top: 3),
                                      child: Text(
                                        '${index + 1}. ${options[index]}',
                                        style: AppTypography.small.copyWith(
                                          color: AppColors.textPurple,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                      ),
                      const SizedBox(height: 12),
                      _ReviewSection(
                        title: 'Criteria',
                        child: Column(
                          children: [
                            for (final criterion in selectedCriteria)
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      criterion,
                                      style: AppTypography.small.copyWith(
                                        color: AppColors.textPurple,
                                      ),
                                    ),
                                    Text(
                                      '${(priorities[criterion] ?? 0).toStringAsFixed(2)}%',
                                      style: AppTypography.small.copyWith(
                                        color: AppColors.textPurple,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            const Divider(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  'Total: ${totalPriority.toInt()}%',
                                  style: AppTypography.smallSemibold.copyWith(
                                    color: AppColors.textPurple,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Edit Data'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('Start Calculation'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewSection extends StatelessWidget {
  const _ReviewSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.sectionInnerTitle.copyWith(
            fontSize: 15,
            color: AppColors.textPurple,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _ProcessingDecisionDialog extends StatefulWidget {
  const _ProcessingDecisionDialog();

  @override
  State<_ProcessingDecisionDialog> createState() =>
      _ProcessingDecisionDialogState();
}

class _ProcessingDecisionDialogState extends State<_ProcessingDecisionDialog> {
  static const _steps = [
    'Reviewing alternative data',
    'Determining criteria weights',
    'Performing normalization',
    'Calculating final scores',
  ];

  Timer? _timer;
  int _completedSteps = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 850), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _completedSteps++;
        if (_completedSteps == _steps.length) timer.cancel();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isComplete = _completedSteps == _steps.length;

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: const Icon(Icons.close, color: AppColors.textPurple),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!isComplete)
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary88,
                        ),
                      ),
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: Icon(
                        Icons.check_circle,
                        color: AppColors.success80,
                        size: 21,
                      ),
                    ),
                  Text(
                    'Processing Decisions',
                    style: AppTypography.sectionInnerTitle.copyWith(
                      color: AppColors.textPurple,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'MyChoice is comparing options based on your priorities.',
                textAlign: TextAlign.center,
                style: AppTypography.small.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 22),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: _completedSteps / _steps.length,
                  minHeight: 12,
                  backgroundColor: AppColors.primary20,
                  color: AppColors.primary88,
                ),
              ),
              const SizedBox(height: 22),
              for (var index = 0; index < _steps.length; index++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Icon(
                        index < _completedSteps
                            ? Icons.check
                            : Icons.circle_outlined,
                        size: 18,
                        color: index < _completedSteps
                            ? AppColors.textPurple
                            : AppColors.primary88,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _steps[index],
                        style: AppTypography.small.copyWith(
                          color: AppColors.textPurple,
                        ),
                      ),
                    ],
                  ),
                ),
              if (isComplete) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text('Decision Results'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
