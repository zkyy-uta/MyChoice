import 'dart:math';

/// Kunci unik untuk satu keputusan (satu hasil keputusan).
///
/// Kuota What-If dihitung per kunci ini. Buat kunci satu kali saat keputusan
/// dihitung, lalu teruskan kunci yang sama ke semua layar hasil dan What-If
/// berikutnya. Jangan membuat kunci baru di layar hasil, karena membuka
/// ulang layar akan memberi kuota baru.
String newDecisionKey() {
  final random = Random.secure();
  final suffix = random.nextInt(0x7fffffff).toRadixString(16);
  return 'd-${DateTime.now().microsecondsSinceEpoch}-$suffix';
}
