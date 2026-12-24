/// Entity nhắc nhở
class ReminderEntity {
  final String reminderId;
  final String petId;
  final String petName;
  final String title;
  final String type;     // 'Thuốc' | 'Khám định kỳ' | 'Tắm' | 'Cắt móng' | 'Vaccine' | 'Khác'
  final DateTime dateTime;
  final bool isRepeat;
  final String? repeatUnit; // 'ngày' | 'tuần' | 'tháng'
  final int? repeatValue;
  final bool isDone;
  final String? note;

  const ReminderEntity({
    required this.reminderId,
    required this.petId,
    required this.petName,
    required this.title,
    required this.type,
    required this.dateTime,
    required this.isRepeat,
    this.repeatUnit,
    this.repeatValue,
    required this.isDone,
    this.note,
  });
}
