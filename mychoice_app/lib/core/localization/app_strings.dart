import 'package:flutter/widgets.dart';

import 'app_language.dart';
import 'app_strings_extra.dart';

/// Simple UI translation. Call [L10nContext.tr] with the English UI text:
/// it returns Indonesian when the selected language is Bahasa Indonesia,
/// and the English text otherwise.
extension L10nContext on BuildContext {
  AppLanguage get appLanguage => AppLanguageScope.of(this);

  String tr(String english) => AppStrings.translate(english, appLanguage);

  bool get isIndonesian => appLanguage == AppLanguage.indonesian;
}

class AppStrings {
  const AppStrings._();

  static String translate(String english, AppLanguage language) {
    if (language != AppLanguage.indonesian) return english;
    final direct = _indonesian[english] ?? indonesianExtra[english];
    if (direct != null) return direct;
    return _translatePattern(english) ?? english;
  }


  /// Pattern rules for dynamic texts such as `Total: 100%`.
  static String? _translatePattern(String text) {
    final trimmed = text.trim();
    // Keep leading/trailing spaces of the original text.
    final prefix = text.substring(0, text.indexOf(trimmed));
    final suffix = text.substring(text.indexOf(trimmed) + trimmed.length);
    final translated = _translateTrimmed(trimmed);
    if (translated == null) return null;
    return '$prefix$translated$suffix';
  }

  static const Map<String, String> _couldNotActions = {
    'check the daily decision limit': 'memeriksa batas keputusan harian',
    'delete your option': 'menghapus opsi Anda',
    'load item details': 'memuat detail item',
    'load this subcategory': 'memuat subkategori ini',
    'load your saved criteria': 'memuat kriteria tersimpan Anda',
    'load your saved options': 'memuat opsi tersimpan Anda',
    'save decision': 'menyimpan keputusan',
    'save this criterion': 'menyimpan kriteria ini',
    'save this option': 'menyimpan opsi ini',
    'save your criterion': 'menyimpan kriteria Anda',
    'save your option': 'menyimpan opsi Anda',
    'update your option': 'memperbarui opsi Anda',
  };

  static const Map<String, String> _failedToActions = {
    'load alternatives': 'memuat alternatif',
    'load categories': 'memuat kategori',
    'load saved choices': 'memuat pilihan tersimpan',
    'save choice changes': 'menyimpan perubahan pilihan',
    'save choices': 'menyimpan pilihan',
    'save review': 'menyimpan ulasan',
  };

  /// Regex rules for dynamic text. `{1}` is replaced with capture group 1.
  static const List<List<String>> _rules = [
    [r'^Step (\d+): Choose Category$', 'Langkah {1}: Pilih Kategori'],
    [r'^Step (\d+): Choose Subcategory$', 'Langkah {1}: Pilih Subkategori'],
    [r'^Step (\d+): Choose Options$', 'Langkah {1}: Pilih Opsi'],
    [r'^Step (\d+): Choose Criteria$', 'Langkah {1}: Pilih Kriteria'],
    [r'^Step (\d+): Set Priorities$', 'Langkah {1}: Atur Prioritas'],
    [r'^Options Compared \((\d+)\)$', 'Opsi Dibandingkan ({1})'],
    [r'^Options Compared: (.+)$', 'Opsi Dibandingkan: {1}'],
    [r'^Options Compared \((.+)\)$', 'Opsi Dibandingkan ({1})'],
    [r'^Selected Criteria \((.+)\)$', 'Kriteria Terpilih ({1})'],
    [r'^Selected Options \((.+)\):$', 'Opsi Terpilih ({1}):'],
    [r'^Compared choices \((.+)\)$', 'Pilihan dibandingkan ({1})'],
    [r'^(\d+)% Completed$', '{1}% Selesai'],
    [r'^Comparing (.+) options$', 'Membandingkan {1} opsi'],
    [r'^(\d+) Criteria$', '{1} Kriteria'],
    [r'^(\d+) Subcategories$', '{1} Subkategori'],
    [r'^(\d+) drafts$', '{1} draf'],
    [r'^(\d+) accounts found$', '{1} akun ditemukan'],
    [r'^(.+) average rating$', '{1} rating rata-rata'],
    [r'^(\d+) reviews$', '{1} ulasan'],
    [r'^(\d+) Users$', '{1} Pengguna'],
    [r'^(\d+) users · (\d+) reviews recorded$',
      '{1} pengguna · {2} ulasan tercatat'],
    [r'^(.+) of (\d+) decisions$', '{1} dari {2} keputusan'],
    [r'^(.+) choices saved for analysis\.$',
      '{1} pilihan disimpan untuk analisis.'],
    [r'^(.+)% of total$', '{1}% dari total'],
    [r'^Incomplete · (.+)$', 'Belum lengkap · {1}'],
    [r'^All · (.+)$', 'Semua · {1}'],
    [r'^(\d+) left$', 'Sisa {1}'],
    [r'^(\d+) left for this decision\.$', 'Sisa {1} untuk keputusan ini.'],
    [r'^What-If (\d+) score: (.+)$', 'Skor What-If {1}: {2}'],
    [r'^What-If Simulations \((.+)\)$', 'Simulasi What-If ({1})'],
    [r'^What-If simulation used (.+)$', 'Simulasi What-If dipakai {1}'],
    [r'^🔁 What-If (\d+) Result$', '🔁 Hasil What-If {1}'],
    [r'^Simulation (\d+) · (.+)$', 'Simulasi {1} · {2}'],
    [r'^Score: (.+)$', 'Skor: {1}'],
    [r'^Original score: (.+)$', 'Skor awal: {1}'],
    [r'^New result: #1 (.+)$', 'Hasil baru: #1 {1}'],
    [r'^Year (.+)$', 'Tahun {1}'],
    [r'^During (.+)$', 'Selama {1}'],
    [r'^New users · (.+)$', 'Pengguna baru · {1}'],
    [r'^Why is (.+) ranked #1\?$', 'Mengapa {1} di peringkat #1?'],
    [r'^(.+) will be able to sign in to MyChoice again\.$',
      '{1} dapat masuk ke MyChoice lagi.'],
    [r'^(.+) will no longer be able to sign in to MyChoice\. '
        r'Their existing data will be kept\.$',
      '{1} tidak dapat lagi masuk ke MyChoice. Data yang ada akan disimpan.'],
    [r'^Premium package allows comparing up to (.+) options\.$',
      'Paket Premium memungkinkan membandingkan hingga {1} opsi.'],
    [r'^Maximum alternatives reached \((.+) on (.+) plan\)$',
      'Batas alternatif tercapai ({1} di paket {2})'],
    [r'^Maximum criteria reached \((.+) on (.+) plan\)$',
      'Batas kriteria tercapai ({1} di paket {2})'],
    [r'^Basic plan allows a maximum of (.+) options\. '
        r'Upgrade to Premium to select up to 10 options\.$',
      'Paket Basic maksimal {1} opsi. Upgrade ke Premium untuk memilih '
          'hingga 10 opsi.'],
    [r'^See all (\d+) options  ⌄$', 'Lihat semua {1} opsi  ⌄'],
    [r'^An 8-digit code has been sent to (.+)\. Enter the code to continue\.$',
      'Kode 8 digit telah dikirim ke {1}. Masukkan kode untuk melanjutkan.'],
    [r'^Confidence: (.+)%$', 'Keyakinan: {1}%'],
    [r'^Learn more about (.+)$', 'Pelajari lebih lanjut tentang {1}'],
    [r'^Delete "(.+)" from your personal catalog\?$',
      'Hapus "{1}" dari katalog pribadi Anda?'],
    [r'^Delete (.+)$', 'Hapus {1}'],
    [r'^Edit (.+)$', 'Ubah {1}'],
    [r'^Enter (.+)$', 'Masukkan {1}'],
    [r'^Manage criteria and options in (.+)$',
      'Kelola kriteria dan opsi di {1}'],
    [r'^Explore (.+) alternatives for your needs\.$',
      'Jelajahi alternatif {1} untuk kebutuhan Anda.'],
    [r'^Lowest in this subcategory: (.+) \((.+)\)\.$',
      'Termurah di subkategori ini: {1} ({2}).'],
    [r'^My saved options \((.+)\)$', 'Opsi tersimpan saya ({1})'],
    [r'^The values below follow the criteria of (.+)\. '
        r'Fill each one, or mark it as Not available\.$',
      'Nilai di bawah mengikuti kriteria {1}. Isi setiap nilai, atau tandai '
          'Tidak Tersedia.'],
    [r'^This ranking uses the priorities you set in What-If (\d+)\. '
        r'Your saved decision still uses the original priorities\.$',
      'Peringkat ini memakai prioritas yang Anda atur di What-If {1}. '
          'Keputusan tersimpan Anda tetap memakai prioritas awal.'],
    [r'^You have used all (\d+) What-If simulations for this decision\. '
        r'The limit is counted per decision, so you can simulate again when '
        r'you start a new decision\.$',
      'Anda sudah memakai semua {1} simulasi What-If untuk keputusan ini. '
          'Batas dihitung per keputusan, jadi Anda bisa simulasi lagi saat '
          'memulai keputusan baru.'],
    [r'^Your plan allows (\d+) What-If simulation for this decision, and '
        r'you have used (\d+)\. Upgrade to Premium to get 3 simulations per '
        r'decision\.$',
      'Paket Anda mengizinkan {1} simulasi What-If untuk keputusan ini, dan '
          'sudah dipakai {2}. Upgrade ke Premium untuk 3 simulasi per '
          'keputusan.'],
    [r'^Usage tracking is not available for these (\d+) decision records\.$',
      'Pelacakan penggunaan tidak tersedia untuk {1} catatan keputusan ini.'],
    [r'^Error Code: (.+)$', 'Kode Kesalahan: {1}'],
    [r'^Error adding alternative: (.+)$', 'Gagal menambah alternatif: {1}'],
    [r'^Reference source: (.+) \(price not checked against the official '
        r'store\)\.$',
      'Sumber referensi: {1} (harga belum dicek ke toko resmi).'],
    [r'^Source: (.+)$', 'Sumber: {1}'],
    [r'^Price: (.+)$', 'Harga: {1}'],
    [r'^Rating: (.+) stars$', 'Rating: {1} bintang'],
    [r'^Raw value: (.+)$', 'Nilai mentah: {1}'],
    [r'^Normalized: (.+)$', 'Ternormalisasi: {1}'],
    [r'^Strength: (.+)$', 'Ketahanan: {1}'],
    [r'^Specs: (.+)$', 'Spesifikasi: {1}'],
    [r'^Tap to compare: (.+)$', 'Ketuk untuk membandingkan: {1}'],
    [r'^Information: (.+)$', 'Informasi: {1}'],
    [r'^Criterion: (.+)$', 'Kriteria: {1}'],
    [r'^Criterion (.+)$', 'Kriteria {1}'],
    [r'^Premium ended on (.+) · will drop to Basic$',
      'Premium berakhir pada {1} · akan turun ke Basic'],
    [r'^Premium ended on (.+)\. This account will switch to Basic\.$',
      'Premium berakhir pada {1}. Akun ini akan beralih ke Basic.'],
    [r'^Premium ends (.+) · (.+)$', 'Premium berakhir {1} · {2}'],
    [r'^Active until (.+) · (.+)$', 'Aktif sampai {1} · {2}'],
    [r'^Excel(.+)$', 'Excel{1}'],
    [r'^(.+) · (\d+) of (\d+) What-If simulations left for this '
        r'decision\.$',
      '{1} · Sisa {2} dari {3} simulasi What-If untuk keputusan ini.'],
    [r'^(.+) feature coming soon$', 'Fitur {1} segera hadir'],
    [r'^Calculation failed: (.+)$', 'Perhitungan gagal: {1}'],
    [r'^(.+) screen is not connected yet\.$', 'Layar {1} belum terhubung.'],
    [r'^Criteria cannot be edited after saving\. (\d+) options will need '
        r'a value for it\.$',
      'Kriteria tidak dapat diubah setelah disimpan. {1} opsi perlu diisi '
          'nilainya.'],
    [r'^Original: (.+)$', 'Awal: {1}'],
    [r'^Your What-If: (.+)$', 'What-If Anda: {1}'],
    [r'^(.+) stars$', '{1} bintang'],
  ];

  static String? _translateTrimmed(String text) {
    final couldNot = RegExp(r'^Could not (.+?): (.+)$').firstMatch(text);
    if (couldNot != null) {
      final action = _couldNotActions[couldNot.group(1)!];
      if (action != null) return 'Tidak dapat $action: ${couldNot.group(2)}';
    }
    final failed = RegExp(r'^Failed to (.+?): (.+)$').firstMatch(text);
    if (failed != null) {
      final action = _failedToActions[failed.group(1)!];
      if (action != null) return 'Gagal $action: ${failed.group(2)}';
    }
    for (final rule in _rules) {
      final match = RegExp(rule[0]).firstMatch(text);
      if (match == null) continue;
      var out = rule[1];
      for (var i = 1; i <= match.groupCount; i++) {
        out = out.replaceAll('{$i}', match.group(i) ?? '');
      }
      return out;
    }
    // Generic fallbacks.
    var match = RegExp(r'^Total: (.+)$').firstMatch(text);
    if (match != null) return 'Total: ${match.group(1)}';
    match = RegExp(r'^(.+) options?$').firstMatch(text);
    if (match != null) return '${match.group(1)} opsi';
    match = RegExp(r'^(.+) selected$').firstMatch(text);
    if (match != null) return '${match.group(1)} dipilih';
    match = RegExp(r'^(.+) added$').firstMatch(text);
    if (match != null) return '${match.group(1)} ditambahkan';
    return null;
  }

  static const Map<String, String> _indonesian = {
    // Language screen
    'Language': 'Bahasa',
    'Select your language': 'Pilih bahasa Anda',
    'Save': 'Simpan',
    'Language saved.': 'Bahasa disimpan.',
    'Choose the language used by the app on this device.':
        'Pilih bahasa yang dipakai aplikasi di perangkat ini.',

    // Profile
    'My Profile': 'Profil Saya',
    'ACCOUNT': 'AKUN',
    'Personal Information': 'Informasi Pribadi',
    'Security': 'Keamanan',
    'Premium Plan': 'Paket Premium',
    'PREFERENCES': 'PREFERENSI',
    'Notification': 'Notifikasi',
    'Appearance': 'Tampilan',
    'DATA & PRIVACY': 'DATA & PRIVASI',
    'My Decision Data': 'Data Keputusan Saya',
    'Delete Account': 'Hapus Akun',
    'Delete Account?': 'Hapus Akun?',
    'Log out': 'Keluar',
    'Cancel': 'Batal',
    'Your account and all associated decision data will be permanently '
        'deleted. This action cannot be undone.':
        'Akun Anda dan semua data keputusan akan dihapus permanen. '
            'Tindakan ini tidak bisa dibatalkan.',

    // Bottom navigation
    'Home': 'Beranda',
    'Decision': 'Keputusan',
    'Insight': 'Wawasan',
    'History': 'Riwayat',
    'Profile': 'Profil',

    // Guest
    'Make Your Next Decision\nwith Confidence.':
        'Ambil Keputusan Berikutnya\ndengan Percaya Diri.',
    'Compare your options based on what matters most to you.':
        'Bandingkan pilihan Anda berdasarkan hal yang paling penting bagi Anda.',
    'Explore Categories': 'Jelajahi Kategori',
    'Popular Choices': 'Pilihan Populer',
    'Explore →': 'Jelajahi →',
    'Ready to Make a Better Choice?': 'Siap Membuat Pilihan yang Lebih Baik?',
    'Start your decision journey with MyChoice.':
        'Mulai perjalanan keputusan Anda dengan MyChoice.',
    'Create a Decision': 'Buat Keputusan',
    'Explore': 'Jelajahi',
    'Sign In': 'Masuk',
    'Discover options for your next decision.':
        'Temukan pilihan untuk keputusan berikutnya.',
    'Search categories or items...': 'Cari kategori atau item...',
    'Browse Categories': 'Jelajahi Kategori',
    'Popular Subcategories': 'Subkategori Populer',
    'Recommended Options': 'Pilihan Rekomendasi',
    'Ready to compare your options?': 'Siap membandingkan pilihan Anda?',
    'Create a decision and find what matters most to you.':
        'Buat keputusan dan temukan hal yang paling penting bagi Anda.',
    'Create New Decision': 'Buat Keputusan Baru',
    'Enter Your Selection...': 'Pilih opsi Anda...',
    'Search for options': 'Cari pilihan',
    'Determine how important each criterion is. The total weight must add up '
            'to 100%':
        'Tentukan seberapa penting setiap kriteria. Total bobot harus '
            'berjumlah 100%.',
    'Suggested criteria for comparing your options:':
        'Kriteria yang disarankan untuk membandingkan pilihan Anda:',
    'Add New Criteria': 'Tambah Kriteria Baru',
    'Enter criteria name (e.g., Price, Quality)':
        'Masukkan nama kriteria (mis. Harga, Kualitas)',
    'Add': 'Tambah',
    'Sign In Required': 'Masuk Diperlukan',
    'You are currently in Guest mode. Please sign in or create an account '
            'first to create and save your decisions.':
        'Anda sedang dalam mode Tamu. Masuk atau buat akun terlebih dahulu '
            'untuk membuat dan menyimpan keputusan Anda.',

    // Auth
    'Sign in to your\nAccount': 'Masuk ke Akun\nAnda',
    'Log in with your email and password. User or admin access is '
            'determined by the accounts role.':
        'Masuk dengan email dan kata sandi Anda. Akses pengguna atau admin '
            'ditentukan oleh peran akun.',
    'Email': 'Email',
    'Password': 'Kata Sandi',
    'Forgot password?': 'Lupa kata sandi?',
    'Log In': 'Masuk',
    'Or': 'Atau',
    'Continue with Google': 'Lanjutkan dengan Google',
    "Don't have an account? ": 'Belum punya akun? ',
    'Sign Up': 'Daftar',
    'Create Account': 'Buat Akun',
    'Create your\nAccount': 'Buat Akun\nAnda',
    'Join MyChoice to make better decisions with clear, '
            'side-by-side comparisons.':
        'Bergabung dengan MyChoice untuk membuat keputusan lebih baik dengan '
            'perbandingan berdampingan yang jelas.',
    'Full name': 'Nama lengkap',
    'At least 8 characters, 1 uppercase, 1 number':
        'Minimal 8 karakter, 1 huruf besar, 1 angka',
    'I agree to the Terms and Conditions':
        'Saya setuju dengan Syarat dan Ketentuan',
    'Registration Failed': 'Pendaftaran Gagal',
    'Check your email': 'Periksa email Anda',
    'Account successfully created! Please check your email inbox to verify '
            'your email address before logging in.':
        'Akun berhasil dibuat! Periksa kotak masuk email Anda untuk '
            'memverifikasi alamat email sebelum masuk.',
    'OK': 'OK',
    'Password is required': 'Kata sandi wajib diisi',
    'Full Name': 'Nama Lengkap',
    'Confirm Password': 'Konfirmasi Kata Sandi',
    'Already have an account? ': 'Sudah punya akun? ',
    'Please accept the Terms and Conditions to continue.':
        'Terima Syarat dan Ketentuan untuk melanjutkan.',
    'Create an account to save your decisions.':
        'Buat akun untuk menyimpan keputusan Anda.',

    // Create decision
    'Make a Decision: Select the options you want to compare and set your '
            'priorities based on your needs.':
        'Buat Keputusan: Pilih opsi yang ingin Anda bandingkan dan atur '
            'prioritas sesuai kebutuhan Anda.',
    'Choose Category': 'Pilih Kategori',
    'Choose Subcategory': 'Pilih Subkategori',
    'Options Compared': 'Pilihan yang Dibandingkan',
    'Criteria': 'Kriteria',
    'Add Criteria': 'Tambah Kriteria',
    'Set Priorities': 'Atur Prioritas',
    'Split evenly': 'Bagi rata',
    'Make a Decision': 'Buat Keputusan',
    'Checking limit...': 'Memeriksa batas...',
    'Total': 'Total',
    'The priorities add up to 100%.': 'Prioritas berjumlah 100%.',
    'Select at least one criterion to set its priority.':
        'Pilih setidaknya satu kriteria untuk mengatur prioritasnya.',
    'Enter a percentage for each criterion (0-100). The total is '
            'checked automatically.':
        'Masukkan persentase untuk setiap kriteria (0-100). Totalnya '
            'diperiksa otomatis.',
    'Suggested criteria for comparing your options. Criteria '
            'without a number in the catalog are not listed.':
        'Kriteria yang disarankan untuk membandingkan pilihan Anda. Kriteria '
            'tanpa angka di katalog tidak ditampilkan.',
    'Select a category and subcategory to add personal criteria.':
        'Pilih kategori dan subkategori untuk menambah kriteria pribadi.',

    // AI Suggestion
    'AI Suggestion': 'Saran AI',
    'AI Weight Suggestion': 'Saran Bobot AI',
    'Let AI suggest priority weights for your selected criteria before you '
            'calculate with SAW.':
        'Biarkan AI menyarankan bobot prioritas untuk kriteria yang Anda pilih '
            'sebelum menghitung dengan SAW.',
    'What is this decision for? (optional)':
        'Untuk apa keputusan ini? (opsional)',
    'Budget limit (optional)': 'Batas anggaran (opsional)',
    'Get AI Suggestion': 'Dapatkan Saran AI',
    'Thinking...': 'Berpikir...',
    'Apply Weights': 'Terapkan Bobot',
    'Close': 'Tutup',
    'AI weights applied. You can still edit them.':
        'Bobot AI sudah diterapkan. Anda tetap bisa mengubahnya.',
    'AI only gives a starting recommendation. You have the final decision.':
        'AI hanya memberi rekomendasi awal. Anda tetap yang memutuskan.',
    'Recommended weights': 'Rekomendasi bobot',
    'Higher is better': 'Semakin tinggi semakin baik',
    'Lower is better': 'Semakin rendah semakin baik',
    'Try again': 'Coba lagi',
    'AI request failed. Check your connection and try again.':
        'Permintaan AI gagal. Periksa koneksi Anda lalu coba lagi.',
  };
}
