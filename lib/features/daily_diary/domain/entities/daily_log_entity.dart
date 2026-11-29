import 'package:equatable/equatable.dart';

enum MealSlot {
  breakfast('الإفطار'),
  lunch('الغداء'),
  dinner('العشاء'),
  snacks('سناكس');

  const MealSlot(this.labelAr);
  final String labelAr;
}

class LoggedMealItemEntity extends Equatable {
  const LoggedMealItemEntity({
    required this.id,
    required this.nameAr,
    required this.slot,
    required this.weightGrams,
    required this.caloriesPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatsPer100g,
    required this.loggedAt,
  });

  static DateTime _parseDateTime(Object? raw) {
    if (raw is String) {
      return DateTime.tryParse(raw) ?? DateTime.now();
    }
    if (raw is DateTime) return raw;
    if (raw != null) {
      try {
        // Support Firestore Timestamp without importing cloud_firestore here.
        final dynamic dt = (raw as dynamic).toDate();
        if (dt is DateTime) return dt;
      } catch (_) {}
    }
    return DateTime.now();
  }

  factory LoggedMealItemEntity.fromJson(Map<String, dynamic> json) {
    return LoggedMealItemEntity(
      id: json['id'] as String,
      nameAr: json['nameAr'] as String,
      slot: MealSlot.values.byName(json['slot'] as String? ?? 'lunch'),
      weightGrams: (json['weightGrams'] as num).toDouble(),
      caloriesPer100g: (json['caloriesPer100g'] as num).toDouble(),
      proteinPer100g: (json['proteinPer100g'] as num).toDouble(),
      carbsPer100g: (json['carbsPer100g'] as num).toDouble(),
      fatsPer100g: (json['fatsPer100g'] as num).toDouble(),
      loggedAt: _parseDateTime(json['loggedAt']),
    );
  }

  final String id;
  final String nameAr;
  final MealSlot slot;
  final double weightGrams;
  final double caloriesPer100g;
  final double proteinPer100g;
  final double carbsPer100g;
  final double fatsPer100g;
  final DateTime loggedAt;

  double get calories => (caloriesPer100g * weightGrams) / 100.0;
  double get proteinGrams => (proteinPer100g * weightGrams) / 100.0;
  double get carbsGrams => (carbsPer100g * weightGrams) / 100.0;
  double get fatsGrams => (fatsPer100g * weightGrams) / 100.0;

  LoggedMealItemEntity copyWithWeight(double newGrams) {
    return LoggedMealItemEntity(
      id: id,
      nameAr: nameAr,
      slot: slot,
      weightGrams: newGrams.clamp(1.0, 5000.0),
      caloriesPer100g: caloriesPer100g,
      proteinPer100g: proteinPer100g,
      carbsPer100g: carbsPer100g,
      fatsPer100g: fatsPer100g,
      loggedAt: loggedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nameAr': nameAr,
        'slot': slot.name,
        'weightGrams': weightGrams,
        'caloriesPer100g': caloriesPer100g,
        'proteinPer100g': proteinPer100g,
        'carbsPer100g': carbsPer100g,
        'fatsPer100g': fatsPer100g,
        'loggedAt': loggedAt.toIso8601String(),
      };

  @override
  List<Object?> get props => [
        id,
        nameAr,
        slot,
        weightGrams,
        caloriesPer100g,
        proteinPer100g,
        carbsPer100g,
        fatsPer100g,
        loggedAt,
      ];
}

class DailyLogEntity extends Equatable {
  const DailyLogEntity({
    required this.dateKey,
    required this.items,
    required this.waterMl,
    this.isPendingSync = false,
  });

  factory DailyLogEntity.empty(String dateKey) {
    return DailyLogEntity(
      dateKey: dateKey,
      items: const [],
      waterMl: 0,
      isPendingSync: false,
    );
  }

  factory DailyLogEntity.fromJson(Map<String, dynamic> json) {
    final itemsRaw = json['items'] as List<dynamic>? ?? const [];
    return DailyLogEntity(
      dateKey: json['dateKey'] as String,
      items: itemsRaw
          .map(
            (e) => LoggedMealItemEntity.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(growable: false),
      waterMl: (json['waterMl'] as num?)?.toInt() ?? 0,
      isPendingSync: json['isPendingSync'] as bool? ?? false,
    );
  }

  final String dateKey;
  final List<LoggedMealItemEntity> items;
  final int waterMl;
  final bool isPendingSync;

  double get totalCalories =>
      items.fold(0.0, (sum, item) => sum + item.calories);

  double get totalProteinGrams =>
      items.fold(0.0, (sum, item) => sum + item.proteinGrams);

  double get totalCarbsGrams =>
      items.fold(0.0, (sum, item) => sum + item.carbsGrams);

  double get totalFatsGrams =>
      items.fold(0.0, (sum, item) => sum + item.fatsGrams);

  List<LoggedMealItemEntity> itemsForSlot(MealSlot slot) =>
      items.where((e) => e.slot == slot).toList(growable: false);

  double caloriesForSlot(MealSlot slot) =>
      itemsForSlot(slot).fold(0.0, (sum, item) => sum + item.calories);

  DailyLogEntity copyWith({
    List<LoggedMealItemEntity>? items,
    int? waterMl,
    bool? isPendingSync,
  }) {
    return DailyLogEntity(
      dateKey: dateKey,
      items: items ?? this.items,
      waterMl: waterMl ?? this.waterMl,
      isPendingSync: isPendingSync ?? this.isPendingSync,
    );
  }

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'items': items.map((e) => e.toJson()).toList(),
        'waterMl': waterMl,
        'isPendingSync': isPendingSync,
      };

  @override
  List<Object?> get props => [dateKey, items, waterMl, isPendingSync];
}
