/// Immutable record of a saved rainwater collection calculation.
class CalculationRecord {
  const CalculationRecord({
    required this.id,
    required this.roofAreaSqM,
    required this.rainfallMm,
    required this.runoffCoefficient,
    required this.estimatedLiters,
    required this.createdAt,
    this.label,
  });

  final String id;
  final double roofAreaSqM;
  final double rainfallMm;
  final double runoffCoefficient;
  final double estimatedLiters;
  final DateTime createdAt;
  final String? label;

  CalculationRecord copyWith({
    String? id,
    double? roofAreaSqM,
    double? rainfallMm,
    double? runoffCoefficient,
    double? estimatedLiters,
    DateTime? createdAt,
    String? label,
  }) {
    return CalculationRecord(
      id: id ?? this.id,
      roofAreaSqM: roofAreaSqM ?? this.roofAreaSqM,
      rainfallMm: rainfallMm ?? this.rainfallMm,
      runoffCoefficient: runoffCoefficient ?? this.runoffCoefficient,
      estimatedLiters: estimatedLiters ?? this.estimatedLiters,
      createdAt: createdAt ?? this.createdAt,
      label: label ?? this.label,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'roofAreaSqM': roofAreaSqM,
      'rainfallMm': rainfallMm,
      'runoffCoefficient': runoffCoefficient,
      'estimatedLiters': estimatedLiters,
      'createdAt': createdAt.toIso8601String(),
      if (label != null) 'label': label,
    };
  }

  factory CalculationRecord.fromJson(Map<String, dynamic> json) {
    return CalculationRecord(
      id: json['id'] as String,
      roofAreaSqM: (json['roofAreaSqM'] as num).toDouble(),
      rainfallMm: (json['rainfallMm'] as num).toDouble(),
      runoffCoefficient: (json['runoffCoefficient'] as num).toDouble(),
      estimatedLiters: (json['estimatedLiters'] as num).toDouble(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      label: json['label'] as String?,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is CalculationRecord &&
            other.id == id &&
            other.roofAreaSqM == roofAreaSqM &&
            other.rainfallMm == rainfallMm &&
            other.runoffCoefficient == runoffCoefficient &&
            other.estimatedLiters == estimatedLiters &&
            other.createdAt == createdAt &&
            other.label == label;
  }

  @override
  int get hashCode => Object.hash(
        id,
        roofAreaSqM,
        rainfallMm,
        runoffCoefficient,
        estimatedLiters,
        createdAt,
        label,
      );
}
