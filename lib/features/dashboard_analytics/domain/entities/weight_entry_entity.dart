import 'package:equatable/equatable.dart';

class WeightEntryEntity extends Equatable {
  const WeightEntryEntity({
    required this.id,
    required this.date,
    required this.weightKg,
  });

  factory WeightEntryEntity.fromJson(Map<String, dynamic> json) {
    return WeightEntryEntity(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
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
