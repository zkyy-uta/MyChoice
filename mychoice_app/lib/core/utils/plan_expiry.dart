/// Format tanggal berakhir premium tanpa menambah dependency baru.
library;

const _monthNames = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Contoh: `7 January 2027`.
String formatPlanDate(DateTime date) {
  final local = date.toLocal();
  return '${local.day} ${_monthNames[local.month - 1]} ${local.year}';
}

/// Sisa hari menuju tanggal berakhir (dibulatkan ke atas).
/// Mengembalikan 0 bila tanggal sudah lewat atau tidak ada.
int premiumDaysLeft(DateTime? expiresAt) {
  if (expiresAt == null) return 0;
  final now = DateTime.now();
  if (!expiresAt.isAfter(now)) return 0;
  return (expiresAt.difference(now).inHours / 24).ceil();
}
