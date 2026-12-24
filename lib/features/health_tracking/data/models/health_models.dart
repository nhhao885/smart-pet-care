import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/health_entities.dart';

DateTime _parseDateTime(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  return DateTime.now();
}

// ── Weight Log Model ─────────────────────────────────────────────────────────

class WeightLogModel extends WeightLogEntity {
  const WeightLogModel({
    required super.logId,
    required super.petId,
    required super.weight,
    required super.date,
    super.note,
  });

  factory WeightLogModel.fromJson(Map<String, dynamic> json) {
    return WeightLogModel(
      logId: json['logId'] as String,
      petId: json['petId'] as String,
      weight: (json['weight'] as num).toDouble(),
      date: _parseDateTime(json['date']),
      note: json['note'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'logId': logId,
    'petId': petId,
    'weight': weight,
    'date': Timestamp.fromDate(date),
    'note': note,
  };
}

// ── Health Log Model ─────────────────────────────────────────────────────────

class HealthLogModel extends HealthLogEntity {
  const HealthLogModel({
    required super.logId,
    required super.petId,
    required super.date,
    required super.status,
    required super.note,
  });

  factory HealthLogModel.fromJson(Map<String, dynamic> json) {
    return HealthLogModel(
      logId: json['logId'] as String,
      petId: json['petId'] as String,
      date: _parseDateTime(json['date']),
      status: json['status'] as String,
      note: json['note'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'logId': logId,
    'petId': petId,
    'date': Timestamp.fromDate(date),
    'status': status,
    'note': note,
  };
}

// ── Medical Record Model ─────────────────────────────────────────────────────

class MedicalRecordModel extends MedicalRecordEntity {
  const MedicalRecordModel({
    required super.recordId,
    required super.petId,
    required super.date,
    required super.diagnosis,
    required super.treatment,
    required super.medicine,
    super.clinic,
    super.vet,
  });

  factory MedicalRecordModel.fromJson(Map<String, dynamic> json) {
    return MedicalRecordModel(
      recordId: json['recordId'] as String,
      petId: json['petId'] as String,
      date: _parseDateTime(json['date']),
      diagnosis: json['diagnosis'] as String,
      treatment: json['treatment'] as String,
      medicine: json['medicine'] as String? ?? '',
      clinic: json['clinic'] as String?,
      vet: json['vet'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'recordId': recordId,
    'petId': petId,
    'date': Timestamp.fromDate(date),
    'diagnosis': diagnosis,
    'treatment': treatment,
    'medicine': medicine,
    'clinic': clinic,
    'vet': vet,
  };
}
