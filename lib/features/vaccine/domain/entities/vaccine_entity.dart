/// Entity lịch tiêm vaccine
class VaccineEntity {
  final String vaccineId;
  final String petId;
  final String name;          // Tên vaccine
  final DateTime date;        // Ngày tiêm
  final DateTime? nextDate;   // Ngày tiêm tiếp theo
  final String? clinic;       // Phòng tiêm
  final String? note;
  final String status;        // 'Đã tiêm' | 'Sắp tiêm' | 'Quá hạn'

  const VaccineEntity({
    required this.vaccineId,
    required this.petId,
    required this.name,
    required this.date,
    this.nextDate,
    this.clinic,
    this.note,
    required this.status,
  });
}
