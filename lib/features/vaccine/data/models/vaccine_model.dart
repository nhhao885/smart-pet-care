import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/vaccine_entity.dart';

class VaccineModel extends VaccineEntity {
  const VaccineModel({
    required super.vaccineId,
    required super.petId,
    required super.name,
    required super.date,
    super.nextDate,
    super.clinic,
    super.note,
    required super.status,
  });

  static DateTime _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return DateTime.now();
  }

  factory VaccineModel.fromJson(Map<String, dynamic> j) {
    final nextTs = j['nextDate'];
    return VaccineModel(
      vaccineId: j['vaccineId'] as String,
      petId: j['petId'] as String,
      name: j['name'] as String,
      date: _parseDateTime(j['date']),
      nextDate: nextTs != null ? _parseDateTime(nextTs) : null,
      clinic: j['clinic'] as String?,
      note: j['note'] as String?,
      status: j['status'] as String? ?? 'Đã tiêm',
    );
  }

  Map<String, dynamic> toJson() => {
    'vaccineId': vaccineId,
    'petId': petId,
    'name': name,
    'date': Timestamp.fromDate(date),
    'nextDate': nextDate != null ? Timestamp.fromDate(nextDate!) : null,
    'clinic': clinic,
    'note': note,
    'status': status,
  };

  static String calcStatus(DateTime? nextDate) {
    if (nextDate == null) return 'Đã tiêm';
    final now = DateTime.now();
    if (nextDate.isBefore(now)) return 'Quá hạn';
    if (nextDate.difference(now).inDays <= 30) return 'Sắp tiêm';
    return 'Đã tiêm';
  }
}
