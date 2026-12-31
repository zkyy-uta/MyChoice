import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mychoice_app/core/theme/app_colors.dart';
import 'package:mychoice_app/core/theme/app_typography.dart';
import 'package:mychoice_app/core/theme/app_spacing.dart';
import 'package:mychoice_app/core/widgets/bottom_navigation.dart';
import 'package:mychoice_app/core/widgets/mobile_background.dart';
import 'package:mychoice_app/core/widgets/basic_daily_decision_limit_dialog.dart';
import 'package:mychoice_app/core/utils/decision_key.dart';
import 'package:mychoice_app/features/alternative_management/domain/entities/alternative.dart';
import 'package:mychoice_app/features/alternative_management/domain/repositories/personal_alternative_repository.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/criteria_selection/domain/repositories/personal_criteria_repository.dart';
import 'package:mychoice_app/features/criteria_selection/domain/services/criterion_classifier.dart';
import 'package:mychoice_app/features/criteria_selection/domain/services/criterion_data_type_classifier.dart';
import 'package:mychoice_app/features/criteria_selection/domain/services/subcategory_defaults.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_criterion.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_item.dart';
import 'package:mychoice_app/features/katalog/domain/repositories/katalog_repository.dart';
import 'package:mychoice_app/features/katalog/presentation/catalog_presentation.dart';
import 'package:mychoice_app/features/decision_history/presentation/providers/decision_history_provider.dart';
import 'package:mychoice_app/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:mychoice_app/features/guided_tour/guided_tour_controller.dart';
import 'package:mychoice_app/features/guided_tour/guided_tour_target.dart';
import 'package:mychoice_app/features/decision_engine/data/datasources/saw_calculator.dart';
import 'package:mychoice_app/features/decision_engine/data/repositories/decision_engine_repository_impl.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/saw_computation.dart';
import 'package:mychoice_app/features/decision_engine/domain/services/criterion_analysis_policy.dart';
import 'package:mychoice_app/features/decision_engine/domain/services/learning_method_info.dart';
import 'package:mychoice_app/features/decision_engine/domain/services/preference_info.dart';
import 'package:mychoice_app/features/decision_engine/domain/services/saw_input_builder.dart';
import 'package:mychoice_app/features/decision_engine/domain/services/value_mapping_engine.dart';
import 'package:provider/provider.dart';
import '../history/history_detail_screen.dart';
import '../history/history_sample_data.dart';
import 'result_screen.dart';

/// Menskalakan bobot awal kriteria agar totalnya tepat 100% tanpa mengubah
/// rasio. Bila semua bobot nol, bobot dibagi rata. Nilai dibulatkan ke 1
/// desimal dan sisa pembulatan ditaruh di kriteria terakhir.
Map<String, double> normalizeInitialWeights(Map<String, double> weights) {
  if (weights.isEmpty) return const {};
  final keys = weights.keys.toList();
  final total = weights.values
      .where((value) => value > 0)
      .fold<double>(0, (sum, value) => sum + value);
  final result = <String, double>{};
  var running = 0.0;
  for (var i = 0; i < keys.length; i++) {
    final key = keys[i];
    final value = i == keys.length - 1
        ? double.parse((100 - running).toStringAsFixed(1))
        : total > 0
            ? double.parse(
                (((weights[key] ?? 0) > 0 ? (weights[key] ?? 0) : 0) /
                        total *
                        100)
                    .toStringAsFixed(1),
              )
            : double.parse((100 / keys.length).toStringAsFixed(1));
    result[key] = value;
    running += value;
  }
  return result;
}

/// Create New Decision Screen (MF-2 & MF-3)
/// For authenticated users only — full access to create and save decisions.
class CreateDecisionScreen extends StatefulWidget {
  const CreateDecisionScreen({
    super.key,
    this.isPremium = false,
    this.initialCategory,
    this.initialSubcategory,
    this.initialOptions,
    this.initialPriorities,
    this.initialCriteria,
    this.initialSpecs,
    this.initialDraftId,
    this.initialTitle,
    this.initialStepName,
  });

  final bool isPremium;
  final String? initialCategory;
  final String? initialSubcategory;
  final List<String>? initialOptions;
  final Map<String, double>? initialPriorities;
  final Map<String, bool>? initialCriteria;

  /// Spesifikasi awal untuk opsi yang diberikan lewat [initialOptions].
  /// Dipakai saat opsi belum ada di katalog, mis. dari layar lain atau test.
  final Map<String, Map<String, String>>? initialSpecs;

  /// ID draft yang dilanjutkan lewat Resume. Dipakai agar penyimpanan draft
  /// memperbarui baris yang sama, bukan membuat baris baru.
  final String? initialDraftId;
  final String? initialTitle;
  final String? initialStepName;

  @override
  State<CreateDecisionScreen> createState() => _CreateDecisionScreenState();
}

class _CreateDecisionScreenState extends State<CreateDecisionScreen> {
  static const int _maxComparedCriteria = 6;

  /// Maximum number of options the current plan may compare at once.
  /// Basic: 3, Premium: 10.
  int get _maxOptions => widget.isPremium ? 10 : 3;

  // Selected values
  String? _selectedCategory;
  String? _selectedSubcategory;
  final List<String> _selectedOptions = [];
  final Set<String> _tappedOptions =
      {}; // Options user tapped to select (before adding)
  final TextEditingController _newCriteriaController = TextEditingController();
  final Map<String, bool> _selectedCriteria = {};
  final Map<String, double> _priorities = {};
  // Preferensi pengguna untuk kriteria categorical, mis.
  // {'Learning Method': 'Online', 'Material': 'Genuine Leather'}.
  final Map<String, String> _preferences = {};
  // Numeric priority inputs (mobile-friendly, no dragging).
  final Map<String, TextEditingController> _priorityControllers = {};
  final List<String> _personalCriteria = [];
  bool _isLoadingPersonalCriteria = false;
  bool _isSavingPersonalCriteria = false;
  bool _isCheckingDailyDecisionLimit = false;
  String? _personalCriteriaError;
  String? _draftId;
  String? _savedTitle;
  bool _preserveCriteriaOnCatalogLoad = false;
  final GlobalKey _subcategorySectionKey = GlobalKey();

  // Manual option input (user-typed option not found in catalog)
  final TextEditingController _manualOptionController = TextEditingController();
  final List<Alternative> _personalOptions = [];
  bool _isLoadingPersonalOptions = false;
  bool _isSavingPersonalOption = false;
  String? _personalOptionsError;

  // Option specifications loaded from alternatives_catalog.json
  final Map<String, Map<String, String>> _optionSpecs = {};
  final Map<String, List<String>> _bundledOptionsBySubcategory = {};

  // Catalog rows from Supabase (`catalog_options`) for the selected
  // subcategory, keyed by the normalized option name. Detail panel reads
  // specifications, attributes and price from here.
  final Map<String, KatalogItem> _catalogItems = {};
  bool _isLoadingCatalogOptions = false;
  String? _catalogOptionsError;

  // Criteria rows from the Supabase `criteria` table for the selected
  // subcategory. These win over `SubcategoryDefaults` so the labels in the app
  // are the same labels the catalog values are stored under.
  final List<KatalogCriterion> _catalogCriteria = [];

  // Detail panel for the option the user tapped, plus the scroll controller
  // used to bring that panel into view.
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _optionDetailKey = GlobalKey();
  final GlobalKey _optionsListKey = GlobalKey();
  String? _detailOption;

  // Search, filter, and sort state for the Education/Fashion catalogue.
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _catalogOptionsScrollController = ScrollController();
  String _searchQuery = '';
  String? _sortBy;
  final Map<String, String> _activeFilters = {};
  final Map<String, int> _subcategoryCounts = {};
  // Subkategori per kategori dari database agar daftar kartu ikut berubah
  // saat isi tabel `subcategories` berubah.
  final Map<String, List<String>> _catalogSubcategoriesByCategory = {};
  String? _selectedVariantSize;
  String? _selectedVariantColor;

  // Default criteria and priorities live in SubcategoryDefaults so the
  // template migration can be tested against the same numbers.
  Map<String, List<String>> get _defaultCriteriaBySubcategory =>
      SubcategoryDefaults.criteriaBySubcategory;

  Map<String, Map<String, double>> get _defaultPrioritiesBySubcategory =>
      SubcategoryDefaults.prioritiesBySubcategory;

  @override
  void initState() {
    super.initState();
    _draftId = widget.initialDraftId;
    _savedTitle = widget.initialTitle;
    final initialCriteria = widget.initialCriteria;
    final hasInitialCriteria =
        initialCriteria != null && initialCriteria.isNotEmpty;
    if (widget.initialCategory != null) {
      _selectedCategory = widget.initialCategory;
    }
    if (widget.initialSubcategory != null) {
      _selectedSubcategory = widget.initialSubcategory;
      if (hasInitialCriteria) {
        // Resume: keep the saved criteria and weights from the draft. The
        // catalog load below must not replace them with defaults.
        _preserveCriteriaOnCatalogLoad = true;
      } else {
        _applyCriteriaForSubcategory(widget.initialSubcategory!);
      }
    }
    if (widget.initialSubcategory != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(_loadCatalogCriteria(widget.initialSubcategory!));
      });
    }
    if (widget.initialOptions != null) {
      _selectedOptions.addAll(widget.initialOptions!.take(_maxOptions));
      _tappedOptions.addAll(_selectedOptions);
    }
    if (widget.initialSpecs != null) {
      _optionSpecs.addAll(widget.initialSpecs!);
    }
    if (widget.initialPriorities != null) {
      _priorities.addAll(widget.initialPriorities!);
    }
    if (hasInitialCriteria) {
      _selectedCriteria
        ..clear()
        ..addAll(initialCriteria);
    }
    _refreshPreferenceCriteria();
    _syncPriorityControllers();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialSubcategory != null && widget.initialCategory != null) {
        unawaited(_loadPersonalOptions(widget.initialSubcategory!));
        unawaited(
          _loadPersonalCriteria(
            category: widget.initialCategory!,
            subcategory: widget.initialSubcategory!,
          ),
        );
      }
    });
    _loadOptionSpecs();
    unawaited(_loadSubcategoryCounts());
    final initialSubcategory = widget.initialSubcategory;
    if (initialSubcategory != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(_loadCatalogOptions(initialSubcategory));
      });
    }
    if (widget.initialStepName != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _scrollToStep(widget.initialStepName!);
      });
    }
  }

  /// Resume membawa user kembali ke bagian yang terakhir dikerjakan.
  void _scrollToStep(String stepName) {
    final step = stepName.toLowerCase();
    String? targetId;
    BuildContext? targetContext;
    if (step.contains('category')) {
      targetId = GuidedTourKeys.categorySection;
    } else if (step.contains('subcategory')) {
      targetContext = _subcategorySectionKey.currentContext;
    } else if (step.contains('option')) {
      targetId = GuidedTourKeys.optionsSection;
    } else if (step.contains('criteria')) {
      targetId = GuidedTourKeys.criteriaSection;
    } else if (step.contains('priorit')) {
      targetId = GuidedTourKeys.prioritiesSection;
    }
    targetContext ??= targetId == null
        ? null
        : GuidedTourTargetRegistry.contextFor(targetId);
    if (targetContext == null) return;
    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      alignment: 0.08,
    );
  }

  Future<void> _loadOptionSpecs() async {
    try {
      final jsonString = await DefaultAssetBundle.of(
        context,
      ).loadString('assets/data/alternatives_catalog.json');
      final data = jsonDecode(jsonString) as Map<String, dynamic>;
      final categories = data['categories'] as Map<String, dynamic>;

      final bundledOptions = <String, List<String>>{};
      for (final catEntry in categories.entries) {
        final entry = catEntry.value;
        if (entry is! Map) continue;
        final subcategoryName = (entry['name'] as String?)?.trim();
        final alternatives = entry['alternatives'];
        if (alternatives is! List) continue;
        final names = <String>[];
        for (final alt in alternatives) {
          if (alt is! Map) continue;
          final name = alt['name'] as String?;
          final specs = alt['specs'];
          if (name == null) continue;
          names.add(name);
          if (specs is Map) {
            _optionSpecs[name] = specs.map(
              (k, v) => MapEntry(k.toString(), v.toString()),
            );
          }
        }
        if (subcategoryName != null && subcategoryName.isNotEmpty) {
          bundledOptions[subcategoryName] = names;
        }
      }
      if (!mounted) return;
      setState(() {
        _bundledOptionsBySubcategory
          ..clear()
          ..addAll(bundledOptions);
      });
      if (_refreshPreferenceCriteria()) setState(() {});
    } catch (e) {
      // Specs load failure is non-fatal; options can still be selected manually.
    }
  }

  // Categories with icon assets
  final Map<String, String> _categoryIcons = {
    'Technology': 'assets/icons/laptop.png',
    'Education': 'assets/icons/education.png',
    'Fashion': 'assets/icons/fashion.png',
  };

  // Subcategories by category (matching categories.json)
  final Map<String, List<String>> _subcategories = {
    'Technology': [
      'Laptop',
      'Smartphone',
      'Tablet',
      'Monitor',
      'Gaming PC',
      'Processor',
      'Graphics Card',
    ],
    'Education': [
      'Course',
      'Certification',
      'Bootcamp',
      'University',
      'Training Program',
    ],
    'Fashion': [
      'Dress',
      'Shoes',
      'Accessories',
      'Bags',
      'Jewelry',
      'Outerwear',
      'Upperwear',
      'Lowerwear',
    ],
  };

  // Real brand/model options per subcategory (from authentic catalogs)
  final Map<String, List<String>> _optionsBySubcategory = {
    'Laptop': [
      'Apple MacBook Pro 14" (M3 Pro)',
      'Apple MacBook Air 13" (M3)',
      'Dell XPS 13',
      'Dell XPS 15',
      'Lenovo ThinkPad X1 Carbon Gen 12',
      'Lenovo IdeaPad Slim 5',
      'ASUS Zenbook 14 OLED',
      'ASUS VivoBook 15',
      'HP Spectre x360 14',
      'HP Pavilion 15',
      'HP Envy x360',
      'Acer Swift Go 14',
      'Acer Aspire 5',
      'MSI Stealth 16 Studio',
      'Huawei MateBook D16',
      'Microsoft Surface Laptop 6',
    ],
    'Smartphone': [
      'Apple iPhone 15 Pro Max',
      'Apple iPhone 15',
      'Samsung Galaxy S24 Ultra',
      'Samsung Galaxy S24',
      'Samsung Galaxy A55 5G',
      'Google Pixel 8 Pro',
      'Google Pixel 8a',
      'Xiaomi 14 Ultra',
      'Xiaomi 14',
      'Poco X6 Pro 5G',
      'OnePlus 12',
      'Vivo X100 Pro',
      'OPPO Find X7 Ultra',
      'Realme GT 5 Pro',
    ],
    'Tablet': [
      'Apple iPad Pro 13" (M4)',
      'Apple iPad Air 11" (M2)',
      'Apple iPad (10th Generation)',
      'Samsung Galaxy Tab S9 Ultra',
      'Samsung Galaxy Tab S9 FE',
      'Xiaomi Pad 6',
      'OnePlus Pad 2',
      'Microsoft Surface Pro 10',
      'Lenovo Tab P12 Pro',
      'Huawei MatePad Pro 13.2',
    ],
    'Monitor': [
      'Dell UltraSharp U2724D',
      'Dell Alienware AW3423DWF',
      'LG UltraGear 27GR95QE OLED',
      'LG DualUp 28MQ780-B',
      'ASUS ROG Swift PG27AQDM',
      'ASUS ProArt Display PA279CV',
      'BenQ DesignVue PD2705U',
      'Samsung Odyssey OLED G9',
      'Samsung Smart Monitor M8',
    ],
    'Gaming PC': [
      'Alienware Aurora R16',
      'ASUS ROG Strix G16CHR',
      'MSI MEG Trident X2',
      'HP OMEN 45L Gaming Desktop',
      'Corsair Vengeance i7500',
      'NZXT Player: Three Prime',
      'Lenovo Legion Tower 7i',
      'CyberPowerPC Gamer Supreme',
    ],
    'Processor': [
      'Intel Core i9-14900KS',
      'Intel Core i7-14700K',
      'Intel Core i5-14600K',
      'AMD Ryzen 9 7950X3D',
      'AMD Ryzen 7 7800X3D',
      'AMD Ryzen 5 7600X',
      'AMD Ryzen 9 9950X',
    ],
    'Graphics Card': [
      'NVIDIA GeForce RTX 4090',
      'NVIDIA GeForce RTX 4080 Super',
      'NVIDIA GeForce RTX 4070 Ti Super',
      'NVIDIA GeForce RTX 4070 Super',
      'NVIDIA GeForce RTX 4060 Ti',
      'AMD Radeon RX 7900 XTX',
      'AMD Radeon RX 7900 XT',
      'AMD Radeon RX 7800 XT',
    ],
    'Course': [
      'Coursera Machine Learning Specialization (DeepLearning.AI)',
      'Coursera Google Data Analytics Professional Certificate',
      'Udemy The Complete 2026 Web Development Bootcamp (Angela Yu)',
      'edX CS50: Introduction to Computer Science (Harvard)',
      'Coursera IBM Data Science Professional Certificate',
      'Udemy 100 Days of Code: The Complete Python Pro Bootcamp',
      'Dicoding Menjadi Flutter Developer Expert',
      'Bangkit Academy Google Android & Cloud Architecture',
      'Udacity AI & Machine Learning Engineer Nanodegree',
      'edX MITx MicroMasters in Data Science',
      'LinkedIn Learning Project Management Foundations',
      'Codecademy Full-Stack Engineer Career Path',
    ],
    'Certification': [
      'AWS Certified Solutions Architect - Associate',
      'Google Cloud Professional Cloud Architect',
      'Microsoft Certified: Azure Solutions Architect Expert',
      'CompTIA Security+ (SY0-701)',
      'Cisco Certified Network Associate (CCNA 200-301)',
      'Certified Information Systems Security Professional (CISSP)',
      'Project Management Professional (PMP)',
      'Certified Kubernetes Administrator (CKA)',
      'HashiCorp Certified: Terraform Associate',
    ],
    'Bootcamp': [
      'General Assembly Software Engineering Immersive',
      'Flatiron School Full-Stack Software Engineering',
      'Le Wagon Web Development Bootcamp',
      'Springboard Data Science Career Track',
      'Hack Reactor Software Engineering Bootcamp',
      'App Academy Software Engineering Immersive',
      'BrainStation Software Engineering Bootcamp',
      'Thinkful Software Engineering Bootcamp',
    ],
    'University': [
      'Massachusetts Institute of Technology (MIT)',
      'Stanford University',
      'Harvard University',
      'University of Oxford',
      'University of Cambridge',
      'California Institute of Technology (Caltech)',
      'National University of Singapore (NUS)',
      'ETH Zurich - Swiss Federal Institute of Technology',
      'Universitas Indonesia (UI)',
      'Institut Teknologi Bandung (ITB)',
      'Universitas Gadjah Mada (UGM)',
    ],
    'Training Program': [
      'Dale Carnegie Effective Communications & Human Relations',
      'Toastmasters International Public Speaking & Leadership',
      'Google Project Management Apprenticeship',
      'McKinsey Forward Leadership Development Program',
      'Coursera for Business Enterprise Leadership Academy',
      'Skillsoft Executive Leadership Development',
    ],
    'Bags': [
      'Louis Vuitton Neverfull MM',
      'Gucci Ophidia GG Medium Tote',
      'Chanel Classic Double Flap Bag',
      'Dior Medium Lady Dior Bag',
      'Prada Re-Nylon Backpack',
      'Coach Tabby Shoulder Bag 26',
      'Michael Kors Jet Set Large Tote',
      'Tumi Alpha 3 Continental Carry-On',
      'Samsonite Winfield 3 DLX Hardside Spinner',
      'Eiger Rhinos 60L Adventure Backpack',
      'Herschel Little America Backpack',
      'Fjallraven Kanken Classic Backpack',
      'Longchamp Le Pliage Original Shoulder Bag',
      'Bottega Veneta Teen Jodie Bag',
      'Tory Burch Robinson Small Tote',
    ],
    'Shoes': [
      'Nike Air Max 90 Classic',
      'Nike Air Jordan 1 Retro High OG',
      'Adidas Ultraboost Light',
      'Adidas Samba OG',
      'New Balance 574 Core',
      'New Balance 990v6 Made in USA',
      'Converse Chuck Taylor All Star 70',
      'Vans Old Skool Classic',
      'On Cloud 5 Running Shoes',
      'Hoka Clifton 9 Road Running Shoes',
      'Asics Gel-Kayano 30',
      'Dr. Martens 1460 8-Eye Smooth Leather Boots',
      'Birkenstock Arizona Birko-Flor Sandals',
      'Puma RS-X Reinvent Sneakers',
    ],
    'Dress': [
      'Zara Satin Effect Cut-Out Midi Dress',
      'H&M Ribbed Lyocell Wrap Dress',
      'Mango Floral Print Chiffon Midi Dress',
      'ASOS DESIGN Pleated Halter Maxi Dress',
      'Uniqlo Linen Blend A-Line Dress',
      'Massimo Dutti Knitted Halter Midi Dress',
      'Reformation Juliette High-Slit Dress',
      'Ted Baker London Elegant Floral Skater Dress',
    ],
    'Accessories': [
      'Ray-Ban Original Wayfarer RB2140 Sunglasses',
      'Ray-Ban Aviator Classic RB3025',
      'Oakley Holbrook Prizm Sunglasses',
      'Gucci Double G Smooth Leather Belt',
      'Hermès Carre 90 Silk Twill Scarf',
      'Coach Signature Canvas Card Case Lanyard',
      'Montblanc Meisterstuck Leather Billfold Wallet',
      'Bellroy Hide & Seek RFID Leather Wallet',
    ],
    'Jewelry': [
      'Pandora Moments Silver Snake Chain Bracelet',
      'Swarovski Sparkling Dance Round Crystal Necklace',
      'Tiffany & Co. Return to Tiffany Heart Tag Pendant',
      'Cartier Love Ring 18K Yellow Gold',
      'Casio G-Shock GA-2100-1A1 "CasiOak"',
      'Seiko 5 Sports Automatic SRPD55K1',
      'Tissot PRX Powermatic 80 Steel Watch',
      'Fossil Gen 6 Hybrid Smartwatch',
    ],
    'Outerwear': [
      'The North Face 1996 Retro Nuptse Jacket',
      'Patagonia Nano Puff Insulated Jacket',
      'Arc\'teryx Beta AR Gore-Tex Waterproof Jacket',
      'Uniqlo Ultra Light Down Seamless Puffer',
      'Columbia Watertight II Omni-Tech Rain Jacket',
      'Barbour Classic Bedale Waxed Cotton Jacket',
      'Zara Water-Repellent Quilted Parka',
      'Canada Goose Expedition Down Parka',
    ],
    'Upperwear': [
      "Men's T-Shirt Short Sleeve Regular Fit Cotton Loose 330626",
      "Men's T-Shirt Short Sleeve Regular Fit Cotton Banne",
      'Basic U-Neck T-Shirt',
      'Soft Cotton Round Hem T-Shirt Long Sleeve',
      'Madison Top',
      'Tweed Boxy Top - Navy Blue Felize',
      'Ribbed Cotton Top',
    ],
    'Lowerwear': [
      'Washed Twill Skort',
      'Wide High Waist Jeans',
      'Dream Skirt',
      'Jeans EZY Lebar Lurus',
      'Pleated Wool Trousers',
      'Straight Cut Denim',
    ],
  };

  /// Options shown for the current subcategory. When `catalog_options` has
  /// rows for it, every row is listed (curated names first) so a model is not
  /// hidden just because its display name differs from the curated label
  /// (e.g. curated "Apple iPhone 15 Pro Max" vs catalog "iPhone 15 Pro").
  /// The built-in list is the fallback when the catalog is unavailable/empty.
  List<String> get _availableOptions {
    final subcategory = _selectedSubcategory;
    if (subcategory == null) return [];
    final catalogItems = _catalogItems.values.toList()
      ..sort(
        (a, b) =>
            a.namaPilihan.toLowerCase().compareTo(b.namaPilihan.toLowerCase()),
      );
    // Education memakai baris `catalog_options` saja. Tidak ada daftar bawaan
    // atau label kurasi yang bisa berbeda dari database, sehingga jumlah di
    // kartu subkategori selalu sama dengan opsi yang tampil.
    if (_selectedCategory == CatalogPresentation.education) {
      if (catalogItems.isEmpty) return const [];
      final seen = <String>{};
      return [
        for (final item in catalogItems)
          if (seen.add(_optionKey(item.namaPilihan))) item.namaPilihan,
      ];
    }
    if (catalogItems.isEmpty) {
      final bundled =
          _bundledOptionsBySubcategory[subcategory] ??
          _optionsBySubcategory[subcategory];
      return [...?bundled];
    }

    final options = <String>[];
    final usedIds = <String>{};
    final seenNames = <String>{};
    for (final label
        in _optionsBySubcategory[subcategory] ?? const <String>[]) {
      final item = _catalogItemFor(label);
      if (item == null) continue;
      if (!_isWithinReleaseWindow(item)) continue;
      if (!usedIds.add(item.id)) continue;
      if (!seenNames.add(_optionKey(item.namaPilihan))) continue;
      options.add(item.namaPilihan);
    }
    // Setelah label kurasi, tambahkan sisa baris katalog subkategori ini.
    // Dengan begitu semua model yang benar-benar ada di database tetap bisa
    // dipilih, tanpa duplikasi dan tanpa mengubah urutan kurasi.
    for (final item in catalogItems) {
      if (!_isWithinReleaseWindow(item)) continue;
      if (!usedIds.add(item.id)) continue;
      if (!seenNames.add(_optionKey(item.namaPilihan))) continue;
      options.add(item.namaPilihan);
    }
    return options;
  }

  /// Kurasi katalog dibatasi pada produk rilis 2017/2018-2026. Baris tanpa
  /// tahun rilis tetap ditampilkan (mis. program pendidikan, jasa, atau data
  /// lama yang belum dilengkapi), sedangkan tahun di luar rentang disembunyikan.
  bool _isWithinReleaseWindow(KatalogItem item) {
    final year = item.releaseYear;
    return year == null || (year >= 2017 && year <= 2026);
  }

  List<String> get _criteriaForPersonalOption {
    final criteria = <String>[];
    final subcategory = _selectedSubcategory;
    final defaults = subcategory == null
        ? null
        : _criteriaLabelsFor(subcategory);
    for (final criterion in defaults ?? const <String>[]) {
      if (!criteria.contains(criterion)) criteria.add(criterion);
    }
    for (final criterion in _selectedCriteria.keys) {
      if (!criteria.contains(criterion)) criteria.add(criterion);
    }
    return criteria;
  }

  Alternative? _personalOptionByName(String name) {
    for (final option in _personalOptions) {
      if (option.name == name) return option;
    }
    return null;
  }

  void _selectCategory(String category) {
    setState(() {
      _selectedCategory = category;
      _savedTitle = null;
      _preserveCriteriaOnCatalogLoad = false;
      _selectedSubcategory = null; // Reset subcategory
      _personalOptions.clear();
      _isLoadingPersonalOptions = false;
      _personalOptionsError = null;
      _personalCriteria.clear();
      _isLoadingPersonalCriteria = false;
      _personalCriteriaError = null;
      _selectedCriteria.clear();
      _priorities.clear();
      _detailOption = null;
      _catalogItems.clear();
      _catalogOptionsError = null;
      _isLoadingCatalogOptions = false;
      _searchQuery = '';
      _searchController.clear();
      _sortBy = null;
      _activeFilters.clear();
      _selectedVariantSize = null;
      _selectedVariantColor = null;
    });
    _notifyTour(GuidedTourController.actionCategorySelected);
    unawaited(_loadSubcategoryCounts());
  }

  void _notifyTour(String action) {
    try {
      context.read<GuidedTourController>().onAction(action);
    } catch (_) {
      // Tour is optional in isolated screens and tests.
    }
  }

  void _setTourOverlayVisible(bool visible) {
    try {
      final tour = context.read<GuidedTourController>();
      if (visible) {
        tour.resumeOverlay();
      } else {
        tour.suspendOverlay();
      }
    } catch (_) {
      // Tour is optional in isolated screens and tests.
    }
  }

  void _selectSubcategory(String subcategory) {
    final category = _selectedCategory;
    setState(() {
      _selectedSubcategory = subcategory;
      _savedTitle = null;
      _preserveCriteriaOnCatalogLoad = false;
      _detailOption = null;
      _catalogItems.clear();
      _catalogCriteria.clear();
      _catalogOptionsError = null;
      _isLoadingCatalogOptions = false;
      _personalOptions.clear();
      _personalOptionsError = null;
      _personalCriteria.clear();
      _isLoadingPersonalCriteria = false;
      _personalCriteriaError = null;
      _searchQuery = '';
      _searchController.clear();
      _sortBy = null;
      _activeFilters.clear();
      _selectedVariantSize = null;
      _selectedVariantColor = null;
    });
    _notifyTour(GuidedTourController.actionSubcategorySelected);
    _applyCriteriaForSubcategory(subcategory);
    unawaited(_loadCatalogCriteria(subcategory));
    unawaited(_loadPersonalOptions(subcategory));
    unawaited(_loadCatalogOptions(subcategory));
    if (category != null) {
      unawaited(
        _loadPersonalCriteria(category: category, subcategory: subcategory),
      );
    }
  }

  Future<void> _loadPersonalOptions(String subcategory) async {
    final repository = Provider.of<PersonalAlternativeRepository?>(
      context,
      listen: false,
    );
    if (repository == null || _selectedCategory == null) {
      if (!mounted) return;
      setState(() {
        _isLoadingPersonalOptions = false;
        _personalOptionsError =
            'Your personal catalog is unavailable. Please try again later.';
      });
      return;
    }

    setState(() {
      _isLoadingPersonalOptions = true;
      _personalOptionsError = null;
    });
    try {
      final options = await repository.getMyOptions(
        category: _selectedCategory!,
        subcategory: subcategory,
      );
      if (!mounted || _selectedSubcategory != subcategory) return;
      setState(() {
        _personalOptions
          ..clear()
          ..addAll(options);
        for (final option in options) {
          _optionSpecs[option.name] = (option.specs ?? {}).map(
            (key, value) => MapEntry(key, value.toString()),
          );
        }
        _isLoadingPersonalOptions = false;
      });
    } catch (error) {
      if (!mounted || _selectedSubcategory != subcategory) return;
      setState(() {
        _isLoadingPersonalOptions = false;
        _personalOptionsError = 'Could not load your saved options: $error';
      });
    }
  }

  Future<void> _loadPersonalCriteria({
    required String category,
    required String subcategory,
  }) async {
    final repository = Provider.of<PersonalCriteriaRepository?>(
      context,
      listen: false,
    );
    final isCurrentSubcategory =
        _selectedCategory == category && _selectedSubcategory == subcategory;
    if (!isCurrentSubcategory) return;
    if (repository == null) {
      if (!mounted) return;
      setState(() {
        _personalCriteriaError =
            'Personal criteria storage is unavailable. Please try again later.';
      });
      return;
    }

    setState(() {
      _isLoadingPersonalCriteria = true;
      _personalCriteriaError = null;
    });
    try {
      final criteria = await repository.getMyCriteria(
        category: category,
        subcategory: subcategory,
      );
      if (!mounted ||
          _selectedCategory != category ||
          _selectedSubcategory != subcategory) {
        return;
      }
      setState(() {
        _personalCriteria
          ..clear()
          ..addAll(criteria);
        for (final criterion in criteria) {
          final exists = _selectedCriteria.keys.any(
            (selected) => selected.toLowerCase() == criterion.toLowerCase(),
          );
          if (!exists) {
            _selectedCriteria[criterion] = false;
          }
        }
        _isLoadingPersonalCriteria = false;
      });
    } catch (error) {
      if (!mounted ||
          _selectedCategory != category ||
          _selectedSubcategory != subcategory) {
        return;
      }
      setState(() {
        _isLoadingPersonalCriteria = false;
        _personalCriteriaError = 'Could not load your saved criteria: $error';
      });
    }
  }

  /// Loads the criteria of [subcategory] from the `criteria` table. The app
  /// list then matches the catalog data, so every criterion can be scored.
  Future<void> _loadCatalogCriteria(String subcategory) async {
    final repository = Provider.of<KatalogRepository?>(context, listen: false);
    if (repository == null) return;
    try {
      final criteria = await repository.getCriteria(subcategory);
      if (!mounted || _selectedSubcategory != subcategory) return;
      setState(() {
        _catalogCriteria
          ..clear()
          ..addAll(criteria);
      });
      if (criteria.isNotEmpty && !_preserveCriteriaOnCatalogLoad) {
        _applyCriteriaForSubcategory(subcategory);
      }
    } catch (_) {
      // Keep the built-in defaults when the catalog criteria are unavailable.
    }
  }

  /// Criteria labels of the selected subcategory: database first, built-in
  /// defaults as fallback. Descriptive labels such as `Level` or `Material`
  /// are left out because they have no better/worse direction to score, and
  /// labels whose catalog data has no number are left out too, so the list
  /// only holds criteria that really enter the SAW count.
  List<String>? _criteriaLabelsFor(String subcategory) {
    final labels = _baseCriteriaLabelsFor(subcategory);
    if (labels == null || labels.isEmpty) return labels;
    return _scorableCriteriaLabels(labels);
  }

  /// Criteria labels of the subcategory before the catalog data check.
  List<String>? _baseCriteriaLabelsFor(String subcategory) {
    if (_catalogCriteria.isNotEmpty) {
      final labels = [
        for (final criterion in _catalogCriteria)
          if (CriterionAnalysisPolicy.canAnalyze(
                name: criterion.name,
                attributeKey: criterion.attributeKey,
              ) ||
              CriterionDataTypeClassifier.supportsPreference(
                criterion.name,
                attributeKey: criterion.attributeKey,
              ) ||
              CriterionDataTypeClassifier.typeFor(
                    criterion.name,
                    attributeKey: criterion.attributeKey,
                  ) ==
                  CriterionDataType.boolean)
            criterion.name,
      ];
      if (labels.isNotEmpty) return labels;
    }
    return _defaultCriteriaBySubcategory[subcategory];
  }

  /// Keeps only criteria that have a number in the catalog for at least one
  /// option of the subcategory. Example: Monitor `Screen size` has no `size`
  /// value in any row, so it would get a weight but never be counted.
  List<String> _scorableCriteriaLabels(List<String> labels) {
    final options = _availableOptions;
    if (options.isEmpty) return labels;
    final specs = <String, Map<String, String>>{
      for (final option in options) option: _specsForOption(option),
    };
    final scorable = [
      for (final label in labels)
        if (options.any(
          (option) =>
              SawInputBuilder.parseCriterionValue(
                criterion: label,
                specs: specs[option],
                catalogPrice: _catalogItemFor(option)?.harga,
              ) !=
                  null ||
              _hasMappedText(label, specs[option]),
        ))
          label,
    ];
    // Keep the full list when nothing can be scored; an empty list would stop
    // the user from building a decision at all.
    return scorable.isEmpty ? labels : scorable;
  }

  /// True bila teks kriteria bisa dipetakan ke angka oleh value mapping:
  /// boolean (mis. Certificate) atau categorical yang punya preferensi.
  bool _hasMappedText(String label, Map<String, String>? specs) {
    final attributeKey = _attributeKeyFor(label);
    final dataType = CriterionDataTypeClassifier.typeFor(
      label,
      attributeKey: attributeKey,
    );
    if (dataType == CriterionDataType.numeric) return false;
    final raw = _specTextFor(label, specs);
    if (raw == null) return false;
    if (dataType == CriterionDataType.boolean) {
      return ValueMappingEngine.map(
            dataType: dataType,
            criterionName: label,
            attributeKey: attributeKey,
            rawValue: raw,
          ) !=
          null;
    }
    if (!CriterionDataTypeClassifier.supportsPreference(
      label,
      attributeKey: attributeKey,
    )) {
      return false;
    }
    return true;
  }

  /// Nilai teks mentah kriteria dari spesifikasi opsi.
  String? _specTextFor(String label, Map<String, String>? specs) {
    if (specs == null || specs.isEmpty) return null;
    final wanted = label.trim().toLowerCase();
    for (final entry in specs.entries) {
      if (entry.key.trim().toLowerCase() != wanted) continue;
      final value = entry.value.trim();
      if (value.isEmpty) return null;
      final lower = value.toLowerCase();
      if (lower == 'n/a' || lower == 'null' || lower == '-') return null;
      return value;
    }
    return null;
  }

  /// Kriteria tambahan khusus preferensi. Muncul sebagai pilihan opsional,
  /// tidak dicentang otomatis.
  List<String> _extraPreferenceCriteriaFor(String subcategory) {
    // Bila tabel `criteria` sudah punya kriteria Format, kriteria itu sudah
    // mewakili metode pembelajaran, jadi tidak perlu tambahan Learning Method.
    bool hasAttribute(List<String> keys) => _catalogCriteria.any((criterion) {
      final key = _attributeKeyFor(criterion.name).toLowerCase();
      final rawKey = (criterion.attributeKey ?? '').trim().toLowerCase();
      return keys.contains(key) || keys.contains(rawKey);
    });
    final hasFormatCriterion = _catalogCriteria.any((criterion) {
      final key = (criterion.attributeKey ?? '').trim().toLowerCase();
      final name = criterion.name.trim().toLowerCase();
      return key == 'format' ||
          key == 'method' ||
          key == 'learning_method' ||
          name == 'format' ||
          name == 'learning method';
    });
    final extras = <String>[];
    if (const {
      'Course',
      'Certification',
      'Bootcamp',
      'University',
      'Training Program',
    }.contains(subcategory)) {
      if (!hasFormatCriterion) extras.add('Learning Method');
    }
    if (const {
      'Dress',
      'Shoes',
      'Accessories',
      'Bags',
      'Jewelry',
      'Outerwear',
      'Upperwear',
      'Lowerwear',
    }.contains(subcategory)) {
      // Kriteria Fashion yang datanya benar-benar ada di katalog.
      const fashionCriteria = <String, List<String>>{
        'Size': ['size', 'sizes', 'dimensions', 'ukuran'],
        'Color': ['color', 'colors', 'colour', 'warna'],
        'Material': ['material', 'bahan'],
        'Fit': ['fit', 'potongan'],
        'Type': ['type', 'jenis', 'jenis_sepatu', 'jenissepatu'],
      };
      for (final entry in fashionCriteria.entries) {
        if (!hasAttribute(entry.value)) extras.add(entry.key);
      }
    }
    return extras;
  }

  /// True bila [criterion] menunjuk metode pembelajaran (mis. `Learning
  /// Method` atau `Format`).
  bool _isLearningMethodCriterion(String criterion) =>
      CriterionDataTypeClassifier.isLearningMethod(
        criterion,
        attributeKey: _attributeKeyFor(criterion),
      );

  /// Kriteria categorical ditawarkan bila pilihan preferensinya bisa
  /// membedakan skor antar opsi. Opsi tanpa nilai tidak lagi menyembunyikan
  /// kriteria: skornya dianggap tidak cocok (1), dan kriteria tetap tampil
  /// selama ada minimal dua nilai berbeda atau ada opsi bernilai + opsi kosong.
  bool _refreshPreferenceCriteria() {
    final subcategory = _selectedSubcategory;
    if (subcategory == null) return false;
    final candidates = <String>{
      ...?_criteriaLabelsFor(subcategory),
      ..._extraPreferenceCriteriaFor(subcategory),
      ..._selectedCriteria.keys.where(_requiresPreference),
    };
    final selectedMode = _selectedOptions.isNotEmpty;
    final options = selectedMode ? _selectedOptions : _availableOptions;
    var changed = false;

    List<String> rawValuesFor(String criterion, Iterable<String> source) {
      final values = <String>[];
      for (final option in source) {
        final raw = _specTextFor(criterion, _specsForOption(option));
        if (raw != null) values.add(raw);
      }
      return values;
    }

    bool hasMissing(String criterion, Iterable<String> source) {
      for (final option in source) {
        if (_specTextFor(criterion, _specsForOption(option)) == null) {
          return true;
        }
      }
      return false;
    }

    for (final criterion in candidates) {
      if (!_requiresPreference(criterion)) continue;
      final attributeKey = _attributeKeyFor(criterion);
      final isLearningMethod = _isLearningMethodCriterion(criterion);
      var rawValues = rawValuesFor(criterion, options);
      var missingValue = hasMissing(criterion, options);
      var selectedHasNoValues = false;
      // Semua opsi terpilih belum punya nilai: tetap tawarkan berdasarkan
      // variasi katalog agar pengguna bisa mengganti/menambah opsi yang punya
      // nilai tanpa kehilangan kriteria penting.
      if (selectedMode && rawValues.isEmpty) {
        selectedHasNoValues = true;
        rawValues = rawValuesFor(criterion, _availableOptions);
        if (rawValues.isNotEmpty) missingValue = true;
      }
      final methods = isLearningMethod
          ? ValueMappingEngine.learningMethodsOf(rawValues)
          : const <String>{};
      final choices = isLearningMethod
          ? [
              for (final method in LearningMethodInfo.methods)
                if (methods.contains(method)) method,
            ]
          : ValueMappingEngine.preferenceChoices(
              criterionName: criterion,
              attributeKey: attributeKey,
              rawValues: rawValues,
            );
      final varies =
          selectedHasNoValues
              ? choices.length >= 2
              : (choices.length >= 2 ||
                    (missingValue && choices.isNotEmpty));
      final offer =
          varies &&
          (!isLearningMethod ||
              (choices.any(LearningMethodInfo.methods.contains) &&
                  (methods.length >= 2 || missingValue)));
      if (offer) {
        if (!_selectedCriteria.containsKey(criterion)) {
          // Opsional: pengguna yang mencentang bila kriteria relevan.
          _selectedCriteria[criterion] = false;
          changed = true;
        }
        final chosen = _preferences[criterion];
        if (chosen != null && !choices.contains(chosen)) {
          _preferences.remove(criterion);
          changed = true;
        }
      } else if (_selectedCriteria.remove(criterion) != null) {
        _priorities.remove(criterion);
        _preferences.remove(criterion);
        changed = true;
      }
    }
    if (!changed) return false;
    _normalizePriorities();
    _syncPriorityControllers();
    return true;
  }

  /// Removes criteria that cannot be scored once the catalog options load.
  /// The check needs their values, so it cannot run before the options are in.
  void _dropUnscorableCriteria(String subcategory) {
    final base = _baseCriteriaLabelsFor(subcategory);
    if (base == null || base.isEmpty) return;
    final scorable = _scorableCriteriaLabels(base).toSet();
    final toRemove = _selectedCriteria.keys
        .where((label) => base.contains(label) && !scorable.contains(label))
        .toList();
    if (toRemove.isEmpty) return;
    setState(() {
      for (final label in toRemove) {
        _selectedCriteria.remove(label);
        _priorities.remove(label);
        _preferences.remove(label);
      }
      _normalizePriorities();
    });
    _syncPriorityControllers();
  }

  /// Scales the active priorities back to 100% without changing their ratio.
  void _normalizePriorities() {
    final active = _selectedCriteria.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();
    if (active.isEmpty) return;
    final total = active.fold<double>(
      0,
      (sum, key) => sum + (_priorities[key] ?? 0),
    );
    if (total <= 0) {
      _rebalancePriorities();
      return;
    }
    for (final key in active) {
      _priorities[key] = (_priorities[key] ?? 0) / total * 100;
    }
  }

  void _applyCriteriaForSubcategory(String subcategory) {
    final defaults = _criteriaLabelsFor(subcategory);
    if (defaults == null || defaults.isEmpty) return;

    final newCriteria = <String, bool>{};
    final rawPriorities = <String, double>{};
    final preset = _defaultPrioritiesBySubcategory[subcategory];
    final totalDefault = preset != null
        ? preset.values.fold(0.0, (sum, v) => sum + v)
        : 0.0;

    for (var i = 0; i < defaults.length; i++) {
      final c = defaults[i];
      // Kriteria categorical bersifat opsional, tidak dicentang otomatis.
      newCriteria[c] = !_requiresPreference(c);
      if (preset != null && preset.containsKey(c)) {
        rawPriorities[c] = preset[c]!;
      } else {
        // Equal split for any extra criteria not in preset
        rawPriorities[c] = totalDefault > 0
            ? 100.0 / defaults.length
            : 100.0 / defaults.length;
      }
    }
    for (final criterion in _personalCriteria) {
      final exists = newCriteria.keys.any(
        (selected) => selected.toLowerCase() == criterion.toLowerCase(),
      );
      if (!exists) {
        newCriteria[criterion] = false;
      }
    }
    for (final extra in _extraPreferenceCriteriaFor(subcategory)) {
      final exists = newCriteria.keys.any(
        (selected) => selected.toLowerCase() == extra.toLowerCase(),
      );
      if (!exists) newCriteria[extra] = false;
    }
    // Hanya kriteria aktif yang masuk perhitungan bobot. Skalakan ulang agar
    // total langsung 100%.
    final activePriorities = <String, double>{
      for (final entry in rawPriorities.entries)
        if (newCriteria[entry.key] ?? false) entry.key: entry.value,
    };
    final normalizedPriorities = normalizeInitialWeights(activePriorities);

    setState(() {
      _selectedCriteria.clear();
      _selectedCriteria.addAll(newCriteria);
      _priorities.clear();
      _priorities.addAll(normalizedPriorities);
    });
    _syncPriorityControllers();
    if (_refreshPreferenceCriteria()) setState(() {});
  }

  /// Criteria labels whose catalog values make up the short spec summary.
  List<String> _summaryKeysFor(String subcategory) {
    return switch (subcategory) {
      'Laptop' => ['Processor', 'RAM', 'Storage', 'Battery', 'Price'],
      'Smartphone' => [
        'Processor',
        'RAM',
        'Storage',
        'Battery',
        'Camera',
        'Price',
      ],
      'Tablet' => [
        'Processor',
        'RAM',
        'Storage',
        'Battery',
        'Screen Size',
        'Price',
      ],
      'Monitor' => ['Resolution', 'Refresh Rate', 'Screen Size', 'Price'],
      'Gaming PC' => ['Processor', 'RAM', 'Storage', 'GPU', 'Price'],
      'Processor' => ['Cores', 'Threads', 'Base Clock', 'Price'],
      'Graphics Card' => ['VRAM', 'Boost Clock', 'Price'],
      'Course' => ['Price', 'Duration', 'Level', 'Certificate', 'Format'],
      'Certification' => ['Exam fee', 'Study duration', 'Format', 'Type'],
      'Bootcamp' => ['Price', 'Duration', 'Format', 'Curriculum'],
      'University' => [
        'Tuition fee',
        'Study program',
        'Level',
        'Field',
        'Location',
        'Accreditation',
      ],
      'Training Program' => [
        'Price',
        'Duration',
        'Format',
        'Type',
        'Learning materials',
      ],
      'Dress' => ['Price', 'Material', 'Style'],
      'Shoes' => ['Price', 'Weight', 'Rating'],
      'Accessories' => ['Price', 'Material'],
      'Bags' => ['Price', 'Capacity', 'Weight'],
      'Jewelry' => ['Price', 'Material'],
      'Outerwear' => ['Price', 'Warmth', 'Material'],
      'Upperwear' => ['Price', 'Material', 'Fit'],
      'Lowerwear' => ['Price', 'Material', 'Fit', 'Style'],
      _ => ['Price'],
    };
  }

  /// Converts a criterion label to the `catalog_options.atribut` key,
  /// e.g. `Screen Size` → `screen_size`, `Price` → `harga`. The key stored in
  /// the `criteria` table wins when the label has one.
  String _attributeKeyFor(String label) {
    for (final criterion in _catalogCriteria) {
      if (criterion.name.trim().toLowerCase() == label.trim().toLowerCase()) {
        final key = criterion.attributeKey;
        if (key != null && key.isNotEmpty) return key;
        break;
      }
    }
    final normalized = label
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '');
    // Nama kriteria Education di tabel `criteria` kadang memakai label yang
    // berbeda dari kunci atribut katalog. Petakan ke kunci yang benar-benar
    // ada di `catalog_options.atribut`.
    const aliases = <String, String>{
      'price': 'harga',
      'harga': 'harga',
      'examfee': 'exam_fee',
      'biayaujian': 'exam_fee',
      'tuitionfee': 'tuition',
      'biayakuliah': 'tuition',
      'tuition': 'tuition',
      'studyduration': 'duration',
      'duration': 'duration',
      'durasi': 'duration',
      'validityperiod': 'validity',
      'masaberlaku': 'validity',
      'certificateavailability': 'certificate',
      'institutiontype': 'type',
      'featuredprogram': 'notable_programs',
      'learningmethod': 'method',
      'learningmaterials': 'materials',
      'materials': 'materials',
      'studyprogram': 'study_program',
      'studyprogrammajor': 'study_program',
      'bahan': 'material',
      'material': 'material',
      'ukuran': 'size',
      'size': 'size',
      'dimensions': 'dimensions',
      'potongan': 'fit',
      'fit': 'fit',
      'warna': 'colors',
      'color': 'colors',
      'colors': 'colors',
      'jenis': 'type',
      'jenissepatu': 'type',
      'jenisperhiasan': 'type',
      'type': 'type',
      'gaya': 'style',
      'style': 'style',
      'gender': 'gender',
    };
    if (aliases.containsKey(normalized)) return aliases[normalized]!;
    return label
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
  }

  static const Map<String, List<String>> _catalogAttributeAliases = {
    'price': ['harga', 'price'],
    'harga': ['harga', 'price'],
    'examfee': ['exam_fee', 'price', 'harga'],
    'biayaujian': ['exam_fee', 'price', 'harga'],
    'tuitionfee': ['tuition', 'price', 'harga'],
    'biayakuliah': ['tuition', 'price', 'harga'],
    'tuition': ['tuition', 'price', 'harga'],
    'studyduration': ['duration', 'workload'],
    'duration': ['duration'],
    'durasi': ['duration'],
    'validityperiod': ['validity'],
    'certificate': ['certificate'],
    'certificateavailability': ['certificate'],
    'level': ['level'],
    'format': ['format'],
    'learningmethod': ['format', 'method', 'learning_method'],
    'type': ['type'],
    'institutiontype': ['type'],
    'location': ['location'],
    'studyprogram': ['study_program'],
    'studyprogrammajor': ['study_program'],
    'featuredprogram': ['notable_programs', 'study_program'],
    'materials': ['materials'],
    'learningmaterials': ['materials', 'curriculum'],
    'curriculum': ['curriculum', 'materials'],
    'field': ['field'],
    'cluster': ['cluster'],
    'accreditation': ['accreditation', 'akreditasi'],
    'language': ['language'],
    'bahan': ['material'],
    'material': ['material'],
    'ukuran': ['size', 'sizes', 'dimensions'],
    'size': ['size', 'sizes', 'dimensions'],
    'dimensions': ['dimensions'],
    'potongan': ['fit'],
    'fit': ['fit'],
    'warna': ['colors', 'color'],
    'color': ['colors', 'color'],
    'colors': ['colors', 'color'],
    'jenis': ['type'],
    'jenis_sepatu': ['type'],
    'jenissepatu': ['type'],
    'jenisperhiasan': ['type'],
    'gaya': ['style', 'type'],
    'style': ['style', 'type'],
    'gender': ['gender'],
  };

  String? _catalogValueFor(KatalogItem item, String label) {
    final normalized = label
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '');
    final candidates = <String>[
      _attributeKeyFor(label),
      ...?_catalogAttributeAliases[normalized],
    ];
    final attributes = <String, String>{
      for (final entry in item.atribut.entries)
        entry.key.toString().trim().toLowerCase(): entry.value?.toString() ?? '',
    };
    for (final key in candidates) {
      final value = item.atribut[key] ?? attributes[key.toLowerCase()];
      final text = value?.toString().trim() ?? '';
      if (text.isEmpty) continue;
      final lower = text.toLowerCase();
      if (lower == 'n/a' || lower == 'null' || lower == '-') continue;
      return text;
    }
    return null;
  }

  /// Short spec summary built from a `catalog_options` row: the relevant
  /// attributes of the subcategory plus its price.
  String _catalogSpecSummary(KatalogItem item, String subcategory) {
    final parts = <String>[];
    for (final label in _summaryKeysFor(subcategory)) {
      if (label == 'Price') {
        if (item.harga != null) {
          final source = item.sourceLabel;
          parts.add(
            'Price: ${_formatCatalogPrice(item)}'
            '${source == null ? '' : ' ($source)'}'
            '${item.hasVerifiedPrice ? '' : ' • unverified'}',
          );
        } else {
          final rawPrice = CatalogPresentation.rawPrice(item);
          if (rawPrice != null) parts.add('Price: $rawPrice');
        }
        continue;
      }
      final value = _catalogValueFor(item, label);
      if (value != null) parts.add('$label: $value');
    }
    if (parts.isEmpty) {
      for (final entry in item.atribut.entries) {
        if (parts.length == 3) break;
        final value = entry.value?.toString().trim() ?? '';
        if (value.isEmpty) continue;
        if (value.toLowerCase() == 'n/a' || value.toLowerCase() == 'null') {
          continue;
        }
        parts.add('${_attributeLabel(entry.key.toString())}: $value');
      }
    }
    return parts.join(' • ');
  }

  /// Summary shown under an option name. Catalog rows from Supabase win; the
  /// bundled `alternatives_catalog.json` is only a fallback for options that
  /// have no catalog row (e.g. personal options).
  String? _optionSummaryFor(String option) {
    final subcategory = _selectedSubcategory;
    if (subcategory == null) return null;

    final item = _catalogItemFor(option);
    if (item != null) {
      final summary = _catalogSpecSummary(item, subcategory);
      if (summary.isNotEmpty) return summary;
    }

    final specs = _bundledSpecsFor(option);
    if (specs != null) {
      final summary = _specSummaryForSubcategory(specs, subcategory);
      if (summary.isNotEmpty) return summary;
    }

    if (item != null) {
      final spesifikasi = (item.spesifikasi ?? '').trim();
      if (spesifikasi.isNotEmpty) return spesifikasi;
    }
    return null;
  }

  /// Returns a short spec summary string for the bundled option specs,
  /// filtered to the keys most relevant for the subcategory.
  String _specSummaryForSubcategory(
    Map<String, String> specs,
    String subcategory,
  ) {
    final parts = <String>[];
    for (final key in _summaryKeysFor(subcategory)) {
      final value = specs[key];
      if (value != null && value.isNotEmpty) {
        parts.add('$key: $value');
      }
    }
    return parts.join(' • ');
  }

  void _addOptions(Iterable<String> options) {
    final maxOptions = _maxOptions;
    var addedAny = false;
    var reachedLimit = false;

    for (final option in options) {
      if (_selectedOptions.contains(option)) continue;
      if (_selectedOptions.length >= maxOptions) {
        reachedLimit = true;
        break;
      }
      _selectedOptions.add(option);
      addedAny = true;
    }

    if (addedAny) setState(() {});
    if (addedAny && _refreshPreferenceCriteria()) setState(() {});
    if (addedAny && _selectedOptions.length >= 2) {
      _notifyTour(GuidedTourController.actionOptionsAdded);
    }
    if (reachedLimit) _showOptionLimitDialog(maxOptions);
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
              'Option limit reached',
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
                ? 'Premium package allows comparing up to '
                      '$maxOptions options.'
                : 'Cannot add more than 3 items. Maximum 3 item options. '
                      'If you want to compare more, you need to purchase a '
                      'Premium package.',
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
                          '3 options',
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
                          'Up to 10',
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
          child: Text(widget.isPremium ? 'Close' : 'Not now'),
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
            child: const Text('Upgrade to Premium'),
          ),
      ],
    ),
  );

  void _removeOption(String option) {
    setState(() {
      _selectedOptions.remove(option);
      if (_detailOption == option) _detailOption = null;
    });
    if (_refreshPreferenceCriteria()) setState(() {});
  }

  Future<void> _addManualOption() async {
    final name = _manualOptionController.text.trim();
    if (name.isEmpty || _isSavingPersonalOption) return;
    if (_selectedCategory == null || _selectedSubcategory == null) {
      _showPersonalOptionMessage(
        'Select a category and subcategory before adding an option.',
      );
      return;
    }
    final criteria = _criteriaForPersonalOption;
    if (criteria.isEmpty) {
      _showPersonalOptionMessage(
        'Add comparison criteria for this subcategory before saving an option.',
      );
      return;
    }
    if (_availableOptions.any(
          (option) => option.toLowerCase() == name.toLowerCase(),
        ) ||
        _personalOptions.any(
          (option) => option.name.toLowerCase() == name.toLowerCase(),
        )) {
      _showPersonalOptionMessage(
        'An option with this name already exists in this subcategory.',
      );
      return;
    }

    final repository = Provider.of<PersonalAlternativeRepository?>(
      context,
      listen: false,
    );
    if (repository == null) {
      _showPersonalOptionMessage(
        'Your personal catalog is unavailable. Please try again later.',
      );
      return;
    }

    final details = await showDialog<_PersonalAlternativeDetails>(
      context: context,
      builder: (_) => _PersonalAlternativeDetailsDialog(
        name: name,
        criteria: criteria,
        isNameEditable: false,
      ),
    );
    if (details == null || !mounted) return;

    setState(() {
      _isSavingPersonalOption = true;
    });
    try {
      final saved = await repository.addMyOption(
        category: _selectedCategory!,
        subcategory: _selectedSubcategory!,
        name: details.name,
        attributes: details.attributes,
      );
      if (!mounted) return;
      setState(() {
        _personalOptions.add(saved);
        _optionSpecs[saved.name] = (saved.specs ?? {}).map(
          (key, value) => MapEntry(key, value.toString()),
        );
        _manualOptionController.clear();
        _isSavingPersonalOption = false;
      });
      _showPersonalOptionMessage('Option saved to your personal catalog.');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSavingPersonalOption = false;
      });
      _showPersonalOptionMessage('Could not save your option: $error');
    }
  }

  void _showPersonalOptionMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _addManualOptionToSelection(String option) {
    final maxOptions = _maxOptions;
    if (_selectedOptions.length >= maxOptions) {
      _showOptionLimitDialog(maxOptions);
      return;
    }
    setState(() {
      if (!_selectedOptions.contains(option)) _selectedOptions.add(option);
    });
    if (_selectedOptions.length >= 2) {
      _notifyTour(GuidedTourController.actionOptionsAdded);
    }
  }

  Future<void> _editPersonalOption(Alternative option) async {
    final repository = Provider.of<PersonalAlternativeRepository?>(
      context,
      listen: false,
    );
    if (repository == null) {
      _showPersonalOptionMessage(
        'Your personal catalog is unavailable. Please try again later.',
      );
      return;
    }

    final criteria = [
      ..._criteriaForPersonalOption,
      ...?option.specs?.keys.where(
        (criterion) => !_criteriaForPersonalOption.contains(criterion),
      ),
    ];
    final edited = await showDialog<_PersonalAlternativeDetails>(
      context: context,
      builder: (_) => _PersonalAlternativeDetailsDialog(
        name: option.name,
        criteria: criteria,
        initialAttributes: option.specs ?? const {},
      ),
    );
    if (edited == null || !mounted) return;

    if (_availableOptions.any(
          (name) => name.toLowerCase() == edited.name.toLowerCase(),
        ) ||
        _personalOptions.any(
          (saved) =>
              saved.id != option.id &&
              saved.name.toLowerCase() == edited.name.toLowerCase(),
        )) {
      _showPersonalOptionMessage(
        'An option with this name already exists in this subcategory.',
      );
      return;
    }

    try {
      final updated = await repository.updateMyOption(
        id: option.id,
        name: edited.name,
        attributes: edited.attributes,
      );
      if (!mounted) return;
      setState(() {
        final index = _personalOptions.indexWhere(
          (saved) => saved.id == option.id,
        );
        if (index != -1) _personalOptions[index] = updated;
        _optionSpecs.remove(option.name);
        _optionSpecs[updated.name] = (updated.specs ?? {}).map(
          (key, value) => MapEntry(key, value.toString()),
        );
        final selectedIndex = _selectedOptions.indexOf(option.name);
        if (selectedIndex != -1) {
          _selectedOptions[selectedIndex] = updated.name;
        }
      });
      _showPersonalOptionMessage('Your saved option was updated.');
    } catch (error) {
      if (!mounted) return;
      _showPersonalOptionMessage('Could not update your option: $error');
    }
  }

  Future<void> _deletePersonalOption(Alternative option) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete saved option?'),
        content: Text('Delete "${option.name}" from your personal catalog?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: Key('confirm-delete-personal-option-${option.id}'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final repository = Provider.of<PersonalAlternativeRepository?>(
      context,
      listen: false,
    );
    if (repository == null) {
      _showPersonalOptionMessage(
        'Your personal catalog is unavailable. Please try again later.',
      );
      return;
    }

    try {
      await repository.deleteMyOption(id: option.id);
      if (!mounted) return;
      setState(() {
        _personalOptions.removeWhere((saved) => saved.id == option.id);
        _optionSpecs.remove(option.name);
        _selectedOptions.remove(option.name);
      });
      _showPersonalOptionMessage('Your saved option was deleted.');
    } catch (error) {
      if (!mounted) return;
      _showPersonalOptionMessage('Could not delete your option: $error');
    }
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
      if (nowSelected) {
        _priorities.putIfAbsent(criteria, () => 10);
      } else {
        _priorities.remove(criteria);
      }
      _rebalancePriorities();
    });
    _syncPriorityControllers();
    if (_selectedCriteria.values.any((selected) => selected)) {
      _notifyTour(GuidedTourController.actionCriteriaSelected);
    }
  }

  TextEditingController _priorityControllerFor(String criterion) =>
      _priorityControllers.putIfAbsent(
        criterion,
        () => TextEditingController(),
      );

  String _formatPriority(double value) {
    final rounded = value.roundToDouble();
    if ((value - rounded).abs() < 0.05) return rounded.toStringAsFixed(0);
    return value.toStringAsFixed(1);
  }

  /// Menyamakan isi kolom input dengan nilai prioritas di state (mis. setelah
  /// kriteria ditambah/dihapus atau dibagi rata).
  void _syncPriorityControllers() {
    for (final entry in _priorities.entries) {
      if (!(_selectedCriteria[entry.key] ?? false)) continue;
      final controller = _priorityControllerFor(entry.key);
      final text = _formatPriority(entry.value);
      if (controller.text == text) continue;
      controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
  }

  /// Input manual persentase per kriteria. Nilai di luar 0-100 dibatasi,
  /// sedangkan total tetap divalidasi harus 100% sebelum keputusan dibuat.
  void _updatePriorityFromInput(String criteria, String raw) {
    final parsed = double.tryParse(raw.replaceAll(',', '.').trim());
    setState(() {
      _priorities[criteria] = parsed == null
          ? 0
          : parsed.clamp(0, 100).toDouble();
    });
    if (_isPriorityTotalValid) {
      _notifyTour(GuidedTourController.actionPrioritiesSet);
    }
  }

  void _distributePrioritiesEvenly() {
    setState(_rebalancePriorities);
    _syncPriorityControllers();
    if (_isPriorityTotalValid) {
      _notifyTour(GuidedTourController.actionPrioritiesSet);
    }
  }

  /// Rebalance all active criteria priorities so they total 100%.
  void _rebalancePriorities() {
    final active = _selectedCriteria.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toList();
    if (active.isEmpty) return;
    // Bagi bilangan bulat agar totalnya tepat 100 tanpa pembulatan aneh
    // (mis. 6 kriteria -> 17,17,17,17,16,16).
    final base = 100 ~/ active.length;
    final remainder = 100 % active.length;
    for (var i = 0; i < active.length; i++) {
      _priorities[active[i]] = (base + (i < remainder ? 1 : 0)).toDouble();
    }
  }

  double get _totalPriority {
    return _selectedCriteria.entries
        .where((entry) => entry.value)
        .fold(0.0, (sum, entry) => sum + (_priorities[entry.key] ?? 0));
  }

  bool get _isPriorityTotalValid => (_totalPriority - 100).abs() <= 0.01;

  Future<void> _saveDecision() async {
    final topOption = _selectedOptions.isNotEmpty
        ? _selectedOptions.first
        : (_selectedSubcategory ?? 'Decision');

    final provider = context.read<DecisionHistoryProvider>();
    final saved = await provider.addHistory(
      category: _selectedCategory ?? 'Technology',
      subcategory: _selectedSubcategory,
      title: topOption,
      score: 0.88,
      finalOption: topOption,
      decisionDate: DateTime.now(),
      priorities: Map<String, dynamic>.from(
        _priorities.map((key, value) => MapEntry(key, value)),
      ),
    );

    if (saved != null) {
      // Tetap masukkan ke sample data agar dashboard refleksif
      historySampleDecisions.insert(
        0,
        HistoryDecision(
          id: saved.id,
          category: saved.category,
          title: saved.title,
          score: saved.score,
          dateGroup: 'Today',
          date: 'Today',
          recordedAt: saved.createdAt,
          status: 'Decision Made',
          priorities: Map<String, int>.from(
            saved.priorities.map((key, value) => MapEntry(key, value.toInt())),
          ),
        ),
      );
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Decision saved successfully! View it in History.'),
        backgroundColor: AppColors.success80,
      ),
    );
  }

  Future<void> _makeDecision() async {
    // User already authenticated — no gate needed for logged-in users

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

    // Kriteria categorical butuh preferensi pengguna sebelum dihitung.
    final missingPreference = _selectedCriteria.entries
        .where(
          (entry) =>
              entry.value &&
              _requiresPreference(entry.key) &&
              (_preferences[entry.key] ?? '').trim().isEmpty,
        )
        .map((entry) => entry.key)
        .toList();
    if (missingPreference.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Choose your preference for ${missingPreference.first} before calculating.',
          ),
          backgroundColor: AppColors.error80,
        ),
      );
      return;
    }

    // A decision made during the guide tour is a demo: it skips the daily
    // quota check and ResultScreen never saves it, so a Basic user keeps
    // their full quota for a real decision after the tour.
    bool isTourDemo = false;
    try {
      isTourDemo = context.read<GuidedTourController>().isActive;
    } catch (_) {
      // Tour is optional in isolated screens and tests.
    }

    // Hide the tour card while the daily limit, review, and processing dialogs
    // are open. The tour returns on ResultScreen at step 9/10.
    _setTourOverlayVisible(false);
    if (!isTourDemo && !widget.isPremium) {
      if (_isCheckingDailyDecisionLimit) {
        _setTourOverlayVisible(true);
        return;
      }
      setState(() => _isCheckingDailyDecisionLimit = true);
      bool canCreateDecision;
      try {
        canCreateDecision = await context
            .read<DecisionHistoryProvider>()
            .canCreateDecisionToday();
      } catch (error) {
        _setTourOverlayVisible(true);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not check the daily decision limit: $error'),
          ),
        );
        return;
      } finally {
        if (mounted) setState(() => _isCheckingDailyDecisionLimit = false);
      }
      if (!mounted) return;
      if (!canCreateDecision) {
        final action = await showBasicDailyDecisionLimitDialog(context);
        _setTourOverlayVisible(true);
        if (!mounted) return;
        handleBasicDailyDecisionLimitAction(context, action);
        return;
      }
    }

    final shouldCalculate = await showDialog<bool>(
      context: context,
      builder: (_) => _DecisionReviewDialog(
        category: _selectedCategory,
        subcategory: _selectedSubcategory,
        options: List.unmodifiable(_selectedOptions),
        criteria: Map.unmodifiable(_selectedCriteria),
        priorities: Map.unmodifiable(_priorities),
        preferences: Map.unmodifiable(_preferences),
        totalPriority: _totalPriority,
      ),
    );
    if (shouldCalculate != true || !mounted) {
      _setTourOverlayVisible(true);
      return;
    }

    final input = _buildSawInput();
    if (input == null) {
      _setTourOverlayVisible(true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Cannot calculate yet: the selected criteria need numeric values '
            'for every option.',
          ),
          backgroundColor: AppColors.error80,
        ),
      );
      return;
    }

    final repository = _decisionEngineRepository();
    final computation = await showDialog<SawComputation>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ProcessingDecisionDialog(
        calculate: () => _calculateSaw(input, repository),
      ),
    );
    if (computation == null || !mounted) {
      _setTourOverlayVisible(true);
      return;
    }

    final rankedChoices = computation.result.ranking
        .map(
          (ranked) => RankedChoice(
            name: ranked.alternative.name,
            score: double.parse(
              (ranked.compositeScore / 100).toStringAsFixed(4),
            ),
          ),
        )
        .toList();

    // Kunci kuota dibuat sekali untuk hasil keputusan ini, lalu dipakai ulang
    // oleh layar hasil dan semua simulasi What-If.
    final decisionKey = newDecisionKey();

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          decisionKey: decisionKey,
          category: _selectedCategory ?? 'Technology',
          subcategory: _selectedSubcategory ?? 'Laptop',
          choices: rankedChoices,
          sawResult: computation.result,
          matrix: computation.input.matrix,
          criteriaMap: computation.input.criteriaMap,
          weights: computation.input.weights,
          excludedCriteria: computation.input.excludedCriteria,
          priorities: Map<String, dynamic>.from(
            _priorities.map((key, value) => MapEntry(key, value)),
          ),
          preferences: {
            for (final entry in _preferences.entries)
              if (entry.value.trim().isNotEmpty) entry.key: entry.value,
          },
          isTourDemo: isTourDemo,
          onSave: _saveDecision,
        ),
      ),
    );
  }

  /// Spesifikasi opsi dari katalog (Supabase) dan data bawaan aplikasi.
  Map<String, String> _specsForOption(String name) {
    final specs = <String, String>{...?_optionSpecs[name]};
    // Nilai metode pembelajaran untuk opsi bawaan (tanpa baris katalog).
    final bundledMethodText = [
      specs['Format'],
      specs['format'],
      specs['Location'],
      specs['location'],
      specs['Learning Method'],
    ].whereType<String>().join(' ');
    final bundledMethod = CatalogPresentation.learningMethodFromText(
      bundledMethodText,
    );
    if (bundledMethod != null) {
      specs.putIfAbsent('Learning Method', () => bundledMethod);
    }
    final item = _catalogItemFor(name);
    if (item != null) {
      final method = CatalogPresentation.learningMethod(item);
      if (method != null) {
        specs.putIfAbsent('Learning Method', () => method);
      }
      // Also index every value under its criterion label, so `Battery life`
      // finds the `battery` value that the SAW builder looks for by label.
      for (final criterion in _catalogCriteria) {
        final value = _catalogValueFor(item, criterion.name);
        if (value == null) continue;
        specs.putIfAbsent(criterion.name, () => value);
      }
      // Kriteria preferensi Fashion yang ditambahkan sebagai pilihan opsional
      // tetap membaca atribut katalog yang benar (mis. Size dari dimensions).
      for (final label in const ['Size', 'Color', 'Material', 'Fit', 'Type']) {
        if (specs.containsKey(label)) continue;
        final value = _catalogValueFor(item, label);
        if (value != null) specs[label] = value;
      }
      for (final entry in item.atribut.entries) {
        specs.putIfAbsent(entry.key, () => entry.value.toString());
      }
    }
    return specs;
  }

  /// Cost/benefit direction of the selected criteria, taken from the
  /// `criteria` table when the subcategory has rows there.
  Map<String, CriterionType>? _criterionTypes() {
    if (_catalogCriteria.isEmpty) return null;
    return {
      for (final criterion in _catalogCriteria)
        criterion.name: criterion.isCost
            ? CriterionType.cost
            : CriterionType.benefit,
    };
  }

  SawInput? _buildSawInput() {
    final selected = _selectedCriteria.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();
    final specs = <String, Map<String, String>>{};
    final prices = <String, double>{};
    for (final option in _selectedOptions) {
      specs[option] = _specsForOption(option);
      final price = _catalogItemFor(option)?.harga;
      // Harga 0 (program gratis) tetap dikirim ke SAW sebagai nilai 0.
      if (price != null && price >= 0) prices[option] = price;
    }
    return SawInputBuilder.build(
      optionNames: List<String>.from(_selectedOptions),
      specsByOption: specs,
      catalogPrices: prices,
      selectedCriteria: selected,
      priorities: _priorities,
      criterionTypes: _criterionTypes(),
      preferences: Map<String, String>.from(_preferences),
      attributeKeys: {
        for (final criterion in selected) criterion: _attributeKeyFor(criterion),
      },
    );
  }

  /// True bila kriteria perlu preferensi pengguna (categorical).
  bool _requiresPreference(String criterion) =>
      SawInputBuilder.dataTypeFor(
        criterion,
        attributeKey: _attributeKeyFor(criterion),
      ) ==
      CriterionDataType.categorical;

  DecisionEngineRepositoryImpl? _decisionEngineRepository() {
    try {
      return context.read<DecisionEngineRepositoryImpl>();
    } catch (_) {
      return null;
    }
  }

  /// Hitung SAW lokal lebih dulu, lalu coba backend. Backend punya batas waktu
  /// 4 detik; bila gagal, hasil lokal dengan rumus yang sama tetap dipakai.
  Future<SawComputation> _calculateSaw(
    SawInput input,
    DecisionEngineRepositoryImpl? repository,
  ) async {
    final local = SAWCalculator.calculate(
      matrix: input.matrix,
      criteriaMap: input.criteriaMap,
      weights: input.weights,
    );
    if (repository == null) {
      return SawComputation(result: local, input: input);
    }

    final remote = await repository.calculateWithBackend(
      matrix: input.matrix,
      weights: input.weights,
      criteriaMap: input.criteriaMap,
    );
    return SawComputation(result: remote ?? local, input: input);
  }

  @override
  void dispose() {
    _newCriteriaController.dispose();
    _manualOptionController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    _catalogOptionsScrollController.dispose();
    for (final controller in _priorityControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _allowPop || !_hasDraftProgress,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        unawaited(_handleLeaveRequest());
      },
      child: MobileBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: Text(
              'Create New Decision',
              style: AppTypography.appBarTitle,
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
          ),
          body: SingleChildScrollView(
            controller: _scrollController,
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
                  GuidedTourTarget(
                    id: GuidedTourKeys.subcategorySection,
                    child: KeyedSubtree(
                      key: _subcategorySectionKey,
                      child: _buildSubcategoryCards(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                ],

                // 3. Options Compared
                _buildSectionTitle('Options Compared'),
                const SizedBox(height: AppSpacing.md),
                GuidedTourTarget(
                  id: GuidedTourKeys.optionsSection,
                  child: _buildOptionsSection(),
                ),
                const SizedBox(height: AppSpacing.xxl),

                // 4. Criteria
                _buildSectionTitle('Criteria'),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Suggested criteria for comparing your options. Criteria '
                  'without a number in the catalog are not listed.',
                  style: AppTypography.small.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                GuidedTourTarget(
                  id: GuidedTourKeys.criteriaSection,
                  child: _buildCriteriaCheckboxes(),
                ),
                _buildPreferenceSection(),
                if (_selectedCategory == null || _selectedSubcategory == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Text(
                      'Select a category and subcategory to add personal criteria.',
                      style: AppTypography.small.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                if (_personalCriteriaError != null) ...[
                  Text(
                    _personalCriteriaError!,
                    style: AppTypography.small.copyWith(
                      color: AppColors.error80,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: OutlinedButton(
                    onPressed:
                        _selectedCategory == null ||
                            _selectedSubcategory == null ||
                            _isLoadingPersonalCriteria ||
                            _isSavingPersonalCriteria
                        ? null
                        : _showAddCriteriaDialog,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.border),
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

                // 5. Set Priorities
                _buildSectionTitle('Set Priorities'),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Enter a percentage for each criterion (0-100). The total is '
                  'checked automatically.',
                  style: AppTypography.small.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _distributePrioritiesEvenly,
                    icon: const Icon(Icons.balance, size: 16),
                    label: const Text('Split evenly'),
                  ),
                ),
                _buildPriorityHint(),
                GuidedTourTarget(
                  id: GuidedTourKeys.prioritiesSection,
                  child: _buildPrioritySliders(),
                ),
                const SizedBox(height: AppSpacing.md),
                _buildTotalPriority(),
                const SizedBox(height: AppSpacing.xxl),

                // 6. Make a Decision Button
                GuidedTourTarget(
                  id: GuidedTourKeys.makeDecisionButton,
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isCheckingDailyDecisionLimit
                          ? null
                          : _makeDecision,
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
                        _isCheckingDailyDecisionLimit
                            ? 'Checking limit...'
                            : 'Make a Decision',
                        style: AppTypography.buttonLarge,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
          bottomNavigationBar: BottomNavigation(
            selectedIndex: 1,
            onSelected: (index) {
              switch (index) {
                case 0:
                  unawaited(_handleLeaveRequest(route: '/dashboard'));
                  break;
                case 1:
                  break;
                case 2:
                  unawaited(_handleLeaveRequest(route: '/insight'));
                  break;
                case 3:
                  unawaited(_handleLeaveRequest(route: '/history'));
                  break;
                case 4:
                  unawaited(_handleLeaveRequest(route: '/profile'));
                  break;
              }
            },
          ),
        ),
      ),
    );
  }

  bool _allowPop = false;
  bool _leaveDialogOpen = false;

  /// Ada progres yang perlu disimpan sebagai draft.
  bool get _hasDraftProgress =>
      _selectedCategory != null ||
      _selectedOptions.isNotEmpty ||
      _selectedCriteria.values.any((selected) => selected);

  double get _draftProgress {
    var step = 0;
    if (_selectedCategory != null) step++;
    if (_selectedSubcategory != null) step++;
    if (_selectedOptions.isNotEmpty) step++;
    if (_selectedCriteria.values.any((selected) => selected)) step++;
    if (_selectedPrioritiesSelected) step++;
    return step / 5;
  }

  bool get _selectedPrioritiesSelected {
    final active = _selectedCriteria.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key);
    return active.isNotEmpty;
  }

  String get _draftTitle =>
      (_savedTitle != null && _savedTitle!.trim().isNotEmpty)
      ? _savedTitle!
      : (_selectedSubcategory ?? _selectedCategory ?? 'Decision');

  String get _draftStepName {
    if (_selectedCategory == null) return 'Step 1: Choose Category';
    if (_selectedSubcategory == null) return 'Step 2: Choose Subcategory';
    if (_selectedOptions.isEmpty) return 'Step 3: Choose Options';
    if (!_selectedCriteria.values.any((selected) => selected)) {
      return 'Step 4: Choose Criteria';
    }
    return 'Step 5: Set Priorities';
  }

  /// Konfirmasi sebelum meninggalkan halaman; bila user setuju, progres
  /// disimpan ke dasbor sebagai draft lalu halaman ditutup.
  Future<void> _handleLeaveRequest({String? route}) async {
    if (!_hasDraftProgress) {
      _navigateAway(route);
      return;
    }
    if (_leaveDialogOpen) return;
    _leaveDialogOpen = true;

    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Leave this page?'),
        content: const Text(
          'Do you want to leave this page? If you leave, your current '
          'progress on this New Decision page will be saved to your dashboard '
          'so you can continue later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Stay'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Save & leave'),
          ),
        ],
      ),
    );
    _leaveDialogOpen = false;

    if (leave != true || !mounted) return;
    await _saveDraft();
    if (!mounted) return;
    _navigateAway(route);
  }

  Future<void> _saveDraft() async {
    final category = _selectedCategory;
    if (category == null) return;
    try {
      final repository = context.read<DashboardRepository>();
      await repository.saveDraft(
        draftId: _draftId,
        category: category,
        subcategory: _selectedSubcategory,
        title: _draftTitle,
        options: List<String>.from(_selectedOptions),
        criteria: Map<String, bool>.from(_selectedCriteria),
        priorities: Map<String, double>.from(_priorities),
        progress: _draftProgress,
        stepName: _draftStepName,
      );
    } catch (_) {
      // Jangan memblokir user keluar bila penyimpanan draft gagal.
    }
  }

  void _navigateAway(String? route) {
    if (route != null) {
      final navigator = Navigator.of(context);
      // Return to an existing page when it is already in the stack. Pushing a
      // second Dashboard would keep the old one alive below it.
      var found = false;
      navigator.popUntil((r) {
        if (r.settings.name == route) {
          found = true;
          return true;
        }
        return r.isFirst;
      });
      if (!found) navigator.pushReplacementNamed(route);
      return;
    }
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pop();
    });
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTypography.sectionTitle.copyWith(color: AppColors.textPurple),
    );
  }

  Widget _buildCategoryCards() {
    return GuidedTourTarget(
      id: GuidedTourKeys.categorySection,
      child: Row(
        children: _categoryIcons.entries.map((entry) {
          final isSelected = _selectedCategory == entry.key;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _CategoryCard(
                label: entry.key,
                iconAsset: entry.value,
                isSelected: isSelected,
                onTap: () => _selectCategory(entry.key),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// Shows the specification panel of [option] and scrolls down to it.
  void _showOptionDetail(String option) {
    setState(() {
      _detailOption = option;
      _selectedVariantSize = null;
      _selectedVariantColor = null;
    });
    // Ambil ulang detail + harga setiap panel dibuka. Dengan begitu hasil sync
    // official store langsung terlihat, tanpa menunggu TTL atau menekan refresh.
    final subcategory = _selectedSubcategory;
    if (subcategory != null && !_isLoadingCatalogOptions) {
      unawaited(_loadCatalogOptions(subcategory));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final detailContext = _optionDetailKey.currentContext;
      if (detailContext == null) return;
      Scrollable.ensureVisible(
        detailContext,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
        alignment: 0.1,
      );
    });
  }

  /// Closes the detail panel; unchecking the option keeps both in sync.
  void _hideOptionDetail(String option) {
    setState(() {
      if (_detailOption == option) _detailOption = null;
      _tappedOptions.remove(option);
    });
  }

  /// Ambil ulang detail + harga dari katalog (mis. setelah sync official store).
  Future<void> _refreshCatalogDetail() async {
    final subcategory = _selectedSubcategory;
    if (subcategory == null || _isLoadingCatalogOptions) return;
    await _loadCatalogOptions(subcategory);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _catalogOptionsError ??
              'Details and price refreshed from the catalog.',
        ),
      ),
    );
  }

  /// Full detail of an option: specifications, attributes and price taken
  /// from the Supabase `catalog_options` table.
  /// Item dengan harga terendah di subkategori aktif. Harga terverifikasi
  /// (memiliki `price_checked_at`) diprioritaskan; bila belum ada, dipakai
  /// harga katalog awal dan UI memberi label belum terverifikasi.
  KatalogItem? get _cheapestCatalogItem {
    final withPrice = _catalogItems.values
        .where((item) => item.harga != null)
        .toList();
    if (withPrice.isEmpty) return null;
    final verified = withPrice.where((item) => item.hasVerifiedPrice).toList();
    final pool = verified.isNotEmpty ? verified : withPrice;
    return pool.reduce((a, b) => a.harga! <= b.harga! ? a : b);
  }

  String _formatSourceDate(DateTime value) =>
      '${value.day}/${value.month}/${value.year}';

  Future<void> _copySourceLink(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Source link copied.')));
  }

  /// Kartu sumber + harga. Harga yang belum disinkronkan tetap ditampilkan
  /// sebagai harga katalog awal agar tidak diklaim sebagai harga resmi.
  Widget _buildPriceSourceCard(KatalogItem item) {
    final verified = item.hasVerifiedPrice;
    final cheapest = _cheapestCatalogItem;
    final isCheapest =
        item.harga != null && cheapest != null && cheapest.id == item.id;
    final source = item.sourceLabel;
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary40),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.storefront_outlined,
                size: 16,
                color: AppColors.primaryDark,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  verified ? 'Official price' : 'Unverified price',
                  style: AppTypography.smallSemibold.copyWith(
                    color: AppColors.textPurple,
                  ),
                ),
              ),
              if (isCheapest)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.success20,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Lowest price',
                    style: AppTypography.extraSmallSemibold.copyWith(
                      color: AppColors.success80,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          if (item.harga != null) ...[
            const SizedBox(height: 4),
            Text(
              _formatCatalogPrice(item),
              style: AppTypography.sectionInnerTitle.copyWith(
                color: AppColors.primaryDark,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            source == null
                ? 'Source: no official store recorded yet.'
                : verified
                ? 'Source: $source'
                : 'Reference source: $source (price not checked against the official store).',
            style: AppTypography.small.copyWith(color: AppColors.textSecondary),
          ),
          if (item.priceCheckedAt != null) ...[
            const SizedBox(height: 2),
            Text(
              'Last checked: ${_formatSourceDate(item.priceCheckedAt!)}',
              style: AppTypography.small.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if ((item.priceNote ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              item.priceNote!.trim(),
              style: AppTypography.small.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (cheapest != null && !isCheapest) ...[
            const SizedBox(height: 6),
            Text(
              'Lowest in this subcategory: ${cheapest.namaPilihan} '
              '(${_formatCatalogPrice(cheapest)}).',
              style: AppTypography.small.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if ((item.sourceProductUrl ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _copySourceLink(item.sourceProductUrl!.trim()),
                icon: const Icon(Icons.link_rounded, size: 16),
                label: const Text('Copy source link'),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOptionDetail(String option) {
    final item = _catalogItemFor(option);

    final rawSpecifications = <String>[];
    if (item != null && (item.spesifikasi ?? '').trim().isNotEmpty) {
      for (final part in item.spesifikasi!.split(RegExp(r'[;\n]'))) {
        final text = part.trim();
        if (text.isNotEmpty && text.toLowerCase() != 'n/a') {
          rawSpecifications.add(text);
        }
      }
    }

    final attributes = <MapEntry<String, String>>[];
    if (item != null) {
      for (final entry in item.atribut.entries) {
        final key = entry.key.toString().trim();
        final value = entry.value?.toString().trim() ?? '';
        if (key.isEmpty || value.isEmpty) continue;
        if (value.toLowerCase() == 'n/a' || value.toLowerCase() == 'null') {
          continue;
        }
        final normalizedKey = key.toLowerCase();
        if (normalizedKey == 'harga' ||
            normalizedKey == 'price' ||
            normalizedKey == 'rating') {
          continue;
        }
        attributes.add(MapEntry(_attributeLabel(key), value));
      }
    }

    // `catalog_options.spesifikasi` is built from the same values as
    // `catalog_options.atribut`, so keep only specification lines that the
    // attribute table does not show yet. Price and rating have their own
    // badges, so they are skipped here as well.
    final shownLabels = <String>{
      for (final attribute in attributes) _labelKey(attribute.key),
      'price',
      'harga',
      'rating',
    };
    final specifications = <String>[];
    for (final specification in rawSpecifications) {
      final separator = specification.indexOf(':');
      if (separator > 0 &&
          shownLabels.contains(
            _labelKey(specification.substring(0, separator)),
          )) {
        continue;
      }
      specifications.add(specification);
    }

    final hasCatalogData =
        item != null &&
        (specifications.isNotEmpty ||
            attributes.isNotEmpty ||
            item.harga != null ||
            item.rating != null);
    final fallbackSpecs = _bundledSpecsFor(option) ?? const <String, String>{};

    return Container(
      key: _optionDetailKey,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.primary20,
        borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
        border: Border.all(color: AppColors.primary88.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  option,
                  style: AppTypography.smallSemibold.copyWith(
                    color: AppColors.textPurple,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Refresh detail and price',
                visualDensity: VisualDensity.compact,
                onPressed: _isLoadingCatalogOptions
                    ? null
                    : _refreshCatalogDetail,
                icon: _isLoadingCatalogOptions
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(
                        Icons.refresh_rounded,
                        size: 18,
                        color: AppColors.primaryDark,
                      ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _detailOption = null),
                child: const Padding(
                  padding: EdgeInsets.all(AppSpacing.xs),
                  child: Icon(
                    Icons.close,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          if (hasCatalogData) ...[
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                _buildOptionDetailBadge('Price', _formatCatalogPrice(item)),
                if (item.rating != null)
                  _buildOptionDetailBadge(
                    'Rating',
                    item.rating!.toStringAsFixed(1),
                  ),
                if (item.releaseYear != null)
                  _buildOptionDetailBadge('Rilis', '${item.releaseYear}'),
              ],
            ),
            if (item.harga != null || item.sourceLabel != null)
              _buildPriceSourceCard(item),
            if (specifications.isNotEmpty) ...[
              _buildOptionDetailTitle('Specifications'),
              ...specifications.map(
                (specification) => Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 5, right: 6),
                        child: Icon(
                          Icons.circle,
                          size: 5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          specification,
                          style: AppTypography.small.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (attributes.isNotEmpty) ...[
              _buildOptionDetailTitle('Attributes'),
              ...attributes.map(
                (attribute) => Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 108,
                        child: Text(
                          attribute.key,
                          style: AppTypography.small.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          attribute.value,
                          style: AppTypography.smallSemibold.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ] else if (_isLoadingCatalogOptions)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                'Loading item details from the catalog...',
                style: AppTypography.small.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            )
          else if (_catalogOptionsError != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                _catalogOptionsError!,
                style: AppTypography.small.copyWith(color: AppColors.error80),
              ),
            )
          else if (fallbackSpecs.isNotEmpty) ...[
            _buildOptionDetailTitle('Specifications'),
            ...fallbackSpecs.entries.map(
              (spec) => Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 108,
                      child: Text(
                        spec.key,
                        style: AppTypography.small.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        spec.value,
                        style: AppTypography.smallSemibold.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                'This item has no catalog specifications, attributes or price '
                'yet.',
                style: AppTypography.small.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          if (item != null &&
              _selectedCategory == CatalogPresentation.education) ...[
            _buildOptionDetailTitle('Program details'),
            _buildDetailRows(
              CatalogPresentation.educationDetailFields(
                item,
                _selectedSubcategory ?? '',
                priceText: _formatCatalogPrice(item),
              ),
            ),
          ],
          if (item != null &&
              _selectedCategory == CatalogPresentation.fashion) ...[
            _buildOptionDetailTitle('Product details'),
            _buildDetailRows(
              CatalogPresentation.fashionDetailFields(
                item,
                priceText: _formatCatalogPrice(item),
              ),
            ),
            _buildVariantSelector(item),
          ],
          const SizedBox(height: AppSpacing.sm),
          _buildDetailActionRow(
            option,
            isAdded: _selectedOptions.contains(option),
          ),
        ],
      ),
    );
  }

  /// Lowercase label without punctuation, used to compare a specification
  /// line with an attribute row.
  String _labelKey(String label) =>
      label.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  Widget _buildOptionDetailTitle(String title) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: 2),
    child: Text(
      title,
      style: AppTypography.smallSemibold.copyWith(color: AppColors.textPurple),
    ),
  );

  Widget _buildOptionDetailBadge(String label, String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: AppColors.primary88.withValues(alpha: 0.3)),
    ),
    child: Text(
      '$label: $value',
      style: AppTypography.small.copyWith(
        color: AppColors.textPrimary,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  /// Normalizes an option name so UI labels and catalog rows match.
  String _optionKey(String name) => name.trim().toLowerCase();

  /// Splits a name into lowercase word tokens, ignoring punctuation.
  Set<String> _nameTokens(String name) => name
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim()
      .split(' ')
      .where((token) => token.isNotEmpty)
      .toSet();

  /// Brand words that do not identify a model; they are ignored when matching
  /// a UI label to a catalog row.
  static const Set<String> _brandTokens = {
    'apple',
    'samsung',
    'google',
    'huawei',
    'xiaomi',
    'poco',
    'oneplus',
    'vivo',
    'oppo',
    'realme',
    'lenovo',
    'asus',
    'hp',
    'acer',
    'msi',
    'dell',
    'microsoft',
    'lg',
    'benq',
    'intel',
    'amd',
    'nvidia',
    'corsair',
    'nzxt',
    'alienware',
  };

  /// True when two names describe the same item, ignoring brand prefixes
  /// (`Apple iPhone 15` vs `iPhone 15`) and punctuation.
  bool _sameItemName(String a, String b) {
    final left = _nameTokens(a).difference(_brandTokens);
    final right = _nameTokens(b).difference(_brandTokens);
    if (left.isEmpty || right.isEmpty) return false;
    return left.length == right.length && left.containsAll(right);
  }

  /// Finds the `catalog_options` row for [option]. Exact names win; a label
  /// that only differs by its brand prefix also matches, so the details shown
  /// always describe the same model.
  KatalogItem? _catalogItemFor(String option) {
    final exact = _catalogItems[_optionKey(option)];
    if (exact != null) return exact;
    for (final item in _catalogItems.values) {
      if (_sameItemName(option, item.namaPilihan)) return item;
    }
    return null;
  }

  /// Specifications bundled in `alternatives_catalog.json` for [option]; only
  /// used when the catalog has no row for it.
  Map<String, String>? _bundledSpecsFor(String option) {
    final exact = _optionSpecs[option];
    if (exact != null) return exact;
    for (final entry in _optionSpecs.entries) {
      if (_sameItemName(option, entry.key)) return entry.value;
    }
    return null;
  }

  /// Loads the `catalog_options` rows of [subcategory] from Supabase.
  Future<void> _loadCatalogOptions(String subcategory) async {
    final repository = Provider.of<KatalogRepository?>(context, listen: false);
    if (repository == null) return;

    setState(() {
      _isLoadingCatalogOptions = true;
      _catalogOptionsError = null;
    });
    try {
      var items = await repository.getBySubKategori(subcategory);
      if (items.isEmpty) {
        // The stored subcategory name may differ in casing; match locally.
        final all = await repository.getKatalog();
        items = all
            .where(
              (item) =>
                  item.namaSubKategori.toLowerCase() ==
                  subcategory.toLowerCase(),
            )
            .toList();
      }
      if (!mounted || _selectedSubcategory != subcategory) return;
      setState(() {
        _catalogItems.clear();
        for (final item in items) {
          _catalogItems[_optionKey(item.namaPilihan)] = item;
        }
        _isLoadingCatalogOptions = false;
        // Jumlah di kartu subkategori diambil dari baris yang benar-benar
        // tampil, jadi label selalu sama dengan daftar opsi dari database.
        _subcategoryCounts[subcategory] = _availableOptions.length;
      });
      _dropUnscorableCriteria(subcategory);
      if (_refreshPreferenceCriteria()) setState(() {});
    } catch (error) {
      if (!mounted || _selectedSubcategory != subcategory) return;
      setState(() {
        _isLoadingCatalogOptions = false;
        _catalogOptionsError = 'Could not load item details: $error';
      });
    }
  }

  String _attributeLabel(String key) {
    final text = key.trim().replaceAll(RegExp(r'[_-]+'), ' ');
    if (text.isEmpty) return text;
    const acronyms = <String, String>{
      'tdp': 'TDP',
      'gpu': 'GPU',
      'ram': 'RAM',
      'vram': 'VRAM',
      'cpu': 'CPU',
      'sku': 'SKU',
      'url': 'URL',
      'ssd': 'SSD',
      'hdd': 'HDD',
      'os': 'OS',
      'wifi': 'Wi-Fi',
      'nfc': 'NFC',
      'rgb': 'RGB',
    };
    return text
        .split(' ')
        .where((word) => word.isNotEmpty)
        .map((word) {
          final acronym = acronyms[word.toLowerCase()];
          return acronym ?? (word[0].toUpperCase() + word.substring(1));
        })
        .join(' ');
  }

  /// Formats the catalog price with thousand separators.
  String _formatCatalogPrice(KatalogItem item) {
    final harga = item.harga;
    if (harga == null) return '-';
    final isWhole = harga.truncateToDouble() == harga;
    final raw = isWhole ? harga.toStringAsFixed(0) : harga.toStringAsFixed(2);
    final parts = raw.split('.');
    final grouped = parts.first.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (match) => '${match[1]}.',
    );
    final amount = parts.length > 1 ? '$grouped.${parts[1]}' : grouped;
    final currency = (item.mataUang ?? '').trim();
    return currency.isEmpty ? amount : '$currency $amount';
  }

  // ---------------------------------------------------------------------------
  // Education / Fashion catalogue helpers
  // ---------------------------------------------------------------------------

  bool get _isEducationOrFashion =>
      _selectedCategory == CatalogPresentation.education ||
      _selectedCategory == CatalogPresentation.fashion;

  Future<void> _loadSubcategoryCounts() async {
    final repository = Provider.of<KatalogRepository?>(context, listen: false);
    if (repository == null) return;
    try {
      final overview = await repository.getOverview();
      if (!mounted) return;
      final grouped = <String, List<String>>{};
      for (final sub in overview.subcategories) {
        String categoryName;
        try {
          categoryName = overview.categoryFor(sub).name;
        } catch (_) {
          continue;
        }
        grouped.putIfAbsent(categoryName, () => <String>[]).add(sub.name);
      }
      setState(() {
        _subcategoryCounts
          ..clear()
          ..addEntries(
            overview.subcategories.map(
              (sub) => MapEntry(sub.name, sub.optionCount),
            ),
          );
        if (grouped.values.any((list) => list.isNotEmpty)) {
          _catalogSubcategoriesByCategory
            ..clear()
            ..addAll(grouped);
        }
      });
    } catch (_) {
      // Counts are optional; the cards still show without them.
    }
  }

  String _priceTextFor(KatalogItem? item) {
    if (item == null) return '';
    if (item.harga != null) return _formatCatalogPrice(item);
    return CatalogPresentation.rawPrice(item) ?? '';
  }

  String _fashionShortInfo(KatalogItem item) {
    final parts = <String>[];
    for (final value in [
      CatalogPresentation.type(item),
      CatalogPresentation.material(item),
      CatalogPresentation.fit(item),
    ]) {
      if (value != null && !parts.contains(value)) parts.add(value);
      if (parts.length == 2) break;
    }
    return parts.join(' • ');
  }

  bool _matchesSearchAndFilters(String option) {
    final item = _catalogItemFor(option);
    final query = _searchQuery;
    if (query.isNotEmpty) {
      final haystack = <String>[
        option,
        if (item != null) ...[
          item.brand ?? '',
          item.spesifikasi ?? '',
          CatalogPresentation.provider(item) ?? '',
          CatalogPresentation.type(item) ?? '',
          CatalogPresentation.material(item) ?? '',
        ] else
          ...?_optionSpecs[option]?.values,
      ].join(' ').toLowerCase();
      if (!haystack.contains(query)) return false;
    }
    if (!_isEducationOrFashion) return true;
    final isEducation = _selectedCategory == CatalogPresentation.education;
    if (isEducation) {
      final method = _activeFilters['method'];
      if (method != null && method.isNotEmpty) {
        if (item == null ||
            CatalogPresentation.learningMethod(item) != method) {
          return false;
        }
      }
    } else {
      for (final entry in _activeFilters.entries) {
        if (entry.key == 'price_band' || entry.value.isEmpty) continue;
        if (item == null) return false;
        final values = CatalogPresentation.filterValues(item, entry.key);
        if (!values.any(
          (value) => value.toLowerCase() == entry.value.toLowerCase(),
        )) {
          return false;
        }
      }
    }
    final band = _activeFilters['price_band'];
    if (band != null && band.isNotEmpty) {
      final price = item?.harga;
      if (price == null) return false;
      switch (band) {
        case 'under_1m':
          if (price >= 1000000) return false;
        case '1m_5m':
          if (price < 1000000 || price > 5000000) return false;
        case 'over_5m':
          if (price <= 5000000) return false;
      }
    }
    return true;
  }

  List<String> get _filteredOptions {
    final base = _availableOptions;
    if (!_isEducationOrFashion) return base;
    final filtered = base.where(_matchesSearchAndFilters).toList();
    double priceOf(String option) =>
        _catalogItemFor(option)?.harga ?? double.infinity;
    int byName(String a, String b) =>
        a.toLowerCase().compareTo(b.toLowerCase());
    switch (_sortBy) {
      case 'name':
        filtered.sort(byName);
      case 'price_asc':
        filtered.sort((a, b) {
          final pa = priceOf(a);
          final pb = priceOf(b);
          if (pa == pb) return byName(a, b);
          return pa.compareTo(pb);
        });
      case 'price_desc':
        filtered.sort((a, b) {
          final pa = priceOf(a);
          final pb = priceOf(b);
          if (pa == pb) return byName(a, b);
          if (pa == double.infinity) return 1;
          if (pb == double.infinity) return -1;
          return pb.compareTo(pa);
        });
    }
    return filtered;
  }

  bool get _hasActiveCatalogFilters =>
      _searchQuery.isNotEmpty ||
      _sortBy != null ||
      _activeFilters.values.any((value) => value.isNotEmpty);

  void _resetCatalogFilters() {
    setState(() {
      _searchQuery = '';
      _searchController.clear();
      _sortBy = null;
      _activeFilters.clear();
    });
  }

  List<String> _fashionFilterKeys() {
    final subcategory = _selectedSubcategory;
    final allowed =
        CatalogPresentation.fashionFiltersBySubcategory[subcategory] ??
        const <String>[];
    final items = _availableOptions
        .map(_catalogItemFor)
        .whereType<KatalogItem>()
        .toList();
    bool has(String key) => items.any(
      (item) => CatalogPresentation.filterValues(item, key).isNotEmpty,
    );
    return [
      if (has('gender')) 'gender',
      for (final key in allowed)
        if (has(key)) key,
    ];
  }

  List<String> _filterValuesFor(String key) {
    final values = <String>{};
    for (final option in _availableOptions) {
      final item = _catalogItemFor(option);
      if (item == null) continue;
      values.addAll(CatalogPresentation.filterValues(item, key));
    }
    return values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  List<String> _learningMethodValues() {
    final values = <String>{};
    for (final option in _availableOptions) {
      final item = _catalogItemFor(option);
      if (item == null) continue;
      final method = CatalogPresentation.learningMethod(item);
      if (method != null) values.add(method);
    }
    final list = <String>[
      for (final method in LearningMethodInfo.methods)
        if (values.contains(method)) method,
    ];
    for (final value in values) {
      if (!list.contains(value)) list.add(value);
    }
    return list;
  }

  bool get _hasPriceData => _availableOptions
      .map(_catalogItemFor)
      .whereType<KatalogItem>()
      .any((item) => item.harga != null);

  void _addSingleOption(String option) {
    if (_selectedOptions.contains(option)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$option is already in your comparison list.')),
      );
      return;
    }
    if (_selectedOptions.length >= _maxOptions) {
      unawaited(_showOptionLimitDialog(_maxOptions));
      return;
    }
    setState(() => _tappedOptions.remove(option));
    _addOptions([option]);
    if (_selectedOptions.contains(option)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$option added to your comparison list.'),
          backgroundColor: AppColors.success80,
        ),
      );
    }
  }

  void _scrollToOptionsList() {
    setState(() => _detailOption = null);
    if (_catalogOptionsScrollController.hasClients) {
      _catalogOptionsScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final optionsContext = _optionsListKey.currentContext;
      if (optionsContext == null) return;
      Scrollable.ensureVisible(
        optionsContext,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
        alignment: 0.05,
      );
    });
  }

  IconData _subcategoryIcon(String? subcategory) {
    return switch (subcategory) {
      'Course' => Icons.menu_book_rounded,
      'Certification' => Icons.verified_rounded,
      'Bootcamp' => Icons.rocket_launch_rounded,
      'University' => Icons.account_balance_rounded,
      'Training Program' => Icons.school_rounded,
      'Dress' => Icons.checkroom_rounded,
      'Shoes' => Icons.directions_walk_rounded,
      'Accessories' => Icons.watch_rounded,
      'Bags' => Icons.shopping_bag_rounded,
      'Jewelry' => Icons.diamond_rounded,
      'Outerwear' => Icons.ac_unit_rounded,
      'Upperwear' => Icons.dry_cleaning_rounded,
      'Lowerwear' => Icons.accessibility_new_rounded,
      'Laptop' => Icons.laptop_mac_rounded,
      'Smartphone' => Icons.smartphone_rounded,
      'Tablet' => Icons.tablet_mac_rounded,
      'Monitor' => Icons.monitor_rounded,
      'Gaming PC' => Icons.sports_esports_rounded,
      'Processor' => Icons.memory_rounded,
      'Graphics Card' => Icons.developer_board_rounded,
      _ => Icons.category_rounded,
    };
  }

  Color get _catalogAccent => _selectedCategory == CatalogPresentation.education
      ? AppColors.primary88
      : _selectedCategory == CatalogPresentation.fashion
      ? AppColors.primaryDark
      : AppColors.categoryTechnology;

  String get _categoryIconAsset =>
      _selectedCategory == CatalogPresentation.education
      ? 'assets/icons/education.png'
      : 'assets/icons/fashion.png';

  Widget _buildSubcategoryCards() {
    final subcategories =
        _catalogSubcategoriesByCategory[_selectedCategory] ??
        _subcategories[_selectedCategory] ??
        const <String>[];
    final isEducation = _selectedCategory == CatalogPresentation.education;
    final isFashion = _selectedCategory == CatalogPresentation.fashion;
    final accent = _catalogAccent;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 900
            ? 4
            : width >= 600
            ? 3
            : 2;
        const spacing = AppSpacing.md;
        final cardWidth = (width - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: subcategories.map((sub) {
            final isSelected = _selectedSubcategory == sub;
            final count = _subcategoryCounts[sub];
            final description =
                CatalogPresentation.subcategoryDescriptions[sub];
            final unit = isEducation
                ? (count == 1 ? 'program' : 'programs')
                : (count == 1 ? 'product' : 'products');
            return SizedBox(
              width: cardWidth,
              height: 200,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: Key('subcategory-card-$sub'),
                  onTap: () => _selectSubcategory(sub),
                  borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? accent.withValues(alpha: 0.14)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.cardRadius,
                      ),
                      border: Border.all(
                        color: isSelected ? accent : AppColors.border,
                        width: isSelected ? 1.6 : 1,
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: isEducation || isFashion
                                  ? Image.asset(
                                      _categoryIconAsset,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, _, _) => Icon(
                                        _subcategoryIcon(sub),
                                        color: accent,
                                        size: 24,
                                      ),
                                    )
                                  : Icon(
                                      _subcategoryIcon(sub),
                                      color: accent,
                                      size: 24,
                                    ),
                            ),
                            const Spacer(),
                            if (isSelected)
                              Icon(
                                Icons.check_circle_rounded,
                                color: accent,
                                size: 20,
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          sub,
                          style: AppTypography.smallSemibold.copyWith(
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (description != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              description,
                              style: AppTypography.small.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                              ),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        const Spacer(),
                        if (count != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              '$count $unit',
                              style: AppTypography.small.copyWith(
                                color: accent,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _catalogDropdown({
    required Key key,
    required String value,
    required Map<String, String> options,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          key: key,
          value: options.containsKey(value) ? value : options.keys.first,
          isExpanded: true,
          isDense: true,
          borderRadius: BorderRadius.circular(12),
          style: AppTypography.small.copyWith(color: AppColors.textPrimary),
          items: options.entries
              .map(
                (entry) => DropdownMenuItem<String>(
                  value: entry.key,
                  child: Text(entry.value, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildCatalogFilters() {
    final isEducation = _selectedCategory == CatalogPresentation.education;
    final methods = isEducation ? _learningMethodValues() : const <String>[];
    final filterKeys = isEducation ? const <String>[] : _fashionFilterKeys();
    const sortOptions = {
      'default': 'Sort: Default',
      'name': 'Name (A–Z)',
      'price_asc': 'Price: Low to High',
      'price_desc': 'Price: High to Low',
    };
    const priceOptions = {
      '': 'Price: Any',
      'under_1m': 'Price: < Rp 1 jt',
      '1m_5m': 'Price: Rp 1 – 5 jt',
      'over_5m': 'Price: > Rp 5 jt',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.tune_rounded,
              size: 16,
              color: AppColors.textPurple,
            ),
            const SizedBox(width: 6),
            Text(
              'Filter & Sort',
              style: AppTypography.smallSemibold.copyWith(
                color: AppColors.textPurple,
              ),
            ),
            const Spacer(),
            if (_hasActiveCatalogFilters)
              TextButton(
                key: const Key('reset-catalog-filters'),
                onPressed: _resetCatalogFilters,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Reset'),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            SizedBox(
              width: 190,
              child: _catalogDropdown(
                key: const Key('catalog-sort'),
                value: _sortBy ?? 'default',
                options: sortOptions,
                onChanged: (value) =>
                    setState(() => _sortBy = value == 'default' ? null : value),
              ),
            ),
            if (isEducation && methods.isNotEmpty)
              SizedBox(
                width: 190,
                child: _catalogDropdown(
                  key: const Key('catalog-filter-method'),
                  value: _activeFilters['method'] ?? '',
                  options: {
                    '': 'Learning method: Any',
                    for (final method in methods) method: method,
                  },
                  onChanged: (value) => setState(() {
                    if (value == null || value.isEmpty) {
                      _activeFilters.remove('method');
                    } else {
                      _activeFilters['method'] = value;
                    }
                  }),
                ),
              ),
            if (_hasPriceData)
              SizedBox(
                width: 190,
                child: _catalogDropdown(
                  key: const Key('catalog-filter-price'),
                  value: _activeFilters['price_band'] ?? '',
                  options: priceOptions,
                  onChanged: (value) => setState(() {
                    if (value == null || value.isEmpty) {
                      _activeFilters.remove('price_band');
                    } else {
                      _activeFilters['price_band'] = value;
                    }
                  }),
                ),
              ),
            for (final key in filterKeys)
              SizedBox(
                width: 190,
                child: _catalogDropdown(
                  key: Key('catalog-filter-$key'),
                  value: _activeFilters[key] ?? '',
                  options: {
                    '': '${CatalogPresentation.filterLabels[key] ?? key}: Any',
                    for (final value in _filterValuesFor(key)) value: value,
                  },
                  onChanged: (value) => setState(() {
                    if (value == null || value.isEmpty) {
                      _activeFilters.remove(key);
                    } else {
                      _activeFilters[key] = value;
                    }
                  }),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildRichOptionCard(String option, bool isAdded, bool isTapped) {
    final item = _catalogItemFor(option);
    final isEducation = _selectedCategory == CatalogPresentation.education;
    final accent = _catalogAccent;
    final priceText = _priceTextFor(item);
    String subtitle;
    String details;
    if (isEducation) {
      final provider = item == null ? null : CatalogPresentation.provider(item);
      final duration = item == null
          ? null
          : CatalogPresentation.attr(item, const ['duration', 'validity']);
      final method = item == null
          ? null
          : CatalogPresentation.learningMethod(item);
      final extra = <String>[];
      if (item != null) {
        for (final keys in const [
          ['level'],
          ['type'],
          ['study_program'],
          ['field', 'cluster'],
          ['location'],
          ['curriculum', 'materials'],
        ]) {
          final value = CatalogPresentation.attr(item, keys);
          if (value != null && !extra.contains(value)) extra.add(value);
          if (extra.length == 2) break;
        }
      }
      subtitle = [
        provider,
        priceText,
      ].where((value) => value != null && value.isNotEmpty).join(' • ');
      details = [
        duration,
        method,
        ...extra,
      ].where((value) => value != null && value.isNotEmpty).join(' • ');
    } else {
      final brand = item == null ? null : CatalogPresentation.brand(item);
      final gender = item == null ? null : CatalogPresentation.gender(item);
      final shortInfo = item == null ? '' : _fashionShortInfo(item);
      subtitle = [
        brand,
        priceText,
      ].where((value) => value != null && value.isNotEmpty).join(' • ');
      details = [
        gender,
        shortInfo,
      ].where((value) => value != null && value.isNotEmpty).join(' • ');
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                if (_detailOption == option) {
                  _hideOptionDetail(option);
                  return;
                }
                if (!isAdded && !isTapped) _toggleTapOption(option);
                _showOptionDetail(option);
              },
              borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: isAdded
                      ? AppColors.primary20
                      : (isTapped
                            ? AppColors.primary88.withValues(alpha: 0.1)
                            : Colors.white),
                  borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                  border: Border.all(
                    color: isAdded || isTapped
                        ? AppColors.primary88
                        : AppColors.border,
                    width: isAdded || isTapped ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _subcategoryIcon(_selectedSubcategory),
                        color: accent,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            option,
                            style: AppTypography.body.copyWith(
                              color: isAdded
                                  ? AppColors.primary88
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (subtitle.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                subtitle,
                                style: AppTypography.small.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          if (details.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 1),
                              child: Text(
                                details,
                                style: AppTypography.small.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (isAdded)
                      const Icon(
                        Icons.check_circle,
                        color: AppColors.primary88,
                        size: 20,
                      )
                    else if (isTapped)
                      const Icon(
                        Icons.radio_button_checked,
                        color: AppColors.primary88,
                        size: 20,
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (_detailOption == option) _buildOptionDetail(option),
        ],
      ),
    );
  }

  Widget _buildDetailRows(List<MapEntry<String, String>> rows) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: rows
          .map(
            (row) => Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 132,
                    child: Text(
                      row.key,
                      style: AppTypography.small.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      row.value,
                      style: AppTypography.smallSemibold.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildVariantSelector(KatalogItem item) {
    final sizes = CatalogPresentation.sizes(item);
    final colors = CatalogPresentation.colors(item);
    Widget chips(
      List<String> values,
      String? selected,
      ValueChanged<String> onTap,
      String prefix,
    ) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: values.map((value) {
          final isSelected = selected == value;
          return ChoiceChip(
            key: Key('variant-$prefix-$value'),
            label: Text(
              value,
              style: AppTypography.small.copyWith(
                color: isSelected ? Colors.white : AppColors.textPrimary,
                fontSize: 11,
              ),
            ),
            selected: isSelected,
            onSelected: (_) => onTap(value),
            selectedColor: AppColors.primary88,
            backgroundColor: Colors.white,
            side: BorderSide(
              color: isSelected ? AppColors.primary88 : AppColors.border,
            ),
          );
        }).toList(),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildOptionDetailTitle('Available variants'),
        if (sizes.isEmpty && colors.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              'No size or color variants are recorded for this product.',
              style: AppTypography.small.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          )
        else ...[
          if (sizes.isNotEmpty) ...[
            Text(
              'Size',
              style: AppTypography.small.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            chips(
              sizes,
              _selectedVariantSize,
              (value) => setState(
                () => _selectedVariantSize = _selectedVariantSize == value
                    ? null
                    : value,
              ),
              'size',
            ),
            const SizedBox(height: 8),
          ],
          if (colors.isNotEmpty) ...[
            Text(
              'Color',
              style: AppTypography.small.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            chips(
              colors,
              _selectedVariantColor,
              (value) => setState(
                () => _selectedVariantColor = _selectedVariantColor == value
                    ? null
                    : value,
              ),
              'color',
            ),
            const SizedBox(height: 8),
          ],
          Text(
            'Size and color are variants of this product. The product stays one '
            'alternative.',
            style: AppTypography.small.copyWith(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDetailActionRow(String option, {required bool isAdded}) {
    if (isAdded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle,
                color: AppColors.success80,
                size: 18,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Added to comparison',
                  style: AppTypography.smallSemibold.copyWith(
                    color: AppColors.success80,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            key: const Key('select-another-option'),
            onPressed: _scrollToOptionsList,
            icon: const Icon(Icons.list_alt_rounded, size: 18),
            label: const Text('Select another option'),
          ),
        ],
      );
    }
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: FilledButton.icon(
        key: const Key('add-option-from-detail'),
        onPressed: () => _addSingleOption(option),
        icon: const Icon(Icons.add_circle_outline, size: 18),
        label: const Text('Add Option'),
      ),
    );
  }

  /// Bounds the options list for every category and scrolls it inside the
  /// section, so the page keeps its normal length when a subcategory has many
  /// options.
  Widget _buildScrollableOptionsList() {
    final maxHeight = (MediaQuery.sizeOf(context).height * 0.55).clamp(
      280.0,
      460.0,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Scrollbar(
        controller: _catalogOptionsScrollController,
        thumbVisibility: true,
        child: SingleChildScrollView(
          key: const Key('catalog-options-scroll'),
          controller: _catalogOptionsScrollController,
          padding: const EdgeInsets.only(right: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _filteredOptions.map((option) {
              final isAdded = _selectedOptions.contains(option);
              final isTapped = _tappedOptions.contains(option);
              if (_isEducationOrFashion) {
                return _buildRichOptionCard(option, isAdded, isTapped);
              }
              return _buildLegacyOptionCard(option, isAdded, isTapped);
            }).toList(),
          ),
        ),
      ),
    );
  }

  /// Option card used by Technology (curated option list).
  Widget _buildLegacyOptionCard(String option, bool isAdded, bool isTapped) {
    final specSummary = _optionSummaryFor(option);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                // Tapping an opened option unchecks it and hides the
                // detail panel; tapping again shows it.
                if (_detailOption == option) {
                  _hideOptionDetail(option);
                  return;
                }
                if (!isAdded && !isTapped) _toggleTapOption(option);
                _showOptionDetail(option);
              },
              borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: isAdded
                      ? AppColors.primary20
                      : (isTapped
                            ? AppColors.primary88.withValues(alpha: 0.1)
                            : Colors.transparent),
                  borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                  border: Border.all(
                    color: isAdded
                        ? AppColors.primary88
                        : (isTapped ? AppColors.primary88 : AppColors.border),
                    width: isAdded || isTapped ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            option,
                            style: AppTypography.body.copyWith(
                              color: isAdded
                                  ? AppColors.primary88
                                  : AppColors.textPrimary,
                              fontWeight: isAdded
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isAdded)
                          const Icon(
                            Icons.check_circle,
                            color: AppColors.primary88,
                            size: 20,
                          )
                        else if (isTapped)
                          const Icon(
                            Icons.radio_button_checked,
                            color: AppColors.primary88,
                            size: 20,
                          ),
                      ],
                    ),
                    if (specSummary != null && specSummary.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline,
                              size: 14,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                specSummary,
                                style: AppTypography.small.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (_detailOption == option) _buildOptionDetail(option),
        ],
      ),
    );
  }

  Widget _buildEmptyCatalogState() {
    final hasCatalogOptions = _availableOptions.isNotEmpty;
    final accent = _catalogAccent;
    return Container(
      key: const Key('catalog-empty-state'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xl,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(
            hasCatalogOptions
                ? Icons.search_off_rounded
                : Icons.inventory_2_outlined,
            color: accent,
            size: 34,
          ),
          const SizedBox(height: 8),
          Text(
            hasCatalogOptions
                ? 'No alternatives match your search or filters.'
                : 'No alternatives are available for this subcategory yet.',
            textAlign: TextAlign.center,
            style: AppTypography.small.copyWith(color: AppColors.textSecondary),
          ),
          if (hasCatalogOptions && _hasActiveCatalogFilters) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: _resetCatalogFilters,
              child: const Text('Reset filters'),
            ),
          ],
        ],
      ),
    );
  }

  void _toggleTapOption(String option) {
    setState(() {
      if (_tappedOptions.contains(option)) {
        _tappedOptions.remove(option);
      } else {
        _tappedOptions.add(option);
      }
    });
  }

  void _showAddCriteriaDialog() {
    if (_selectedCategory == null || _selectedSubcategory == null) {
      _showPersonalOptionMessage(
        'Select a category and subcategory before adding a criterion.',
      );
      return;
    }
    _newCriteriaController.clear();
    var isSaving = false;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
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
                enabled: !isSaving,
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
                onSubmitted: (_) => _saveNewCriteria(
                  dialogContext,
                  (saving) => setDialogState(() => isSaving = saving),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _newCriteriaController,
                builder: (context, value, _) {
                  final name = value.text.trim();
                  if (name.isEmpty) {
                    return Text(
                      'The app sets the direction automatically from the '
                      'criterion name. You do not need to choose.',
                      style: AppTypography.small.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    );
                  }
                  final classification = CriterionClassifier.classify(name);
                  return Text(
                    '$name · ${classification.directionLabel}. '
                    '${classification.explanation}',
                    style: AppTypography.small.copyWith(
                      color: AppColors.textPrimary,
                      fontSize: 11,
                    ),
                  );
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSaving
                  ? null
                  : () => Navigator.of(dialogContext).pop(),
              child: Text(
                'Cancel',
                style: AppTypography.smallSemibold.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () => _saveNewCriteria(
                      dialogContext,
                      (saving) => setDialogState(() => isSaving = saving),
                    ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary88,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
                ),
              ),
              child: isSaving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveNewCriteria(
    BuildContext dialogContext,
    void Function(bool isSaving) setDialogSaving,
  ) async {
    final name = _newCriteriaController.text.trim();
    final category = _selectedCategory;
    final subcategory = _selectedSubcategory;
    if (name.isEmpty) {
      _showPersonalOptionMessage('Enter a criterion name.');
      return;
    }
    if (category == null || subcategory == null) {
      _showPersonalOptionMessage(
        'Select a category and subcategory before adding a criterion.',
      );
      return;
    }
    if (_selectedCriteria.keys.any(
      (criterion) => criterion.toLowerCase() == name.toLowerCase(),
    )) {
      _showPersonalOptionMessage('A criterion with this name already exists.');
      return;
    }

    final repository = Provider.of<PersonalCriteriaRepository?>(
      dialogContext,
      listen: false,
    );
    if (repository == null) {
      _showPersonalOptionMessage(
        'Personal criteria storage is unavailable. Please try again later.',
      );
      return;
    }

    setState(() {
      _isSavingPersonalCriteria = true;
      _personalCriteriaError = null;
    });
    setDialogSaving(true);
    try {
      final savedName = await repository.addMyCriterion(
        category: category,
        subcategory: subcategory,
        name: name,
      );
      if (!mounted) return;
      setState(() {
        _personalCriteria.add(savedName);
        _selectedCriteria[savedName] = false;
        _isSavingPersonalCriteria = false;
      });
      if (dialogContext.mounted) {
        Navigator.of(dialogContext).pop();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSavingPersonalCriteria = false;
        _personalCriteriaError = 'Could not save your criterion: $error';
      });
      if (dialogContext.mounted) setDialogSaving(false);
      _showPersonalOptionMessage('Could not save your criterion: $error');
    }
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
          TextField(
            key: _optionsListKey,
            controller: _searchController,
            onChanged: (value) =>
                setState(() => _searchQuery = value.trim().toLowerCase()),
            decoration: InputDecoration(
              hintText: 'Search for options',
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      key: const Key('clear-catalog-search'),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => setState(() {
                        _searchQuery = '';
                        _searchController.clear();
                      }),
                    ),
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
                borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                borderSide: const BorderSide(color: AppColors.primary88),
              ),
            ),
          ),
          if (_isEducationOrFashion) ...[
            const SizedBox(height: AppSpacing.md),
            _buildCatalogFilters(),
          ],
          const SizedBox(height: AppSpacing.md),

          if (_filteredOptions.isEmpty) _buildEmptyCatalogState(),

          if (_filteredOptions.isNotEmpty) _buildScrollableOptionsList(),
          const SizedBox(height: AppSpacing.lg),

          // Manual option input (option not found in catalog)
          Text(
            "Option not in the list? Add it manually",
            style: AppTypography.small.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('personal-option-name'),
                  controller: _manualOptionController,
                  autofocus: false,
                  decoration: InputDecoration(
                    hintText: 'Type option name (e.g. custom laptop model)',
                    prefixIcon: const Icon(
                      Icons.edit,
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
                  onSubmitted: (_) => _addManualOption(),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SizedBox(
                height: 44,
                child: OutlinedButton(
                  key: const Key('add-personal-option'),
                  onPressed:
                      _manualOptionController.text.trim().isEmpty ||
                          _isSavingPersonalOption
                      ? null
                      : _addManualOption,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.inputRadius,
                      ),
                    ),
                  ),
                  child: const Icon(
                    Icons.add,
                    size: 20,
                    color: AppColors.textPurple,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          if (_isLoadingPersonalOptions) ...[
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: AppSpacing.md),
          ],
          if (_personalOptionsError != null) ...[
            Text(
              _personalOptionsError!,
              style: AppTypography.small.copyWith(color: AppColors.error80),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // Saved options are private and scoped to the current account.
          if (_personalOptions.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.primary20,
                borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.person_outline,
                        color: AppColors.primary88,
                        size: 18,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          'My saved options (${_selectedSubcategory ?? ''})',
                          style: AppTypography.smallSemibold.copyWith(
                            color: AppColors.primary88,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Only you can see these options. They are saved under '
                    'this subcategory in your account.',
                    style: AppTypography.small.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ..._personalOptions.map((option) {
                    final isSelected = _selectedOptions.contains(option.name);
                    final summary = _optionSummaryFor(option.name);
                    return Container(
                      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.inputRadius,
                        ),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.person_outline,
                                      size: 16,
                                      color: AppColors.primary88,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Expanded(
                                      child: Text(
                                        option.name,
                                        style: AppTypography.sectionInnerTitle
                                            .copyWith(
                                              color: AppColors.textPrimary,
                                            ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle,
                                  color: AppColors.primary88,
                                  size: 20,
                                )
                              else
                                IconButton(
                                  key: Key(
                                    'select-personal-option-${option.id}',
                                  ),
                                  onPressed: () =>
                                      _addManualOptionToSelection(option.name),
                                  icon: const Icon(
                                    Icons.add_circle_outline,
                                    color: AppColors.textPurple,
                                    size: 20,
                                  ),
                                ),
                              IconButton(
                                key: Key('edit-personal-option-${option.id}'),
                                tooltip: 'Edit ${option.name}',
                                onPressed: () => _editPersonalOption(option),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                key: Key('delete-personal-option-${option.id}'),
                                tooltip: 'Delete ${option.name}',
                                onPressed: () => _deletePersonalOption(option),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: AppColors.error80,
                                ),
                              ),
                            ],
                          ),
                          if (summary != null && summary.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              summary,
                              style: AppTypography.small.copyWith(
                                color: AppColors.textSecondary,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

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
              final isManual = _personalOptionByName(option) != null;
              final specs = _optionSpecs[option];
              final specSummary = specs != null && _selectedSubcategory != null
                  ? _specSummaryForSubcategory(specs, _selectedSubcategory!)
                  : null;
              return Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              if (isManual)
                                const Icon(
                                  Icons.person_add,
                                  size: 16,
                                  color: AppColors.warning80,
                                ),
                              if (isManual)
                                const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  option,
                                  style: AppTypography.sectionInnerTitle,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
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
                    if (specSummary != null && specSummary.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.info_outline,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              specSummary,
                              style: AppTypography.small.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 2,
                            ),
                          ),
                        ],
                      ),
                    ],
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
          final classification = CriterionClassifier.classify(entry.key);
          final dataType = SawInputBuilder.dataTypeFor(
            entry.key,
            attributeKey: _attributeKeyFor(entry.key),
          );
          final preference = _preferences[entry.key];
          final subtitle = dataType == CriterionDataType.categorical
              ? (preference == null || preference.isEmpty
                    ? 'Choose your preference'
                    : 'Your preference: $preference')
              : classification.directionLabel;
          return CheckboxListTile(
            value: entry.value,
            onChanged: (value) => _toggleCriteria(entry.key),
            title: Text(entry.key, style: AppTypography.body),
            subtitle: Text(
              subtitle,
              style: AppTypography.small.copyWith(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            dense: true,
            activeColor: AppColors.primary88,
            checkColor: Colors.white,
          );
        }),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }

  /// Pilihan preferensi untuk kriteria categorical yang dicentang pengguna.
  /// Nilai mapping: cocok = 5, pilihan lain = 1, selalu Benefit.
  Widget _buildPreferenceSection() {
    final selected = _selectedCriteria.entries
        .where((entry) => entry.value && _requiresPreference(entry.key))
        .map((entry) => entry.key)
        .toList();
    if (selected.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final criterion in selected) ...[
          const SizedBox(height: AppSpacing.sm),
          _buildPreferenceCard(criterion),
        ],
      ],
    );
  }

  Widget _buildPreferenceCard(String criterion) {
    final values = _preferenceValuesFor(criterion);
    final chosen = _preferences[criterion];
    final isLearningMethod = CriterionDataTypeClassifier.isLearningMethod(
      criterion,
      attributeKey: _attributeKeyFor(criterion),
    );
    final question = isLearningMethod
        ? 'Which learning method do you prioritize?'
        : 'Which $criterion do you prioritize?';
    final criterionDescription = PreferenceInfo.descriptionFor(
      criterion,
      attributeKey: _attributeKeyFor(criterion),
    );
    final missingOptions = _missingPreferenceOptions(criterion);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.primary20,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.primary60),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            criterion,
            style: AppTypography.sectionInnerTitle.copyWith(fontSize: 15),
          ),
          const SizedBox(height: 2),
          Text(
            '$question Matching choice scores 5, other choices score 1 '
            '(higher is better).',
            style: AppTypography.small.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          if (criterionDescription != null) ...[
            const SizedBox(height: 2),
            Text(
              criterionDescription,
              style: AppTypography.small.copyWith(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
          if (missingOptions.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'No ${criterion.toLowerCase()} data for '
              '${missingOptions.join(', ')}. These options score 1 and do not '
              'match your preference.',
              style: AppTypography.small.copyWith(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          if (values.isEmpty)
            Text(
              'No choices are recorded for the selected options.',
              style: AppTypography.small.copyWith(
                color: AppColors.textSecondary,
              ),
            )
          else
            ...values.map((value) {
              final selectedValue = chosen == value;
              final description = _preferenceDescription(criterion, value);
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: InkWell(
                  key: Key('preference-$criterion-$value'),
                  borderRadius: BorderRadius.circular(AppSpacing.sm),
                  onTap: () => setState(() => _preferences[criterion] = value),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          selectedValue
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          size: 20,
                          color: selectedValue
                              ? AppColors.primary88
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(value, style: AppTypography.body),
                              if (description != null)
                                Text(
                                  description,
                                  style: AppTypography.small.copyWith(
                                    color: AppColors.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          if (chosen != null &&
              chosen.isNotEmpty &&
              _selectedOptions.isNotEmpty) ...[
            const Divider(height: 20),
            Text(
              'Value mapping preview',
              style: AppTypography.smallSemibold.copyWith(
                color: AppColors.textPurple,
              ),
            ),
            const SizedBox(height: 4),
            ..._mappingPreviewRows(criterion, chosen).map((row) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(row.$1, style: AppTypography.small),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        SizedBox(
                          width: 28,
                          child: Text(
                            row.$3.toStringAsFixed(0),
                            textAlign: TextAlign.end,
                            style: AppTypography.smallSemibold,
                          ),
                        ),
                      ],
                    ),
                    if (row.$2.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              row.$2,
                              style: AppTypography.small.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 28 + AppSpacing.sm),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  /// Pilihan yang tersedia untuk preferensi [criterion].
  List<String> _preferenceValuesFor(String criterion) {
    final attributeKey = _attributeKeyFor(criterion);
    final isLearningMethod = CriterionDataTypeClassifier.isLearningMethod(
      criterion,
      attributeKey: attributeKey,
    );
    final values = <String>{};
    void collect(Iterable<String> source) {
      for (final option in source) {
        final raw = _specTextFor(criterion, _specsForOption(option));
        if (raw == null) continue;
        if (isLearningMethod) {
          final method = ValueMappingEngine.learningMethodOf(raw);
          if (method != null) values.add(method);
        }
      }
    }

    final options = _selectedOptions.isNotEmpty
        ? _selectedOptions
        : _availableOptions;
    var rawValues = <String>[];
    for (final option in options) {
      final raw = _specTextFor(criterion, _specsForOption(option));
      if (raw != null) rawValues.add(raw);
    }
    collect(options);
    if (rawValues.isEmpty && _selectedOptions.isNotEmpty) {
      // Opsi terpilih belum punya nilai: tampilkan pilihan dari katalog.
      rawValues = [
        for (final option in _availableOptions)
          if (_specTextFor(criterion, _specsForOption(option)) != null)
            _specTextFor(criterion, _specsForOption(option))!,
      ];
      collect(_availableOptions);
    }
    if (isLearningMethod) {
      // Hanya tawarkan preferensi yang benar-benar ada pada opsi. Mode netral
      // seperti Online umum atau On-campus tidak dijadikan pilihan.
      return [
        for (final method in LearningMethodInfo.methods)
          if (values.contains(method)) method,
      ];
    }
    return ValueMappingEngine.preferenceChoices(
      criterionName: criterion,
      attributeKey: attributeKey,
      rawValues: rawValues,
    );
  }

  /// Opsi terpilih yang belum punya nilai untuk [criterion].
  List<String> _missingPreferenceOptions(String criterion) {
    return [
      for (final option in _selectedOptions)
        if (_specTextFor(criterion, _specsForOption(option)) == null) option,
    ];
  }

  String? _preferenceDescription(String criterion, String value) =>
      PreferenceInfo.valueDescription(
        criterion,
        value,
        attributeKey: _attributeKeyFor(criterion),
      );

  /// Baris pratinjau mapping: (opsi, nilai mentah, skor kecocokan).
  List<(String, String, double)> _mappingPreviewRows(
    String criterion,
    String preference,
  ) {
    final rows = <(String, String, double)>[];
    for (final option in _selectedOptions) {
      final raw = _specTextFor(criterion, _specsForOption(option));
      if (raw == null) {
        rows.add((
          option,
          'No data recorded',
          ValueMappingEngine.nonMatchScore,
        ));
        continue;
      }
      final display = CriterionDataTypeClassifier.isLearningMethod(
        criterion,
        attributeKey: _attributeKeyFor(criterion),
      )
          ? (ValueMappingEngine.learningMethodOf(raw) ?? raw)
          : raw;
      final score = ValueMappingEngine.categoricalPreferenceScore(
        criterionName: criterion,
        attributeKey: _attributeKeyFor(criterion),
        rawValue: display,
        preference: preference,
      );
      rows.add((option, display, score));
    }
    return rows;
  }

  Widget _buildPrioritySliders() {
    // Hanya kriteria yang dicentang yang masuk ke set prioritas; kriteria baru
    // yang belum dicentang tidak boleh muncul di sini.
    final activePriorities = _priorities.entries.where(
      (entry) => _selectedCriteria[entry.key] ?? false,
    );
    if (activePriorities.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Text(
          'Select at least one criterion to set its priority.',
          style: AppTypography.small.copyWith(color: AppColors.textSecondary),
        ),
      );
    }
    return Column(
      children: activePriorities.map((entry) {
        final controller = _priorityControllerFor(entry.key);
        if (controller.text.isEmpty) {
          controller.text = _formatPriority(entry.value);
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
              border: Border.all(color: AppColors.primary40),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    entry.key,
                    style: AppTypography.body.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SizedBox(
                  width: 96,
                  child: TextField(
                    key: Key('priority-input-${entry.key}'),
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textAlign: TextAlign.end,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    style: AppTypography.sectionInnerTitle.copyWith(
                      color: AppColors.primaryDark,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      suffixText: '%',
                      suffixStyle: AppTypography.smallSemibold.copyWith(
                        color: AppColors.primaryDark,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      filled: true,
                      fillColor: AppColors.primary20,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: AppColors.primary60,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: AppColors.primary60,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: AppColors.primary88,
                          width: 1.4,
                        ),
                      ),
                    ),
                    onChanged: (value) =>
                        _updatePriorityFromInput(entry.key, value),
                    onTapOutside: (_) => FocusScope.of(context).unfocus(),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPriorityHint() {
    final remaining = 100 - _totalPriority;
    final isValid = _isPriorityTotalValid;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Icon(
            isValid ? Icons.check_circle_outline : Icons.info_outline,
            size: 16,
            color: isValid ? AppColors.success80 : AppColors.textSecondary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              isValid
                  ? 'The priorities add up to 100%.'
                  : 'Type each criterion percentage. ${remaining.toStringAsFixed(1)}% remaining to reach 100%.',
              style: AppTypography.small.copyWith(
                color: isValid ? AppColors.success80 : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalPriority() {
    final isValid = _isPriorityTotalValid;
    final totalLabel = isValid
        ? '100%'
        : '${_totalPriority.toStringAsFixed(2)}%';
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
            totalLabel,
            style: AppTypography.sectionTitle.copyWith(
              color: isValid ? AppColors.success80 : AppColors.error80,
            ),
          ),
        ],
      ),
    );
  }
}

class _PersonalAlternativeDetailsDialog extends StatefulWidget {
  const _PersonalAlternativeDetailsDialog({
    required this.name,
    required this.criteria,
    this.initialAttributes = const {},
    this.isNameEditable = true,
  });

  final String name;
  final List<String> criteria;
  final Map<String, dynamic> initialAttributes;
  final bool isNameEditable;

  @override
  State<_PersonalAlternativeDetailsDialog> createState() =>
      _PersonalAlternativeDetailsDialogState();
}

class _PersonalAlternativeDetailsDialogState
    extends State<_PersonalAlternativeDetailsDialog> {
  late final Map<String, TextEditingController> _controllers;
  late final TextEditingController _nameController;
  String? _validationMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.name);
    _controllers = {
      for (final criterion in widget.criteria)
        criterion: TextEditingController(
          text: widget.initialAttributes[criterion]?.toString() ?? '',
        ),
    };
  }

  @override
  void dispose() {
    _nameController.dispose();
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _validationMessage = 'Enter an option name.';
      });
      return;
    }

    final missing = _controllers.entries
        .where((entry) => entry.value.text.trim().isEmpty)
        .map((entry) => entry.key)
        .toList();
    if (missing.isNotEmpty) {
      setState(() {
        _validationMessage = 'Complete all fields: ${missing.join(', ')}.';
      });
      return;
    }

    final attributes = <String, dynamic>{};
    for (final entry in _controllers.entries) {
      final text = entry.value.text.trim();
      attributes[entry.key] = double.tryParse(text.replaceAll(',', '')) ?? text;
    }
    Navigator.of(
      context,
    ).pop(_PersonalAlternativeDetails(name: name, attributes: attributes));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Option details'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('manual-option-name'),
                controller: _nameController,
                enabled: widget.isNameEditable,
                decoration: const InputDecoration(
                  labelText: 'Option name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const Text(
                'Enter a value for each criterion in this subcategory.',
              ),
              const SizedBox(height: AppSpacing.md),
              ..._controllers.entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: TextField(
                    key: Key('manual-attribute-${entry.key}'),
                    controller: entry.value,
                    decoration: InputDecoration(
                      labelText: entry.key,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ),
              if (_validationMessage != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _validationMessage!,
                    style: const TextStyle(color: AppColors.error80),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('save-personal-option'),
          onPressed: _save,
          child: const Text('Save to My Catalog'),
        ),
      ],
    );
  }
}

class _PersonalAlternativeDetails {
  const _PersonalAlternativeDetails({
    required this.name,
    required this.attributes,
  });

  final String name;
  final Map<String, dynamic> attributes;
}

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

class _DecisionReviewDialog extends StatelessWidget {
  const _DecisionReviewDialog({
    required this.category,
    required this.subcategory,
    required this.options,
    required this.criteria,
    required this.priorities,
    required this.preferences,
    required this.totalPriority,
  });

  final String? category;
  final String? subcategory;
  final List<String> options;
  final Map<String, bool> criteria;
  final Map<String, double> priorities;
  final Map<String, String> preferences;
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
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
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
                                    if ((preferences[criterion] ?? '')
                                        .trim()
                                        .isNotEmpty)
                                      Text(
                                        'Preference: ${preferences[criterion]}',
                                        style: AppTypography.small.copyWith(
                                          color: AppColors.textSecondary,
                                          fontSize: 11,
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
                                  'Total: ${totalPriority.round()}%',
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
  const _ProcessingDecisionDialog({required this.calculate});

  final Future<SawComputation> Function() calculate;

  @override
  State<_ProcessingDecisionDialog> createState() =>
      _ProcessingDecisionDialogState();
}

class _ProcessingDecisionDialogState extends State<_ProcessingDecisionDialog> {
  static const _steps = [
    'Reviewing alternative data',
    'Applying priority weights',
    'Normalizing with max-min',
    'Calculating final scores',
  ];

  /// Perhitungan asli biasanya selesai < 1 detik. Waktu tampil minimum dibuat
  /// ~4 detik agar setiap langkah SAW terbaca, tetap di bawah batas 7 detik.
  static const _minimumVisible = Duration(milliseconds: 4000);

  Timer? _timer;
  int _completedSteps = 0;
  SawComputation? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 850), (timer) {
      if (!mounted || _result != null || _error != null) return;
      setState(() {
        if (_completedSteps < _steps.length - 1) _completedSteps++;
      });
    });
    unawaited(_run());
  }

  Future<void> _run() async {
    final startedAt = DateTime.now();
    try {
      final result = await widget.calculate();
      final elapsed = DateTime.now().difference(startedAt);
      if (elapsed < _minimumVisible) {
        await Future<void>.delayed(_minimumVisible - elapsed);
      }
      if (!mounted) return;
      _timer?.cancel();
      setState(() {
        _completedSteps = _steps.length;
        _result = result;
      });
    } catch (error) {
      _timer?.cancel();
      if (!mounted) return;
      setState(() => _error = error.toString());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isComplete = _result != null;
    final hasError = _error != null;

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
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: AppColors.textPurple),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!isComplete && !hasError)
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
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Icon(
                        hasError ? Icons.error_outline : Icons.check_circle,
                        color: hasError
                            ? AppColors.error80
                            : AppColors.success80,
                        size: 21,
                      ),
                    ),
                  Text(
                    hasError ? 'Calculation Failed' : 'Processing Decisions',
                    style: AppTypography.sectionInnerTitle.copyWith(
                      color: AppColors.textPurple,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                hasError
                    ? _error!
                    : 'MyChoice is scoring your options with SAW. The '
                          'Decision Results button appears when every step is '
                          'done.',
                textAlign: TextAlign.center,
                style: AppTypography.small.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 22),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: hasError ? 1 : _completedSteps / _steps.length,
                  minHeight: 12,
                  backgroundColor: AppColors.primary20,
                  color: hasError ? AppColors.error80 : AppColors.primary88,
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
                    onPressed: () => Navigator.of(context).pop(_result),
                    child: const Text('Decision Results'),
                  ),
                ),
              ],
              if (hasError) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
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
