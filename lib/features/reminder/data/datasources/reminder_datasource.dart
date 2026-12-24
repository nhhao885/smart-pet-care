import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/reminder_model.dart';

const _uuid = Uuid();

abstract class ReminderDataSource {
  Future<List<ReminderModel>> getReminders(String petId);
  Future<ReminderModel> addReminder(ReminderModel r);
  Future<void> toggleDone(String reminderId, bool isDone);
  Future<void> deleteReminder(String reminderId);
}

class ReminderDataSourceImpl implements ReminderDataSource {
  final FirebaseFirestore firestore;
  ReminderDataSourceImpl({required this.firestore});

  @override
  Future<List<ReminderModel>> getReminders(String petId) async {
    final snap = await firestore
        .collection('reminders')
        .where('petId', isEqualTo: petId)
        .get()
        .timeout(const Duration(seconds: 10));

    final list = snap.docs.map((d) => ReminderModel.fromJson(d.data())).toList();
    list.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    return list;
  }

  @override
  Future<ReminderModel> addReminder(ReminderModel r) async {
    final id = _uuid.v4();
    final model = ReminderModel(
      reminderId: id, petId: r.petId, petName: r.petName, title: r.title,
      type: r.type, dateTime: r.dateTime, isRepeat: r.isRepeat,
      repeatUnit: r.repeatUnit, repeatValue: r.repeatValue, isDone: false, note: r.note,
    );

    await firestore.collection('reminders').doc(id).set(model.toJson());
    return model;
  }

  @override
  Future<void> toggleDone(String reminderId, bool isDone) async {
    await firestore.collection('reminders').doc(reminderId).update({'isDone': isDone});
  }

  @override
  Future<void> deleteReminder(String reminderId) async {
    await firestore.collection('reminders').doc(reminderId).delete();
  }
}
