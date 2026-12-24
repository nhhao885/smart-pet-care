import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/pet_entity.dart';
import '../../data/datasources/pet_remote_datasource.dart';
import '../../data/repositories/pet_repository_impl.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../authentication/data/datasources/auth_remote_datasource.dart';
import '../../../../core/utils/mock_datasources.dart';

// ─── Data / Repository providers ─────────────────────────────────────────────

final petRemoteDataSourceProvider = Provider<PetRemoteDataSource>((ref) {
  if (AuthRemoteDataSourceImpl.mockUserUid != null) {
    return MockPetRemoteDataSource();
  }
  return PetRemoteDataSourceImpl(
    firestore: ref.watch(firestoreProvider),
    firebaseAuth: ref.watch(firebaseAuthProvider),
  );
});

final petRepositoryProvider = Provider<PetRepositoryImpl>((ref) {
  return PetRepositoryImpl(ref.watch(petRemoteDataSourceProvider));
});

// ─── PetController ────────────────────────────────────────────────────────────

class PetController extends AsyncNotifier<List<PetEntity>> {
  PetRepositoryImpl get _repository => ref.read(petRepositoryProvider);

  @override
  Future<List<PetEntity>> build() async {
    ref.watch(authStateProvider);
    return _fetchPets();
  }

  Future<List<PetEntity>> _fetchPets() async {
    final result = await _repository.getPets();
    return result.fold(
      (failure) => throw Exception(failure.message),
      (pets) => pets,
    );
  }

  Future<void> refreshPets() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetchPets());
  }

  Future<bool> addPet(PetEntity pet) async {
    final result = await _repository.addPet(pet);
    return result.fold(
      (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
      (newPet) {
        // Thêm pet mới vào đầu danh sách
        final currentPets = state.value ?? [];
        state = AsyncValue.data([newPet, ...currentPets]);
        return true;
      },
    );
  }

  Future<bool> updatePet(PetEntity pet) async {
    final result = await _repository.updatePet(pet);
    return result.fold(
      (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
      (updatedPet) {
        final currentPets = state.value ?? [];
        state = AsyncValue.data(
          currentPets
              .map((p) => p.petId == updatedPet.petId ? updatedPet : p)
              .toList(),
        );
        return true;
      },
    );
  }

  Future<bool> deletePet(String petId) async {
    final result = await _repository.deletePet(petId);
    return result.fold(
      (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
      (_) {
        final currentPets = state.value ?? [];
        state = AsyncValue.data(
          currentPets.where((p) => p.petId != petId).toList(),
        );
        return true;
      },
    );
  }
}

final petControllerProvider =
    AsyncNotifierProvider<PetController, List<PetEntity>>(() {
      return PetController();
    });
