import 'dart:async';

import 'package:flutter/material.dart';
import '../../features/alternative_management/data/datasources/alternative_datasource.dart';
import '../../features/alternative_management/domain/entities/alternative.dart';
import '../../features/category_selection/data/datasources/category_datasource.dart';
import '../../features/category_selection/domain/entities/category.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/app_spacing.dart';
import 'result_screen.dart';

/// Create New Decision Screen (MF-2 & MF-3)
/// All-in-one screen for creating a decision:
/// - Choose Category
/// - Choose Subcategory
/// - Add Options
/// - Select Criteria
/// - Set Priorities
class CreateDecisionScreen extends StatefulWidget {
  const CreateDecisionScreen({super.key, this.isPremium = false});

  final bool isPremium;

  @override
  State<CreateDecisionScreen> createState() => _CreateDecisionScreenState();
}

class _CreateDecisionScreenState extends State<CreateDecisionScreen> {
  static const _categoryIcons = <String, IconData>{
    'technology': Icons.laptop_mac,
    'education': Icons.school,
    'fashion': Icons.checkroom,
  };

  final _categoryDataSource = MockCategoryDataSource();
  final _alternativeDataSource = MockAlternativeDataSource();

  // Selected values
  Category? _selectedCategory;
  Subcategory? _selectedSubcategory;
  final List<String> _selectedOptions = [];
  List<Category> _categories = [];
  List<Alternative> _availableOptions = [];
  bool _isLoadingCategories = true;
  bool _isLoadingOptions = false;
  String? _categoryLoadError;
  String? _optionsLoadError;
  final Map<String, bool> _selectedCriteria = {
    'Price': true,
    'Performance': true,
    'Battery': true,
    'Weight': false,
    'Storage': true,
  };
  final Map<String, double> _priorities = {
    'Price': 30,
    'Performance': 35,
    'Battery': 20,
    'Storage': 15,
  };

  @override
  void initState() {
    super.initState();
    unawaited(_loadCategories());
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await _categoryDataSource.getCategories();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _isLoadingCategories = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _categoryLoadError = error.toString();
        _isLoadingCategories = false;
      });
    }
  }

  void _selectCategory(Category category) {
    setState(() {
      _selectedCategory = category;
      _selectedSubcategory = null;
      _availableOptions = [];
      _selectedOptions.clear();
      _isLoadingOptions = false;
      _optionsLoadError = null;
    });
  }

  void _selectSubcategory(Subcategory subcategory) {
    setState(() {
      _selectedSubcategory = subcategory;
      _availableOptions = [];
      _selectedOptions.clear();
      _isLoadingOptions = true;
      _optionsLoadError = null;
    });
    unawaited(_loadSubcategoryOptions(subcategory));
  }

  Future<void> _loadSubcategoryOptions(Subcategory subcategory) async {
    try {
      final options = await _alternativeDataSource.getCatalogAlternatives(
        subcategory.id,
      );
      if (!mounted || _selectedSubcategory?.id != subcategory.id) return;
      setState(() {
        _availableOptions = options;
        _isLoadingOptions = false;
      });
    } catch (error) {
      if (!mounted || _selectedSubcategory?.id != subcategory.id) return;
      setState(() {
        _optionsLoadError = error.toString();
        _isLoadingOptions = false;
      });
    }
  }

  void _addOption(String option) {
    if (_selectedOptions.contains(option)) return;
    final maxOptions = widget.isPremium ? 10 : 3;
    if (_selectedOptions.length >= maxOptions) {
      _showOptionLimitDialog(maxOptions);
      return;
    }
    setState(() {
      _selectedOptions.add(option);
    });
  }

  Future<void> _showOptionLimitDialog(int maxOptions) => showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppColors.surfaceLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primary20,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.workspace_premium_rounded,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Batas pilihan tercapai',
              style: TextStyle(
                color: AppColors.textPurple,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.isPremium
                ? 'Paket Premium dapat membandingkan maksimal '
                      '$maxOptions pilihan.'
                : 'Paket Basic hanya dapat membandingkan maksimal 3 pilihan. '
                      'Untuk menambahkan pilihan ke-4, diperlukan paket '
                      'Premium. Hapus salah satu pilihan atau upgrade ke '
                      'Premium.',
            style: const TextStyle(color: AppColors.textSecondary, height: 1.5),
          ),
          if (!widget.isPremium) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BASIC',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          '3 pilihan',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.primaryGradient,
                  ),
                ),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary20,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.primary60),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PREMIUM',
                          style: TextStyle(
                            color: AppColors.primaryDark,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Hingga 10',
                          style: TextStyle(
                            color: AppColors.textPurple,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(widget.isPremium ? 'Tutup' : 'Nanti saja'),
        ),
        if (!widget.isPremium)
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryGradient,
              foregroundColor: AppColors.textWhite,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).pushNamed('/profile/premium-plan');
            },
            child: const Text('Upgrade Premium'),
          ),
      ],
    ),
  );

  void _removeOption(String option) {
    setState(() {
      _selectedOptions.remove(option);
    });
  }

  void _toggleCriteria(String criteria) {
    setState(() {
      _selectedCriteria[criteria] = !_selectedCriteria[criteria]!;
    });
  }

  void _updatePriority(String criteria, double value) {
    setState(() {
      _priorities[criteria] = value;
    });
  }

  double get _totalPriority {
    return _priorities.values.fold(0, (sum, value) => sum + value);
  }

  Future<void> _makeDecision() async {
    if (_totalPriority != 100) {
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
        category: _selectedCategory?.name,
        subcategory: _selectedSubcategory?.name,
        options: List.unmodifiable(_selectedOptions),
        criteria: Map.unmodifiable(_selectedCriteria),
        priorities: Map.unmodifiable(_priorities),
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

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          category: _selectedCategory?.name ?? 'Technology',
          subcategory: _selectedSubcategory?.name ?? 'Laptop',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceLight,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(
          'Create New Decision',
          style: AppTypography.sectionTitle.copyWith(
            color: AppColors.textPurple,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Subtitle
            Text(
              'Make a Decision: Select the options you want to compare and set your priorities based on your personal needs',
              style: AppTypography.small.copyWith(
                color: AppColors.textSecondary,
              ),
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
            _buildSectionTitle('Options Compared'),
            const SizedBox(height: AppSpacing.md),
            _buildOptionsSection(),
            const SizedBox(height: AppSpacing.xxl),

            // 4. Criteria
            _buildSectionTitle('Criteria'),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Suggested criteria for comparing your options',
              style: AppTypography.small.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildCriteriaCheckboxes(),
            const SizedBox(height: AppSpacing.xxl),

            // 5. Set Priorities
            _buildSectionTitle('Set Priorities'),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Determine how important each criterion is. The total weight must add up to 100%',
              style: AppTypography.small.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildPrioritySliders(),
            const SizedBox(height: AppSpacing.md),
            _buildTotalPriority(),
            const SizedBox(height: AppSpacing.xxl),

            // 6. Make a Decision Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _makeDecision,
                child: Text(
                  'Make a Decision',
                  style: AppTypography.buttonLarge,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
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
    if (_isLoadingCategories) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_categoryLoadError != null) {
      return Text(
        'Could not load categories: $_categoryLoadError',
        style: const TextStyle(color: AppColors.error80),
      );
    }

    return Row(
      children: _categories.map((category) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: _CategoryCard(
              label: category.name,
              icon: _categoryIcons[category.id] ?? Icons.category_rounded,
              isSelected: _selectedCategory?.id == category.id,
              onTap: () => _selectCategory(category),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSubcategoryChips() {
    final subcategories =
        _selectedCategory?.subcategories ?? const <Subcategory>[];
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: subcategories.map((subcategory) {
        final isSelected = _selectedSubcategory?.id == subcategory.id;
        return _SubcategoryChip(
          label: subcategory.name,
          isSelected: isSelected,
          onTap: () => _selectSubcategory(subcategory),
        );
      }).toList(),
    );
  }

  Widget _buildOptionsSection() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enter Your Selection...',
            style: AppTypography.small.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),

          // Search field
          TextField(
            decoration: InputDecoration(
              hintText: 'Search for options',
              prefixIcon: const Icon(Icons.search, size: 20),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          if (_selectedSubcategory == null)
            Text(
              _selectedCategory == null
                  ? 'Choose a category and subcategory to see matching options.'
                  : 'Choose a subcategory to see matching options.',
              style: AppTypography.small.copyWith(
                color: AppColors.textSecondary,
              ),
            )
          else if (_isLoadingOptions)
            const Center(child: CircularProgressIndicator())
          else if (_optionsLoadError != null)
            Text(
              'Could not load options: $_optionsLoadError',
              style: const TextStyle(color: AppColors.error80),
            )
          else if (_availableOptions.isEmpty)
            Text(
              'No catalog options are available for '
              '${_selectedSubcategory!.name}.',
              style: AppTypography.small.copyWith(
                color: AppColors.textSecondary,
              ),
            )
          else
            ..._availableOptions.map((option) {
              final isAdded = _selectedOptions.contains(option.name);
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(option.name, style: AppTypography.body),
                    ),
                    TextButton(
                      onPressed: isAdded ? null : () => _addOption(option.name),
                      child: Text(
                        isAdded ? 'Added' : '+ Add',
                        style: AppTypography.smallSemibold.copyWith(
                          color: isAdded
                              ? AppColors.textTertiary
                              : AppColors.primary88,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),

          // Selected options count
          if (_selectedOptions.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.primary20,
                borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
              ),
              child: Text(
                'Options Compared (${_selectedOptions.length})',
                style: AppTypography.sectionInnerTitle.copyWith(
                  color: AppColors.primary88,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Selected options with remove button
            ..._selectedOptions.map((option) {
              return Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        option,
                        style: AppTypography.sectionInnerTitle,
                      ),
                    ),
                    IconButton(
                      onPressed: () => _removeOption(option),
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppColors.error80,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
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
          );
        }),
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () {
              // TODO: Add custom criteria
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Add criteria coming soon')),
              );
            },
            icon: const Icon(Icons.add, size: 20),
            label: Text('Add Criteria', style: AppTypography.buttonMedium),
          ),
        ),
      ],
    );
  }

  Widget _buildPrioritySliders() {
    return Column(
      children: _priorities.entries.map((entry) {
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(entry.key, style: AppTypography.sectionInnerTitle),
                  Text(
                    '${entry.value.toInt()}%',
                    style: AppTypography.sectionInnerTitle.copyWith(
                      color: AppColors.primary88,
                    ),
                  ),
                ],
              ),
              Slider(
                value: entry.value,
                min: 0,
                max: 100,
                divisions: 20,
                onChanged: (value) => _updatePriority(entry.key, value),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTotalPriority() {
    final isValid = _totalPriority == 100;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: isValid ? AppColors.success20 : AppColors.error20,
        borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
        border: Border.all(
          color: isValid ? AppColors.success80 : AppColors.error80,
          width: 2,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Total',
            style: AppTypography.sectionTitle.copyWith(
              color: isValid ? AppColors.success80 : AppColors.error80,
            ),
          ),
          Text(
            '${_totalPriority.toInt()}%',
            style: AppTypography.sectionTitle.copyWith(
              color: isValid ? AppColors.success80 : AppColors.error80,
            ),
          ),
        ],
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
                                      '${(priorities[criterion] ?? 0).toInt()}%',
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

/// Category Card Widget
class _CategoryCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.label,
    required this.icon,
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
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 40,
              color: isSelected ? AppColors.primary88 : AppColors.textSecondary,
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
          color: isSelected ? AppColors.primaryDark : Colors.white,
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
