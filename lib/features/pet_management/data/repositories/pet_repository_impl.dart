import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import '../../domain/entities/pet_entity.dart';
import '../../domain/repositories/pet_repository.dart';
import '../datasources/pet_remote_datasource.dart';
import '../models/pet_model.dart';

class PetRepositoryImpl implements PetRepository {
  final PetRemoteDataSource remoteDataSource;

  PetRepositoryImpl(this.remoteDataSource);

  @override
  Future<Either<Failure, List<PetEntity>>> getPets() async {
    try {
      final pets = await remoteDataSource.getPets();
      return Right(pets);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PetEntity>> addPet(PetEntity pet) async {
    try {
      final petModel = PetModel.fromEntity(pet);
      final newPet = await remoteDataSource.addPet(petModel);
      return Right(newPet);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PetEntity>> updatePet(PetEntity pet) async {
    try {
      final petModel = PetModel.fromEntity(pet);
      final updatedPet = await remoteDataSource.updatePet(petModel);
      return Right(updatedPet);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deletePet(String petId) async {
    try {
      await remoteDataSource.deletePet(petId);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PetEntity?>> getPet(String petId) async {
    try {
      final pet = await remoteDataSource.getPet(petId);
      return Right(pet);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
