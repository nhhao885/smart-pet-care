import 'package:flutter_test/flutter_test.dart';
import 'package:smartpetcare/core/errors/failure.dart';
import 'package:smartpetcare/core/utils/firebase_error_helper.dart';
import 'package:smartpetcare/core/utils/validators.dart';
import 'package:smartpetcare/features/authentication/domain/entities/user_entity.dart';
import 'package:smartpetcare/features/pet_management/domain/entities/pet_entity.dart';
import 'package:smartpetcare/features/health_tracking/data/models/health_models.dart';
import 'package:smartpetcare/features/vaccine/data/models/vaccine_model.dart';
import 'package:smartpetcare/features/reminder/data/models/reminder_model.dart';
import 'package:smartpetcare/features/ai_recommendation/domain/pet_ai_engine.dart';

void main() {
  // ─── 1. Failure Tests ────────────────────────────────────────────────────────
  group('Failure Domain Tests', () {
    test('ServerFailure khởi tạo đúng message', () {
      const failure = ServerFailure('Lỗi server');
      expect(failure.message, 'Lỗi server');
      expect(failure, isA<Failure>());
    });

    test('CacheFailure khởi tạo đúng message', () {
      const failure = CacheFailure('Lỗi cache');
      expect(failure.message, 'Lỗi cache');
      expect(failure, isA<Failure>());
    });
  });

  // ─── 2. UserEntity Tests ─────────────────────────────────────────────────────
  group('UserEntity Domain Tests', () {
    final now = DateTime(2025, 1, 15);

    test('Tạo UserEntity với thông tin bắt buộc', () {
      final user = UserEntity(
        id: 'uid123',
        name: 'Nguyễn Thị Lan',
        email: 'lan.demo@smartpetcare.vn',
        createdAt: now,
      );

      expect(user.id, 'uid123');
      expect(user.name, 'Nguyễn Thị Lan');
      expect(user.email, 'lan.demo@smartpetcare.vn');
      expect(user.avatar, isNull);
      expect(user.createdAt, now);
    });

    test('UserEntity với avatar', () {
      final user = UserEntity(
        id: 'uid456',
        name: 'Test User',
        email: 'user@test.com',
        avatar: 'https://example.com/avatar.jpg',
        createdAt: now,
      );

      expect(user.avatar, 'https://example.com/avatar.jpg');
    });
  });

  // ─── 3. PetEntity Tests ──────────────────────────────────────────────────────
  group('PetEntity Domain Tests', () {
    final birthDate = DateTime(2023, 5, 10);
    final createdAt = DateTime(2025, 1, 1);

    test('Tạo PetEntity với thông tin thú cưng 1 năm tuổi', () {
      final pet = PetEntity(
        petId: 'pet001',
        ownerId: 'user001',
        name: 'Lucky',
        species: 'Chó',
        breed: 'Golden Retriever',
        gender: 'Đực',
        birthDate: birthDate,
        weight: 14.2,
        color: 'Vàng kim',
        createdAt: createdAt,
        updatedAt: createdAt,
      );

      expect(pet.petId, 'pet001');
      expect(pet.name, 'Lucky');
      expect(pet.species, 'Chó');
      expect(pet.breed, 'Golden Retriever');
      expect(pet.gender, 'Đực');
      expect(pet.weight, 14.2);
    });
  });

  // ─── 4. Health & Vaccine & Reminder Models Tests ─────────────────────────────
  group('Health, Vaccine & Reminder Models Tests', () {
    final now = DateTime.now();

    test('WeightLogModel khởi tạo chính xác', () {
      final log = WeightLogModel(
        logId: 'w001',
        petId: 'pet001',
        weight: 14.2,
        date: now,
        note: 'Cân nặng hàng tháng',
      );

      expect(log.weight, 14.2);
      expect(log.note, 'Cân nặng hàng tháng');
      expect(log.toJson()['weight'], 14.2);
    });

    test('VaccineModel calcStatus tính trạng thái tiêm chính xác', () {
      final futureDate = now.add(const Duration(days: 10));
      final overdueDate = now.subtract(const Duration(days: 5));

      expect(VaccineModel.calcStatus(futureDate), 'Sắp tiêm');
      expect(VaccineModel.calcStatus(overdueDate), 'Quá hạn');
      expect(VaccineModel.calcStatus(null), 'Đã tiêm');
    });

    test('ReminderModel toggle & serialization', () {
      final reminder = ReminderModel(
        reminderId: 'r001',
        petId: 'pet001',
        petName: 'Lucky',
        title: 'Tắm sấy spa',
        type: 'bath',
        dateTime: now.add(const Duration(days: 2)),
        isRepeat: false,
        isDone: false,
      );

      expect(reminder.title, 'Tắm sấy spa');
      expect(reminder.isDone, false);
      final json = reminder.toJson();
      expect(json['title'], 'Tắm sấy spa');
      expect(json['isDone'], false);
    });
  });

  // ─── 5. AI Recommendation Engine Tests ──────────────────────────────────────
  group('PetAiEngine Test - Gợi ý AI dựa trên dữ liệu 1 năm', () {
    test('PetAiEngine tạo gợi ý đúng cho thú cưng 1.5 tuổi', () {
      final birthDate = DateTime.now().subtract(const Duration(days: 550));
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó',
        breed: 'Golden Retriever',
        weight: 14.2,
        birthDate: birthDate,
        vaccines: [],
        recentHealthLogs: [],
        upcomingReminders: [],
        weightLogs: [],
      );

      expect(suggestions, isNotEmpty);
      expect(suggestions.any((s) => s.category == 'Vaccine'), isTrue);
      expect(suggestions.any((s) => s.category == 'Dinh dưỡng'), isTrue);
    });
  });

  // ─── 6. Firebase Error Helper & Validator Tests ──────────────────────────────
  group('Firebase Error Helper & Validators', () {
    test('translateFirebaseAuthError chuyển đổi tiếng Việt chuẩn', () {
      expect(translateFirebaseAuthError('[firebase_auth/user-not-found]'), contains('Email hoặc mật khẩu'));
      expect(translateFirebaseAuthError('[firebase_auth/wrong-password]'), contains('Email hoặc mật khẩu'));
      expect(translateFirebaseAuthError('[firebase_auth/email-already-in-use]'), contains('đã được sử dụng'));
      expect(translateFirebaseAuthError('[firebase_auth/weak-password]'), contains('quá yếu'));
      expect(translateFirebaseAuthError('[firebase_auth/network-request-failed]'), contains('mạng'));
    });

    test('AppValidators email validation', () {
      expect(AppValidators.validateEmail('user@smartpetcare.vn'), isNull);
      expect(AppValidators.validateEmail('invalid-email'), isNotNull);
      expect(AppValidators.validateEmail(''), isNotNull);
    });

    test('AppValidators password validation', () {
      expect(AppValidators.validatePassword('123456'), isNull);
      expect(AppValidators.validatePassword('12345'), isNotNull);
      expect(AppValidators.validatePassword(''), isNotNull);
    });

    test('AppValidators name validation', () {
      expect(AppValidators.validateName('Lucky'), isNull);
      expect(AppValidators.validateName('A'), isNotNull);
      expect(AppValidators.validateName(''), isNotNull);
    });
  });
}
