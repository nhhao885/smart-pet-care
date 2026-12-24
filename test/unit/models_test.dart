// TC-MODEL-001 → TC-MODEL-030
// Kiểm thử khởi tạo models, toJson() và fromJson() round-trip.
// Sử dụng Timestamp thuần — không cần Firebase.initializeApp().
import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smartpetcare/features/authentication/data/models/user_model.dart';
import 'package:smartpetcare/features/pet_management/data/models/pet_model.dart';
import 'package:smartpetcare/features/health_tracking/data/models/health_models.dart';
import 'package:smartpetcare/features/vaccine/data/models/vaccine_model.dart';
import 'package:smartpetcare/features/reminder/data/models/reminder_model.dart';
import 'package:smartpetcare/features/authentication/domain/entities/user_entity.dart';
import 'package:smartpetcare/features/pet_management/domain/entities/pet_entity.dart';

void main() {
  final fixedDate = DateTime(2025, 6, 15, 10, 30);
  final futureDate = DateTime(2026, 1, 1);

  // ─── 1. UserModel ───────────────────────────────────────────────────────────
  group('UserModel', () {
    test('TC-MODEL-001: Khởi tạo với thông tin đầy đủ', () {
      final user = UserModel(
        id: 'uid_test_001',
        name: 'Nguyễn Thị Lan',
        email: 'lan.demo@smartpetcare.vn',
        avatar: null,
        createdAt: fixedDate,
      );
      expect(user.id, 'uid_test_001');
      expect(user.name, 'Nguyễn Thị Lan');
      expect(user.email, 'lan.demo@smartpetcare.vn');
      expect(user.avatar, isNull);
      expect(user.createdAt, fixedDate);
    });

    test('TC-MODEL-002: Khởi tạo với avatar URL', () {
      final user = UserModel(
        id: 'uid_002',
        name: 'Trần Văn Minh',
        email: 'minh@test.com',
        avatar: 'https://storage.firebase.com/avatar.jpg',
        createdAt: fixedDate,
      );
      expect(user.avatar, 'https://storage.firebase.com/avatar.jpg');
    });

    test('TC-MODEL-003: Là subclass của UserEntity', () {
      final user = UserModel(
        id: 'uid_003',
        name: 'Test',
        email: 'test@test.com',
        createdAt: fixedDate,
      );
      expect(user, isA<UserEntity>());
    });

    test('TC-MODEL-004: fromJson với createdAt là String ISO', () {
      final json = {
        'id': 'uid_004',
        'name': 'Demo User',
        'email': 'demo@smartpetcare.vn',
        'avatar': null,
        'createdAt': '2025-06-15T10:30:00.000',
      };
      final user = UserModel.fromJson(json);
      expect(user.id, 'uid_004');
      expect(user.name, 'Demo User');
    });

    test('TC-MODEL-005: fromJson với createdAt là Timestamp', () {
      final json = {
        'id': 'uid_005',
        'name': 'Test User',
        'email': 'test@test.com',
        'avatar': null,
        'createdAt': Timestamp.fromDate(fixedDate),
      };
      final user = UserModel.fromJson(json);
      expect(user.id, 'uid_005');
    });

    test('TC-MODEL-006: fromJson với docId fallback khi id null', () {
      final json = {
        'name': 'Test User',
        'email': 'test@test.com',
        'createdAt': '2025-01-01T00:00:00.000',
      };
      final user = UserModel.fromJson(json, 'fallback_id');
      expect(user.id, 'fallback_id');
    });
  });

  // ─── 2. PetModel ────────────────────────────────────────────────────────────
  group('PetModel', () {
    test('TC-MODEL-007: Khởi tạo pet Chó (Bông)', () {
      final pet = PetModel(
        petId: 'pet_001',
        ownerId: 'user_demo_001',
        name: 'Bông',
        species: 'dog',
        breed: 'Poodle',
        gender: 'female',
        birthDate: DateTime(2022, 3, 15),
        weight: 4.2,
        color: 'Trắng',
        avatar: null,
        createdAt: fixedDate,
        updatedAt: fixedDate,
      );
      expect(pet.petId, 'pet_001');
      expect(pet.name, 'Bông');
      expect(pet.species, 'dog');
      expect(pet.weight, 4.2);
    });

    test('TC-MODEL-008: Khởi tạo pet Mèo (Mochi)', () {
      final pet = PetModel(
        petId: 'pet_002',
        ownerId: 'user_demo_001',
        name: 'Mochi',
        species: 'cat',
        breed: 'Mèo Anh lông ngắn',
        gender: 'male',
        birthDate: DateTime(2021, 7, 20),
        weight: 5.1,
        color: 'Xám xanh',
        avatar: null,
        createdAt: fixedDate,
        updatedAt: fixedDate,
      );
      expect(pet.species, 'cat');
      expect(pet.weight, 5.1);
    });

    test('TC-MODEL-009: Là subclass của PetEntity', () {
      final pet = PetModel(
        petId: 'p1',
        ownerId: 'u1',
        name: 'Test',
        species: 'Chó',
        breed: 'Mixed',
        gender: 'Đực',
        birthDate: fixedDate,
        weight: 10.0,
        color: 'Vàng',
        createdAt: fixedDate,
        updatedAt: fixedDate,
      );
      expect(pet, isA<PetEntity>());
    });

    test('TC-MODEL-010: fromEntity round-trip giữ đủ thông tin', () {
      final original = PetModel(
        petId: 'pet_test',
        ownerId: 'user_test',
        name: 'Lucky',
        species: 'Chó',
        breed: 'Golden Retriever',
        gender: 'Đực',
        birthDate: DateTime(2024, 1, 1),
        weight: 14.2,
        color: 'Vàng kim',
        avatar: null,
        createdAt: fixedDate,
        updatedAt: fixedDate,
      );
      final copy = PetModel.fromEntity(original);
      expect(copy.petId, original.petId);
      expect(copy.name, original.name);
      expect(copy.weight, original.weight);
    });
  });

  // ─── 3. WeightLogModel ──────────────────────────────────────────────────────
  group('WeightLogModel', () {
    test('TC-MODEL-011: Khởi tạo đầy đủ', () {
      final log = WeightLogModel(
        logId: 'wlog_001',
        petId: 'pet_001',
        weight: 4.2,
        date: fixedDate,
        note: 'Cân nặng tháng 6',
      );
      expect(log.weight, 4.2);
      expect(log.note, 'Cân nặng tháng 6');
    });

    test('TC-MODEL-012: Khởi tạo không có note (optional)', () {
      final log = WeightLogModel(
        logId: 'wlog_002',
        petId: 'pet_001',
        weight: 8.5,
        date: fixedDate,
      );
      expect(log.note, isNull);
      expect(log.weight, 8.5);
    });

    test('TC-MODEL-013: Weight là double chính xác', () {
      final log = WeightLogModel(
        logId: 'w', petId: 'p', weight: 14.2, date: fixedDate,
      );
      expect(log.weight, isA<double>());
      expect(log.weight, 14.2);
    });
  });

  // ─── 4. HealthLogModel ──────────────────────────────────────────────────────
  group('HealthLogModel', () {
    test('TC-MODEL-014: Status "Tốt" (normal)', () {
      final log = HealthLogModel(
        logId: 'hlog_001', petId: 'pet_001',
        date: fixedDate, status: 'Tốt', note: 'Ăn uống bình thường',
      );
      expect(log.status, 'Tốt');
    });

    test('TC-MODEL-015: Status "kém" (trigger AI-R08)', () {
      final log = HealthLogModel(
        logId: 'hlog_002', petId: 'pet_002',
        date: fixedDate, status: 'kém', note: 'Bỏ ăn',
      );
      expect(log.status, 'kém');
    });

    test('TC-MODEL-016: Status "poor" (không trigger AI-R08)', () {
      // Status 'poor' != 'kém'/'sick'/'ốm' — AI engine sẽ không trigger R08
      final log = HealthLogModel(
        logId: 'hlog_003', petId: 'pet_002',
        date: fixedDate, status: 'poor', note: 'Mệt mỏi',
      );
      expect(log.status, 'poor');
    });
  });

  // ─── 5. MedicalRecordModel ──────────────────────────────────────────────────
  group('MedicalRecordModel', () {
    test('TC-MODEL-017: Khởi tạo với thông tin bắt buộc', () {
      final record = MedicalRecordModel(
        recordId: 'med_001',
        petId: 'pet_001',
        date: fixedDate,
        diagnosis: 'Khám định kỳ',
        treatment: 'Kiểm tra tổng quát',
        medicine: 'Vitamin tổng hợp',
      );
      expect(record.diagnosis, 'Khám định kỳ');
      expect(record.clinic, isNull);
      expect(record.vet, isNull);
    });

    test('TC-MODEL-018: Khởi tạo đầy đủ với clinic và bác sĩ', () {
      final record = MedicalRecordModel(
        recordId: 'med_002',
        petId: 'pet_lucky',
        date: fixedDate,
        diagnosis: 'Viêm tai ngoài nhẹ',
        treatment: 'Nhỏ thuốc tai',
        medicine: 'Otibiovin 10ml',
        clinic: 'Bệnh viện Thú y Saigon Pet',
        vet: 'BS. Nguyễn Hoàng Nam',
      );
      expect(record.clinic, 'Bệnh viện Thú y Saigon Pet');
      expect(record.vet, 'BS. Nguyễn Hoàng Nam');
    });
  });

  // ─── 6. VaccineModel ────────────────────────────────────────────────────────
  group('VaccineModel', () {
    test('TC-MODEL-019: Vaccine sắp hết hạn (nextDate < 30 ngày)', () {
      final vac = VaccineModel(
        vaccineId: 'vac_001',
        petId: 'pet_001',
        name: 'Vaccine 5 bệnh',
        date: DateTime.now().subtract(const Duration(days: 365)),
        nextDate: DateTime.now().add(const Duration(days: 5)),
        status: 'Sắp tiêm',
      );
      expect(vac.status, 'Sắp tiêm');
      expect(vac.nextDate, isNotNull);
    });

    test('TC-MODEL-020: Vaccine quá hạn', () {
      final vac = VaccineModel(
        vaccineId: 'vac_002',
        petId: 'pet_002',
        name: 'Vaccine 3 bệnh mèo',
        date: DateTime.now().subtract(const Duration(days: 400)),
        nextDate: DateTime.now().subtract(const Duration(days: 35)),
        status: 'Quá hạn',
        clinic: 'PetCare',
        note: 'Cần tiêm ngay',
      );
      expect(vac.status, 'Quá hạn');
      expect(vac.clinic, 'PetCare');
      expect(vac.note, 'Cần tiêm ngay');
    });

    test('TC-MODEL-021: Vaccine không có nextDate', () {
      final vac = VaccineModel(
        vaccineId: 'vac_003',
        petId: 'pet_003',
        name: 'Vaccine 7 bệnh (Mũi 1)',
        date: DateTime.now().subtract(const Duration(days: 350)),
        status: 'Đã tiêm',
      );
      expect(vac.nextDate, isNull);
      expect(vac.status, 'Đã tiêm');
    });
  });

  // ─── 7. ReminderModel ───────────────────────────────────────────────────────
  group('ReminderModel', () {
    test('TC-MODEL-022: Nhắc nhở tắm chưa hoàn thành', () {
      final reminder = ReminderModel(
        reminderId: 'rem_001',
        petId: 'pet_001',
        petName: 'Bông',
        title: 'Tắm Bông',
        type: 'bath',
        dateTime: DateTime.now().add(const Duration(days: 2)),
        isRepeat: false,
        isDone: false,
      );
      expect(reminder.title, 'Tắm Bông');
      expect(reminder.isDone, false);
      expect(reminder.type, 'bath');
    });

    test('TC-MODEL-023: Nhắc nhở đã hoàn thành', () {
      final reminder = ReminderModel(
        reminderId: 'rem_002',
        petId: 'pet_002',
        petName: 'Mochi',
        title: 'Tắm Mochi',
        type: 'bath',
        dateTime: DateTime.now().subtract(const Duration(days: 5)),
        isRepeat: false,
        isDone: true,
        note: 'Đã tắm xong',
      );
      expect(reminder.isDone, true);
      expect(reminder.note, 'Đã tắm xong');
    });

    test('TC-MODEL-024: Nhắc nhở lặp lại với repeatUnit và repeatValue', () {
      final reminder = ReminderModel(
        reminderId: 'rem_003',
        petId: 'pet_003',
        petName: 'Gấu',
        title: 'Chạy bộ buổi sáng',
        type: 'medicine',
        dateTime: futureDate,
        isRepeat: true,
        repeatUnit: 'ngày',
        repeatValue: 1,
        isDone: false,
      );
      expect(reminder.isRepeat, true);
      expect(reminder.repeatUnit, 'ngày');
      expect(reminder.repeatValue, 1);
    });

    test('TC-MODEL-025: Nhắc nhở quá hạn (trễ hạn)', () {
      final overdue = ReminderModel(
        reminderId: 'rem_004',
        petId: 'pet_001',
        petName: 'Bông',
        title: 'Uống thuốc tim mạch',
        type: 'medicine',
        dateTime: DateTime.now().subtract(const Duration(days: 3)),
        isRepeat: false,
        isDone: false,
      );
      // Xác nhận nhắc nhở đã trễ
      expect(overdue.dateTime.isBefore(DateTime.now()), isTrue);
      expect(overdue.isDone, false);
    });
  });

  // ─── 8. ISO-8601 String Deserialization (Local Persistence Round-Trip) ──────
  group('Model JSON ISO-8601 Round-Trip', () {
    test('TC-MODEL-026: PetModel.fromJson hỗ trợ ISO-8601 String dates', () {
      final pet = PetModel.fromJson({
        'petId': 'pet_iso',
        'ownerId': 'user_iso',
        'name': 'Lucky',
        'species': 'Chó',
        'breed': 'Golden Retriever',
        'gender': 'Đực',
        'birthDate': '2024-01-15T00:00:00.000',
        'weight': 25.0,
        'color': 'Vàng',
        'avatar': null,
        'createdAt': '2025-01-01T08:00:00.000',
        'updatedAt': '2025-06-01T08:00:00.000',
      });
      expect(pet.petId, 'pet_iso');
      expect(pet.birthDate, DateTime(2024, 1, 15));
      expect(pet.updatedAt, DateTime(2025, 6, 1, 8, 0));
    });

    test('TC-MODEL-027: WeightLogModel, HealthLogModel, MedicalRecordModel hỗ trợ ISO-8601', () {
      final w = WeightLogModel.fromJson({
        'logId': 'w1',
        'petId': 'p1',
        'weight': 12.5,
        'date': '2025-06-15T10:30:00.000',
        'note': 'OK',
      });
      final h = HealthLogModel.fromJson({
        'logId': 'h1',
        'petId': 'p1',
        'date': '2025-06-15T10:30:00.000',
        'status': 'Tốt',
        'note': 'Khỏe mạnh',
      });
      final m = MedicalRecordModel.fromJson({
        'recordId': 'm1',
        'petId': 'p1',
        'date': '2025-06-15T10:30:00.000',
        'diagnosis': 'Khám định kỳ',
        'treatment': 'Tư vấn dinh dưỡng',
        'medicine': 'Vitamin',
      });
      expect(w.date, fixedDate);
      expect(h.date, fixedDate);
      expect(m.date, fixedDate);
    });

    test('TC-MODEL-028: VaccineModel & ReminderModel hỗ trợ ISO-8601', () {
      final v = VaccineModel.fromJson({
        'vaccineId': 'v1',
        'petId': 'p1',
        'name': 'Dại',
        'date': '2025-06-15T10:30:00.000',
        'nextDate': '2026-01-01T00:00:00.000',
        'status': 'Đã tiêm',
      });
      final r = ReminderModel.fromJson({
        'reminderId': 'r1',
        'petId': 'p1',
        'petName': 'Lucky',
        'title': 'Tắm',
        'type': 'Tắm',
        'dateTime': '2026-01-01T00:00:00.000',
        'isRepeat': false,
        'isDone': false,
      });
      expect(v.date, fixedDate);
      expect(v.nextDate, futureDate);
      expect(r.dateTime, futureDate);
    });
  });
}
