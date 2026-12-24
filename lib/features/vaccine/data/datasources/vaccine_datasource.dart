import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/vaccine_model.dart';

abstract class VaccineDataSource {
  Future<List<VaccineModel>> getVaccines(String petId);
  Future<VaccineModel> addVaccine(VaccineModel v);
  Future<void> deleteVaccine(String petId, String vaccineId);
}

class VaccineDataSourceImpl implements VaccineDataSource {
  final FirebaseFirestore firestore;
  VaccineDataSourceImpl({required this.firestore});

  @override
  Future<List<VaccineModel>> getVaccines(String petId) async {
    final snap = await firestore
        .collection('vaccines')
        .where('petId', isEqualTo: petId)
        .get()
        .timeout(const Duration(seconds: 10));

    final list = snap.docs.map((d) => VaccineModel.fromJson(d.data())).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  @override
  Future<VaccineModel> addVaccine(VaccineModel v) async {
    final id = const Uuid().v4();
    final model = VaccineModel(
      vaccineId: id, petId: v.petId, name: v.name, date: v.date,
      nextDate: v.nextDate, clinic: v.clinic, note: v.note,
      status: VaccineModel.calcStatus(v.nextDate),
    );

    await firestore.collection('vaccines').doc(id).set(model.toJson());
    return model;
  }

  @override
  Future<void> deleteVaccine(String petId, String vaccineId) async {
    await firestore.collection('vaccines').doc(vaccineId).delete();
  }
}
