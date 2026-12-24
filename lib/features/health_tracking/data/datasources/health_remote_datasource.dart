import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/health_models.dart';

const _uuid = Uuid();

abstract class HealthRemoteDataSource {
  // Weight logs
  Future<List<WeightLogModel>> getWeightLogs(String petId);
  Future<WeightLogModel> addWeightLog(String petId, double weight, DateTime date, String? note);
  Future<void> deleteWeightLog(String petId, String logId);

  // Health logs
  Future<List<HealthLogModel>> getHealthLogs(String petId);
  Future<HealthLogModel> addHealthLog(String petId, String status, String note, DateTime date);
  Future<void> deleteHealthLog(String petId, String logId);

  // Medical records
  Future<List<MedicalRecordModel>> getMedicalRecords(String petId);
  Future<MedicalRecordModel> addMedicalRecord(MedicalRecordModel record);
  Future<void> deleteMedicalRecord(String petId, String recordId);
}

class HealthRemoteDataSourceImpl implements HealthRemoteDataSource {
  final FirebaseFirestore firestore;
  HealthRemoteDataSourceImpl({required this.firestore});

  // ── Weight Logs ───────────────────────────────────────────────────────────
  @override
  Future<List<WeightLogModel>> getWeightLogs(String petId) async {
    final snap = await firestore
        .collection('weight_logs')
        .where('petId', isEqualTo: petId)
        .get()
        .timeout(const Duration(seconds: 10));

    final list = snap.docs.map((d) => WeightLogModel.fromJson(d.data())).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  @override
  Future<WeightLogModel> addWeightLog(String petId, double weight, DateTime date, String? note) async {
    final logId = _uuid.v4();
    final model = WeightLogModel(logId: logId, petId: petId, weight: weight, date: date, note: note);

    await firestore.collection('weight_logs').doc(logId).set(model.toJson());
    return model;
  }

  @override
  Future<void> deleteWeightLog(String petId, String logId) async {
    await firestore.collection('weight_logs').doc(logId).delete();
  }

  // ── Health Logs ───────────────────────────────────────────────────────────
  @override
  Future<List<HealthLogModel>> getHealthLogs(String petId) async {
    final snap = await firestore
        .collection('health_logs')
        .where('petId', isEqualTo: petId)
        .get()
        .timeout(const Duration(seconds: 10));

    final list = snap.docs.map((d) => HealthLogModel.fromJson(d.data())).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  @override
  Future<HealthLogModel> addHealthLog(String petId, String status, String note, DateTime date) async {
    final logId = _uuid.v4();
    final model = HealthLogModel(logId: logId, petId: petId, date: date, status: status, note: note);

    await firestore.collection('health_logs').doc(logId).set(model.toJson());
    return model;
  }

  @override
  Future<void> deleteHealthLog(String petId, String logId) async {
    await firestore.collection('health_logs').doc(logId).delete();
  }

  // ── Medical Records ───────────────────────────────────────────────────────────
  @override
  Future<List<MedicalRecordModel>> getMedicalRecords(String petId) async {
    final snap = await firestore
        .collection('medical_records')
        .where('petId', isEqualTo: petId)
        .get()
        .timeout(const Duration(seconds: 10));

    final list = snap.docs.map((d) => MedicalRecordModel.fromJson(d.data())).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  @override
  Future<MedicalRecordModel> addMedicalRecord(MedicalRecordModel record) async {
    final recordId = _uuid.v4();
    final model = MedicalRecordModel(
      recordId: recordId,
      petId: record.petId,
      date: record.date,
      diagnosis: record.diagnosis,
      treatment: record.treatment,
      medicine: record.medicine,
      clinic: record.clinic,
      vet: record.vet,
    );

    await firestore.collection('medical_records').doc(recordId).set(model.toJson());
    return model;
  }

  @override
  Future<void> deleteMedicalRecord(String petId, String recordId) async {
    await firestore.collection('medical_records').doc(recordId).delete();
  }
}
