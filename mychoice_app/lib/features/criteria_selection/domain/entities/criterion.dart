/// Criterion entity representing an evaluation criterion
class Criterion {
  final String id;
  final String name;
  final CriterionType type; // Benefit or Cost
  final String source; // 'suggested' or 'custom'

  /// Tipe data nilai kriteria. Menentukan cara nilai mentah diubah ke angka.
  final CriterionDataType dataType;

  Criterion({
    required this.id,
    required this.name,
    required this.type,
    required this.source,
    this.dataType = CriterionDataType.numeric,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Criterion &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          type == other.type &&
          source == other.source &&
          dataType == other.dataType;

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      type.hashCode ^
      source.hashCode ^
      dataType.hashCode;

  Criterion copyWith({
    String? id,
    String? name,
    CriterionType? type,
    String? source,
    CriterionDataType? dataType,
  }) => Criterion(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    source: source ?? this.source,
    dataType: dataType ?? this.dataType,
  );
}

enum CriterionType { benefit, cost }

extension CriterionTypeString on CriterionType {
  String get displayName => this == CriterionType.benefit ? 'Benefit' : 'Cost';

  String get shortName => this == CriterionType.benefit ? 'B' : 'C';

  /// Label sederhana untuk pengguna: arah nilai yang memberi skor lebih baik.
  String get directionLabel =>
      this == CriterionType.cost ? 'Lower is better' : 'Higher is better';
}

/// Tipe data kriteria. Mengikuti dokumen requirement SAW:
/// - numeric: harga, RAM, durasi. Langsung jadi angka.
/// - categorical: Self-paced/Live online/Computer-based exam, material. Nilai
///   mapping kecocokan.
/// - rating: kenyamanan, kualitas. Skala 1-5.
/// - boolean: sertifikat. Ya/Tidak jadi 1/0.
enum CriterionDataType { numeric, categorical, rating, boolean }

extension CriterionDataTypeString on CriterionDataType {
  String get label => switch (this) {
    CriterionDataType.numeric => 'Number',
    CriterionDataType.categorical => 'Choice',
    CriterionDataType.rating => 'Rating 1-5',
    CriterionDataType.boolean => 'Yes/No',
  };

  /// Kriteria yang nilainya ditentukan preferensi pengguna.
  bool get needsPreference => this == CriterionDataType.categorical;
}
