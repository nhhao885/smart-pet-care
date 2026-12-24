import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/health_entities.dart';
import '../../data/datasources/health_remote_datasource.dart';
import '../../data/repositories/health_repository.dart';
import '../../data/models/health_models.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../authentication/data/datasources/auth_remote_datasource.dart';
import '../../../../core/utils/mock_datasources.dart';
import '../../../pet_management/presentation/providers/pet_provider.dart';
import '../../../pet_management/data/models/pet_model.dart';

// ── Infrastructure ────────────────────────────────────────────────────────────

final healthDataSourceProvider = Provider<HealthRemoteDataSource>((ref) {
  if (AuthRemoteDataSourceImpl.mockUserUid != null) {
    return MockHealthRemoteDataSource();
  }
  return HealthRemoteDataSourceImpl(firestore: ref.watch(firestoreProvider));
});

final healthRepositoryProvider = Provider<HealthRepository>((ref) {
  return HealthRepository(ref.watch(healthDataSourceProvider));
});

// ── Weight Logs ───────────────────────────────────────────────────────────────

class WeightLogController extends AsyncNotifier<List<WeightLogEntity>> {
  final String arg;
  WeightLogController(this.arg);

  HealthRepository get _repo => ref.read(healthRepositoryProvider);

  @override
  Future<List<WeightLogEntity>> build() async {
    final result = await _repo.getWeightLogs(arg);
    return result.fold(
      (f) => throw Exception(f.message),
      (data) => data,
    );
  }

  Future<bool> add(double weight, DateTime date, String? note) async {
    final result = await _repo.addWeightLog(arg, weight, date, note);
    return result.fold(
      (f) { state = AsyncValue.error(f.message, StackTrace.current); return false; },
      (log) async {
        final list = <WeightLogEntity>[...(state.value ?? []), log];
        list.sort((a, b) => b.date.compareTo(a.date));
        state = AsyncValue.data(list);

        // Tự động cập nhật weight trong pet document tương ứng
        try {
          final petNotifier = ref.read(petControllerProvider.notifier);
          final pets = ref.read(petControllerProvider).value ?? [];
          final petIndex = pets.indexWhere((p) => p.petId == arg);
          if (petIndex != -1) {
            final pet = pets[petIndex];
            final updatedPet = PetModel(
              petId: pet.petId,
              ownerId: pet.ownerId,
              name: pet.name,
              species: pet.species,
              breed: pet.breed,
              gender: pet.gender,
              birthDate: pet.birthDate,
              weight: weight,
              color: pet.color,
              avatar: pet.avatar,
              createdAt: pet.createdAt,
              updatedAt: DateTime.now(),
            );
            await petNotifier.updatePet(updatedPet);
          }
        } catch (_) {}

        return true;
      },
    );
  }

  Future<bool> delete(String logId) async {
    final result = await _repo.deleteWeightLog(arg, logId);
    return result.fold(
      (f) => false,
      (_) {
        state = AsyncValue.data(
          (state.value ?? []).where((l) => l.logId != logId).toList(),
        );
        return true;
      },
    );
  }
}

final weightLogControllerProvider =
    AsyncNotifierProvider.family<WeightLogController, List<WeightLogEntity>, String>(
        WeightLogController.new);

// ── Health Logs ───────────────────────────────────────────────────────────────

class HealthLogController extends AsyncNotifier<List<HealthLogEntity>> {
  final String arg;
  HealthLogController(this.arg);

  HealthRepository get _repo => ref.read(healthRepositoryProvider);

  @override
  Future<List<HealthLogEntity>> build() async {
    final result = await _repo.getHealthLogs(arg);
    return result.fold(
      (f) => throw Exception(f.message),
      (data) => data,
    );
  }

  Future<bool> add(String status, String note, DateTime date) async {
    final result = await _repo.addHealthLog(arg, status, note, date);
    return result.fold(
      (f) => false,
      (log) {
        final list = <HealthLogEntity>[...(state.value ?? []), log];
        list.sort((a, b) => b.date.compareTo(a.date));
        state = AsyncValue.data(list);
        return true;
      },
    );
  }

  Future<bool> delete(String logId) async {
    final result = await _repo.deleteHealthLog(arg, logId);
    return result.fold(
      (f) => false,
      (_) {
        state = AsyncValue.data(
          (state.value ?? []).where((l) => l.logId != logId).toList(),
        );
        return true;
      },
    );
  }
}

final healthLogControllerProvider =
    AsyncNotifierProvider.family<HealthLogController, List<HealthLogEntity>, String>(
        HealthLogController.new);

// ── Medical Records ───────────────────────────────────────────────────────────

class MedicalRecordController extends AsyncNotifier<List<MedicalRecordEntity>> {
  final String arg;
  MedicalRecordController(this.arg);

  HealthRepository get _repo => ref.read(healthRepositoryProvider);

  @override
  Future<List<MedicalRecordEntity>> build() async {
    final result = await _repo.getMedicalRecords(arg);
    return result.fold(
      (f) => throw Exception(f.message),
      (data) => data,
    );
  }

  Future<bool> add(MedicalRecordModel record) async {
    final result = await _repo.addMedicalRecord(record);
    return result.fold(
      (f) => false,
      (rec) {
        final list = <MedicalRecordEntity>[...(state.value ?? []), rec];
        list.sort((a, b) => b.date.compareTo(a.date));
        state = AsyncValue.data(list);
        return true;
      },
    );
  }

  Future<bool> delete(String recordId) async {
    final result = await _repo.deleteMedicalRecord(arg, recordId);
    return result.fold(
      (f) => false,
      (_) {
        state = AsyncValue.data(
          (state.value ?? []).where((r) => r.recordId != recordId).toList(),
        );
        return true;
      },
    );
  }
}

final medicalRecordControllerProvider =
    AsyncNotifierProvider.family<MedicalRecordController, List<MedicalRecordEntity>, String>(
        MedicalRecordController.new);
