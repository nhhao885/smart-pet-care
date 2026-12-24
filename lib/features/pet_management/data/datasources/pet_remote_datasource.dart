import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/pet_model.dart';
import '../../../authentication/data/datasources/auth_remote_datasource.dart';

abstract class PetRemoteDataSource {
  Future<List<PetModel>> getPets();
  Future<PetModel> addPet(PetModel pet);
  Future<PetModel> updatePet(PetModel pet);
  Future<void> deletePet(String petId);
  Future<PetModel?> getPet(String petId);
}

class PetRemoteDataSourceImpl implements PetRemoteDataSource {
  final FirebaseFirestore firestore;
  final FirebaseAuth firebaseAuth;

  PetRemoteDataSourceImpl({
    required this.firestore,
    required this.firebaseAuth,
  });

  String get _currentUserId {
    if (AuthRemoteDataSourceImpl.mockUserUid != null) {
      return AuthRemoteDataSourceImpl.mockUserUid!;
    }
    final user = firebaseAuth.currentUser;
    if (user == null) throw Exception('Người dùng chưa đăng nhập');
    return user.uid;
  }

  @override
  Future<List<PetModel>> getPets() async {
    final user = firebaseAuth.currentUser;
    if (user == null) return [];

    final snapshot = await firestore
        .collection('pets')
        .where('ownerId', isEqualTo: user.uid)
        .get()
        .timeout(const Duration(seconds: 10));

    final resultPets = snapshot.docs
        .map((doc) => PetModel.fromJson(doc.data()))
        .toList();

    // Sắp xếp theo ngày tạo mới nhất
    resultPets.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return resultPets;
  }

  @override
  Future<PetModel> addPet(PetModel pet) async {
    final docId = firestore.collection('pets').doc().id;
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

    await firestore.collection('pets').doc(docId).set(newPet.toJson());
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
    await firestore.collection('pets').doc(pet.petId).update(updatedPet.toJson());
    return updatedPet;
  }

  @override
  Future<void> deletePet(String petId) async {
    final batch = firestore.batch();
    
    // Xóa pet document
    batch.delete(firestore.collection('pets').doc(petId));

    // Xóa các dữ liệu liên quan
    final collections = ['weight_logs', 'health_logs', 'medical_records', 'vaccines', 'reminders'];
    for (final col in collections) {
      final snap = await firestore.collection(col).where('petId', isEqualTo: petId).get();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
    }

    await batch.commit();
  }

  @override
  Future<PetModel?> getPet(String petId) async {
    final doc = await firestore.collection('pets').doc(petId).get();
    if (!doc.exists || doc.data() == null) return null;
    return PetModel.fromJson(doc.data()!);
  }
}
