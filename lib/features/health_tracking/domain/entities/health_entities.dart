/// Entity theo dõi cân nặng thú cưng
class WeightLogEntity {
  final String logId;
  final String petId;
  final double weight; // kg
  final DateTime date;
  final String? note;

  const WeightLogEntity({
    required this.logId,
    required this.petId,
    required this.weight,
    required this.date,
    this.note,
  });
}

/// Entity nhật ký sức khỏe tổng quát
class HealthLogEntity {
  final String logId;
  final String petId;
  final DateTime date;
  final String status; // 'Tốt' | 'Bình thường' | 'Kém'
  final String note;

  const HealthLogEntity({
    required this.logId,
    required this.petId,
    required this.date,
    required this.status,
    required this.note,
  });
}

/// Entity hồ sơ khám bệnh
class MedicalRecordEntity {
  final String recordId;
  final String petId;
  final DateTime date;
  final String diagnosis; // Chẩn đoán
  final String treatment; // Điều trị
  final String medicine;  // Thuốc
  final String? clinic;   // Phòng khám
  final String? vet;      // Bác sĩ

  const MedicalRecordEntity({
    required this.recordId,
    required this.petId,
    required this.date,
    required this.diagnosis,
    required this.treatment,
    required this.medicine,
    this.clinic,
    this.vet,
  });
}
