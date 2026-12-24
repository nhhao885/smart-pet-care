import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import '../entities/pet_entity.dart';

abstract class PetRepository {
  Future<Either<Failure, List<PetEntity>>> getPets();
  Future<Either<Failure, PetEntity>> addPet(PetEntity pet);
  Future<Either<Failure, PetEntity>> updatePet(PetEntity pet);
  Future<Either<Failure, void>> deletePet(String petId);
  Future<Either<Failure, PetEntity?>> getPet(String petId);
}
