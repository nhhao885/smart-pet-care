import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/reminder_entity.dart';

class ReminderModel extends ReminderEntity {
  const ReminderModel({
    required super.reminderId,
    required super.petId,
    required super.petName,
    required super.title,
    required super.type,
    required super.dateTime,
    required super.isRepeat,
    super.repeatUnit,
    super.repeatValue,
    required super.isDone,
    super.note,
  });

  static DateTime _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return DateTime.now();
  }

  factory ReminderModel.fromJson(Map<String, dynamic> j) {
    return ReminderModel(
      reminderId: j['reminderId'] as String,
      petId: j['petId'] as String,
      petName: j['petName'] as String? ?? '',
      title: j['title'] as String,
      type: j['type'] as String,
      dateTime: _parseDateTime(j['dateTime']),
      isRepeat: j['isRepeat'] as bool? ?? false,
      repeatUnit: j['repeatUnit'] as String?,
      repeatValue: j['repeatValue'] as int?,
      isDone: j['isDone'] as bool? ?? false,
      note: j['note'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'reminderId': reminderId,
    'petId': petId,
    'petName': petName,
    'title': title,
    'type': type,
    'dateTime': Timestamp.fromDate(dateTime),
    'isRepeat': isRepeat,
    'repeatUnit': repeatUnit,
    'repeatValue': repeatValue,
    'isDone': isDone,
    'note': note,
  };
}
