import 'package:equatable/equatable.dart';

class WeightEntryEntity extends Equatable {
  const WeightEntryEntity({
    required this.id,
    required this.date,
    required this.weightKg,
  });

  static DateTime _parseDate(Object? raw) {
    if (raw is String) {
      return DateTime.tryParse(raw) ?? DateTime.now();
    }
    if (raw is DateTime) return raw;
    if (raw != null) {
      try {
        final dynamic dt = (raw as dynamic).toDate();
        if (dt is DateTime) return dt;
      } catch (_) {}
    }
    return DateTime.now();
  }

  factory WeightEntryEntity.fromJson(Map<String, dynamic> json) {
    return WeightEntryEntity(
      id: json['id'] as String,
      date: _parseDate(json['date']),
      weightKg: (json['weightKg'] as num).toDouble(),
    );
  }

  final String id;
  final DateTime date;
  final double weightKg;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'weightKg': weightKg,
      };

  @override
  List<Object?> get props => [id, date, weightKg];
}
