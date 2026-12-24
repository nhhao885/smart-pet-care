import 'package:uuid/uuid.dart';
import '../../features/authentication/data/datasources/auth_remote_datasource.dart';
import '../../features/pet_management/data/datasources/pet_remote_datasource.dart';
import '../../features/pet_management/data/models/pet_model.dart';
import '../../features/health_tracking/data/datasources/health_remote_datasource.dart';
import '../../features/health_tracking/data/models/health_models.dart';
import '../../features/vaccine/data/datasources/vaccine_datasource.dart';
import '../../features/vaccine/data/models/vaccine_model.dart';
import '../../features/reminder/data/datasources/reminder_datasource.dart';
import '../../features/reminder/data/models/reminder_model.dart';
import 'mock_database.dart';

// ── Mock Pet Remote Data Source ──────────────────────────────────────────────

class MockPetRemoteDataSource implements PetRemoteDataSource {
  String get _currentUserId => AuthRemoteDataSourceImpl.mockUserUid ?? 'mock_user_123';

  @override
  Future<List<PetModel>> getPets() async {
    final list = MockDatabase.pets
        .where((p) => p.ownerId == _currentUserId)
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<PetModel> addPet(PetModel pet) async {
    final docId = const Uuid().v4();
    final now = DateTime.now();
    final newPet = PetModel(
      petId: docId,
      ownerId: _currentUserId,
      name: pet.name,
      species: pet.species,
      breed: pet.breed,
      gender: pet.gender,
      birthDate: pet.birthDate,
      weight: pet.weight,
      color: pet.color,
      avatar: pet.avatar,
      createdAt: now,
      updatedAt: now,
    );
    MockDatabase.pets.add(newPet);
    await MockDatabase.saveToPrefs();
    return newPet;
  }

  @override
  Future<PetModel> updatePet(PetModel pet) async {
    final updatedPet = PetModel(
      petId: pet.petId,
      ownerId: pet.ownerId,
      name: pet.name,
      species: pet.species,
      breed: pet.breed,
      gender: pet.gender,
      birthDate: pet.birthDate,
      weight: pet.weight,
      color: pet.color,
      avatar: pet.avatar,
      createdAt: pet.createdAt,
      updatedAt: DateTime.now(),
    );
    final index = MockDatabase.pets.indexWhere((p) => p.petId == pet.petId);
    if (index != -1) {
      MockDatabase.pets[index] = updatedPet;
    }
    await MockDatabase.saveToPrefs();
    return updatedPet;
  }

  @override
  Future<void> deletePet(String petId) async {
    MockDatabase.pets.removeWhere((p) => p.petId == petId);
    MockDatabase.weightLogs.removeWhere((l) => l.petId == petId);
    MockDatabase.healthLogs.removeWhere((l) => l.petId == petId);
    MockDatabase.medicalRecords.removeWhere((l) => l.petId == petId);
    MockDatabase.vaccines.removeWhere((v) => v.petId == petId);
    MockDatabase.reminders.removeWhere((r) => r.petId == petId);
    await MockDatabase.saveToPrefs();
  }

  @override
  Future<PetModel?> getPet(String petId) async {
    final list = MockDatabase.pets.where((p) => p.petId == petId).toList();
    return list.isNotEmpty ? list.first : null;
  }
}

// ── Mock Health Remote Data Source ───────────────────────────────────────────

class MockHealthRemoteDataSource implements HealthRemoteDataSource {
  @override
  Future<List<WeightLogModel>> getWeightLogs(String petId) async {
    final list = MockDatabase.weightLogs.where((l) => l.petId == petId).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  @override
  Future<WeightLogModel> addWeightLog(String petId, double weight, DateTime date, String? note) async {
    final logId = const Uuid().v4();
    final model = WeightLogModel(logId: logId, petId: petId, weight: weight, date: date, note: note);
    MockDatabase.weightLogs.add(model);
    await MockDatabase.saveToPrefs();
    return model;
  }

  @override
  Future<void> deleteWeightLog(String petId, String logId) async {
    MockDatabase.weightLogs.removeWhere((l) => l.logId == logId);
    await MockDatabase.saveToPrefs();
  }

  @override
  Future<List<HealthLogModel>> getHealthLogs(String petId) async {
    final list = MockDatabase.healthLogs.where((l) => l.petId == petId).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  @override
  Future<HealthLogModel> addHealthLog(String petId, String status, String note, DateTime date) async {
    final logId = const Uuid().v4();
    final model = HealthLogModel(logId: logId, petId: petId, date: date, status: status, note: note);
    MockDatabase.healthLogs.add(model);
    await MockDatabase.saveToPrefs();
    return model;
  }

  @override
  Future<void> deleteHealthLog(String petId, String logId) async {
    MockDatabase.healthLogs.removeWhere((l) => l.logId == logId);
    await MockDatabase.saveToPrefs();
  }

  @override
  Future<List<MedicalRecordModel>> getMedicalRecords(String petId) async {
    final list = MockDatabase.medicalRecords.where((l) => l.petId == petId).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  @override
  Future<MedicalRecordModel> addMedicalRecord(MedicalRecordModel record) async {
    final recordId = const Uuid().v4();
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
    MockDatabase.medicalRecords.add(model);
    await MockDatabase.saveToPrefs();
    return model;
  }

  @override
  Future<void> deleteMedicalRecord(String petId, String recordId) async {
    MockDatabase.medicalRecords.removeWhere((l) => l.recordId == recordId);
    await MockDatabase.saveToPrefs();
  }
}

// ── Mock Vaccine Data Source ──────────────────────────────────────────────────

class MockVaccineDataSource implements VaccineDataSource {
  @override
  Future<List<VaccineModel>> getVaccines(String petId) async {
    final list = MockDatabase.vaccines.where((v) => v.petId == petId).toList();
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
    MockDatabase.vaccines.add(model);
    await MockDatabase.saveToPrefs();
    return model;
  }

  @override
  Future<void> deleteVaccine(String petId, String vaccineId) async {
    MockDatabase.vaccines.removeWhere((v) => v.vaccineId == vaccineId);
    await MockDatabase.saveToPrefs();
  }
}

// ── Mock Reminder Data Source ────────────────────────────────────────────────

class MockReminderDataSource implements ReminderDataSource {
  @override
  Future<List<ReminderModel>> getReminders(String petId) async {
    final list = MockDatabase.reminders.where((r) => r.petId == petId).toList();
    list.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    return list;
  }

  @override
  Future<ReminderModel> addReminder(ReminderModel r) async {
    final id = const Uuid().v4();
    final model = ReminderModel(
      reminderId: id, petId: r.petId, petName: r.petName, title: r.title,
      type: r.type, dateTime: r.dateTime, isRepeat: r.isRepeat,
      repeatUnit: r.repeatUnit, repeatValue: r.repeatValue, isDone: false, note: r.note,
    );
    MockDatabase.reminders.add(model);
    await MockDatabase.saveToPrefs();
    return model;
  }

  @override
  Future<void> toggleDone(String reminderId, bool isDone) async {
    final index = MockDatabase.reminders.indexWhere((r) => r.reminderId == reminderId);
    if (index != -1) {
      final r = MockDatabase.reminders[index];
      MockDatabase.reminders[index] = ReminderModel(
        reminderId: r.reminderId, petId: r.petId, petName: r.petName,
        title: r.title, type: r.type, dateTime: r.dateTime,
        isRepeat: r.isRepeat, repeatUnit: r.repeatUnit, repeatValue: r.repeatValue,
        isDone: isDone, note: r.note,
      );
      await MockDatabase.saveToPrefs();
    }
  }

  @override
  Future<void> deleteReminder(String reminderId) async {
    MockDatabase.reminders.removeWhere((r) => r.reminderId == reminderId);
    await MockDatabase.saveToPrefs();
  }
}
