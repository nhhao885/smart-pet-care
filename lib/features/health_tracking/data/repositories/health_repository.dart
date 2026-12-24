import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import '../../domain/entities/health_entities.dart';
import '../datasources/health_remote_datasource.dart';
import '../models/health_models.dart';

class HealthRepository {
  final HealthRemoteDataSource _ds;
  HealthRepository(this._ds);

  // ── Weight ────────────────────────────────────────────────────────────────
  Future<Either<Failure, List<WeightLogEntity>>> getWeightLogs(String petId) async {
    try { return Right(await _ds.getWeightLogs(petId)); }
    catch (e) { return Left(ServerFailure(e.toString())); }
  }

  Future<Either<Failure, WeightLogEntity>> addWeightLog(
      String petId, double weight, DateTime date, String? note) async {
    try { return Right(await _ds.addWeightLog(petId, weight, date, note)); }
    catch (e) { return Left(ServerFailure(e.toString())); }
  }

  Future<Either<Failure, void>> deleteWeightLog(String petId, String logId) async {
    try { await _ds.deleteWeightLog(petId, logId); return const Right(null); }
    catch (e) { return Left(ServerFailure(e.toString())); }
  }

  // ── Health Log ────────────────────────────────────────────────────────────
  Future<Either<Failure, List<HealthLogEntity>>> getHealthLogs(String petId) async {
    try { return Right(await _ds.getHealthLogs(petId)); }
    catch (e) { return Left(ServerFailure(e.toString())); }
  }

  Future<Either<Failure, HealthLogEntity>> addHealthLog(
      String petId, String status, String note, DateTime date) async {
    try { return Right(await _ds.addHealthLog(petId, status, note, date)); }
    catch (e) { return Left(ServerFailure(e.toString())); }
  }

  Future<Either<Failure, void>> deleteHealthLog(String petId, String logId) async {
    try { await _ds.deleteHealthLog(petId, logId); return const Right(null); }
    catch (e) { return Left(ServerFailure(e.toString())); }
  }

  // ── Medical ───────────────────────────────────────────────────────────────
  Future<Either<Failure, List<MedicalRecordEntity>>> getMedicalRecords(String petId) async {
    try { return Right(await _ds.getMedicalRecords(petId)); }
    catch (e) { return Left(ServerFailure(e.toString())); }
  }

  Future<Either<Failure, MedicalRecordEntity>> addMedicalRecord(MedicalRecordModel record) async {
    try { return Right(await _ds.addMedicalRecord(record)); }
    catch (e) { return Left(ServerFailure(e.toString())); }
  }

  Future<Either<Failure, void>> deleteMedicalRecord(String petId, String recordId) async {
    try { await _ds.deleteMedicalRecord(petId, recordId); return const Right(null); }
    catch (e) { return Left(ServerFailure(e.toString())); }
  }
}
