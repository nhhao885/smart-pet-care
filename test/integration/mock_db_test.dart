// TC-MOCK-001 → TC-MOCK-020
// Kiểm thử luồng CRUD trên MockDatabase (in-memory, không cần SharedPreferences).
// Thao tác trực tiếp trên static lists.
import 'package:flutter_test/flutter_test.dart';
import 'package:smartpetcare/core/utils/mock_database.dart';
import 'package:smartpetcare/features/pet_management/data/models/pet_model.dart';
import 'package:smartpetcare/features/health_tracking/data/models/health_models.dart';
import 'package:smartpetcare/features/vaccine/data/models/vaccine_model.dart';
import 'package:smartpetcare/features/reminder/data/models/reminder_model.dart';

void main() {
  final now = DateTime.now();

  /// Helper tạo PetModel test
  PetModel makePet({
    required String id,
    required String owner,
    required String name,
    String species = 'Chó',
    String breed = 'Poodle',
    double weight = 4.0,
    int daysOld = 365,
  }) =>
      PetModel(
        petId: id,
        ownerId: owner,
        name: name,
        species: species,
        breed: breed,
        gender: 'Đực',
        birthDate: now.subtract(Duration(days: daysOld)),
        weight: weight,
        color: 'Vàng',
        avatar: null,
        createdAt: now,
        updatedAt: now,
      );

  setUp(() {
    // Reset MockDatabase về trạng thái rỗng trước mỗi test
    MockDatabase.clear();
  });

  // ─── Pet CRUD ────────────────────────────────────────────────────────────────
  group('MockDatabase: Pet CRUD', () {
    test('TC-MOCK-001: Thêm pet → danh sách tăng', () {
      expect(MockDatabase.pets.length, 0);
      MockDatabase.pets.add(makePet(id: 'p1', owner: 'u1', name: 'Bông'));
      expect(MockDatabase.pets.length, 1);
      expect(MockDatabase.pets.first.name, 'Bông');
    });

    test('TC-MOCK-002: Thêm nhiều pet, lọc theo ownerId', () {
      MockDatabase.pets.addAll([
        makePet(id: 'p1', owner: 'user_lan', name: 'Bông'),
        makePet(id: 'p2', owner: 'user_lan', name: 'Mochi', species: 'Mèo'),
        makePet(id: 'p3', owner: 'user_minh', name: 'Gấu', breed: 'Husky'),
      ]);
      final lanPets = MockDatabase.pets.where((p) => p.ownerId == 'user_lan').toList();
      expect(lanPets.length, 2);
      final minhPets = MockDatabase.pets.where((p) => p.ownerId == 'user_minh').toList();
      expect(minhPets.length, 1);
    });

    test('TC-MOCK-003: Data isolation — Minh không thấy pet của Lan', () {
      MockDatabase.pets.addAll([
        makePet(id: 'p_lan', owner: 'user_lan', name: 'Bông'),
        makePet(id: 'p_minh', owner: 'user_minh', name: 'Gấu'),
      ]);
      final lanCanSeeGau = MockDatabase.pets
          .where((p) => p.ownerId == 'user_lan' && p.name == 'Gấu')
          .isNotEmpty;
      expect(lanCanSeeGau, isFalse, reason: 'Lan không được thấy Gấu của Minh');
    });

    test('TC-MOCK-004: Xóa pet theo petId', () {
      MockDatabase.pets.addAll([
        makePet(id: 'p1', owner: 'u1', name: 'Bông'),
        makePet(id: 'p2', owner: 'u1', name: 'Mochi'),
      ]);
      MockDatabase.pets.removeWhere((p) => p.petId == 'p1');
      expect(MockDatabase.pets.length, 1);
      expect(MockDatabase.pets.first.name, 'Mochi');
    });

    test('TC-MOCK-005: Cập nhật cân nặng pet', () {
      MockDatabase.pets.add(makePet(id: 'p1', owner: 'u1', name: 'Bông', weight: 4.2));
      final index = MockDatabase.pets.indexWhere((p) => p.petId == 'p1');
      final old = MockDatabase.pets[index];
      MockDatabase.pets[index] = PetModel(
        petId: old.petId, ownerId: old.ownerId, name: old.name,
        species: old.species, breed: old.breed, gender: old.gender,
        birthDate: old.birthDate, weight: 4.5, color: old.color,
        avatar: old.avatar, createdAt: old.createdAt, updatedAt: now,
      );
      expect(MockDatabase.pets.first.weight, 4.5);
    });
  });

  // ─── Weight Log CRUD ─────────────────────────────────────────────────────────
  group('MockDatabase: Weight Log CRUD', () {
    test('TC-MOCK-006: Thêm weight log', () {
      MockDatabase.weightLogs.add(WeightLogModel(
        logId: 'w1', petId: 'p1', weight: 4.2, date: now,
      ));
      expect(MockDatabase.weightLogs.length, 1);
    });

    test('TC-MOCK-007: Lọc weight logs theo petId', () {
      MockDatabase.weightLogs.addAll([
        WeightLogModel(logId: 'w1', petId: 'p1', weight: 4.0, date: now.subtract(const Duration(days: 30))),
        WeightLogModel(logId: 'w2', petId: 'p1', weight: 4.2, date: now),
        WeightLogModel(logId: 'w3', petId: 'p2', weight: 18.5, date: now),
      ]);
      final p1Logs = MockDatabase.weightLogs.where((l) => l.petId == 'p1').toList();
      expect(p1Logs.length, 2);
    });

    test('TC-MOCK-008: Weight logs sort ascending', () {
      MockDatabase.weightLogs.addAll([
        WeightLogModel(logId: 'w3', petId: 'p1', weight: 4.2, date: now),
        WeightLogModel(logId: 'w1', petId: 'p1', weight: 3.8, date: now.subtract(const Duration(days: 60))),
        WeightLogModel(logId: 'w2', petId: 'p1', weight: 4.0, date: now.subtract(const Duration(days: 30))),
      ]);
      final sorted = MockDatabase.weightLogs
          .where((l) => l.petId == 'p1')
          .toList()
          ..sort((a, b) => a.date.compareTo(b.date));
      expect(sorted.first.weight, 3.8);
      expect(sorted.last.weight, 4.2);
    });

    test('TC-MOCK-009: Xóa weight logs khi pet bị xóa', () {
      MockDatabase.pets.add(makePet(id: 'p_del', owner: 'u1', name: 'Test'));
      MockDatabase.weightLogs.addAll([
        WeightLogModel(logId: 'w1', petId: 'p_del', weight: 5.0, date: now),
        WeightLogModel(logId: 'w2', petId: 'p_del', weight: 5.2, date: now),
      ]);
      // Mô phỏng xóa cascade
      MockDatabase.pets.removeWhere((p) => p.petId == 'p_del');
      MockDatabase.weightLogs.removeWhere((l) => l.petId == 'p_del');
      expect(MockDatabase.weightLogs.where((l) => l.petId == 'p_del').length, 0);
    });
  });

  // ─── Health Log CRUD ─────────────────────────────────────────────────────────
  group('MockDatabase: Health Log CRUD', () {
    test('TC-MOCK-010: Thêm health log với status "kém"', () {
      MockDatabase.healthLogs.add(HealthLogModel(
        logId: 'h1', petId: 'p1', date: now, status: 'kém', note: 'Bỏ ăn',
      ));
      expect(MockDatabase.healthLogs.first.status, 'kém');
    });

    test('TC-MOCK-011: Đếm health logs kém/sick/ốm cho AI rule', () {
      MockDatabase.healthLogs.addAll([
        HealthLogModel(logId: 'h1', petId: 'p2', date: now, status: 'kém', note: ''),
        HealthLogModel(logId: 'h2', petId: 'p2', date: now.subtract(const Duration(days: 5)), status: 'sick', note: ''),
        HealthLogModel(logId: 'h3', petId: 'p2', date: now.subtract(const Duration(days: 10)), status: 'Tốt', note: ''),
      ]);
      final badCount = MockDatabase.healthLogs
          .where((l) => l.petId == 'p2')
          .where((l) => ['kém', 'sick', 'ốm'].contains(l.status.toLowerCase()))
          .length;
      expect(badCount, 2);
    });
  });

  // ─── Vaccine CRUD ────────────────────────────────────────────────────────────
  group('MockDatabase: Vaccine CRUD', () {
    test('TC-MOCK-012: Thêm vaccine quá hạn', () {
      final overdue = VaccineModel(
        vaccineId: 'v1', petId: 'p1', name: 'Vaccine 5 bệnh',
        date: now.subtract(const Duration(days: 400)),
        nextDate: now.subtract(const Duration(days: 35)),
        status: 'Quá hạn',
      );
      MockDatabase.vaccines.add(overdue);
      final overdueVaccines = MockDatabase.vaccines.where((v) => v.status == 'Quá hạn').toList();
      expect(overdueVaccines.length, 1);
    });

    test('TC-MOCK-013: Lọc vaccine sắp đến hạn (<=30 ngày)', () {
      MockDatabase.vaccines.addAll([
        VaccineModel(vaccineId: 'v1', petId: 'p1', name: 'V1',
            date: now.subtract(const Duration(days: 365)),
            nextDate: now.add(const Duration(days: 5)), status: 'Sắp tiêm'),
        VaccineModel(vaccineId: 'v2', petId: 'p1', name: 'V2',
            date: now.subtract(const Duration(days: 180)),
            nextDate: now.add(const Duration(days: 185)), status: 'Đã tiêm'),
      ]);
      final upcoming = MockDatabase.vaccines.where((v) => v.status == 'Sắp tiêm').toList();
      expect(upcoming.length, 1);
      expect(upcoming.first.name, 'V1');
    });
  });

  // ─── Reminder CRUD ───────────────────────────────────────────────────────────
  group('MockDatabase: Reminder CRUD', () {
    test('TC-MOCK-014: Thêm reminder, đánh dấu done', () {
      MockDatabase.reminders.add(ReminderModel(
        reminderId: 'r1', petId: 'p1', petName: 'Bông',
        title: 'Tắm Bông', type: 'bath',
        dateTime: now.add(const Duration(days: 2)),
        isRepeat: false, isDone: false,
      ));
      expect(MockDatabase.reminders.first.isDone, false);

      // Đánh dấu done (thay thế object)
      final idx = MockDatabase.reminders.indexWhere((r) => r.reminderId == 'r1');
      final old = MockDatabase.reminders[idx];
      MockDatabase.reminders[idx] = ReminderModel(
        reminderId: old.reminderId, petId: old.petId, petName: old.petName,
        title: old.title, type: old.type, dateTime: old.dateTime,
        isRepeat: old.isRepeat, isDone: true,
      );
      expect(MockDatabase.reminders.first.isDone, true);
    });

    test('TC-MOCK-015: Đếm upcoming reminders (7 ngày tới, chưa done)', () {
      MockDatabase.reminders.addAll([
        ReminderModel(reminderId: 'r1', petId: 'p1', petName: 'Test',
            title: 'R1', type: 'checkup', dateTime: now.add(const Duration(days: 2)),
            isRepeat: false, isDone: false),
        ReminderModel(reminderId: 'r2', petId: 'p1', petName: 'Test',
            title: 'R2', type: 'bath', dateTime: now.add(const Duration(days: 5)),
            isRepeat: false, isDone: false),
        ReminderModel(reminderId: 'r3', petId: 'p1', petName: 'Test',
            title: 'R3 done', type: 'medicine', dateTime: now.add(const Duration(days: 1)),
            isRepeat: false, isDone: true), // done → không tính
        ReminderModel(reminderId: 'r4', petId: 'p1', petName: 'Test',
            title: 'R4 far', type: 'checkup', dateTime: now.add(const Duration(days: 10)),
            isRepeat: false, isDone: false), // > 7 ngày → không tính
      ]);
      final upcomingCount = MockDatabase.reminders.where((r) =>
          !r.isDone &&
          r.dateTime.isAfter(now) &&
          r.dateTime.isBefore(now.add(const Duration(days: 7)))
      ).length;
      expect(upcomingCount, 2, reason: 'Chỉ r1 và r2 nằm trong 7 ngày tới và chưa done');
    });

    test('TC-MOCK-016: Đếm overdue reminders (quá hạn, chưa done)', () {
      MockDatabase.reminders.addAll([
        ReminderModel(reminderId: 'r1', petId: 'p1', petName: 'Test',
            title: 'Quá hạn 1', type: 'medicine',
            dateTime: now.subtract(const Duration(days: 3)),
            isRepeat: false, isDone: false),
        ReminderModel(reminderId: 'r2', petId: 'p1', petName: 'Test',
            title: 'Quá hạn 2', type: 'deworm',
            dateTime: now.subtract(const Duration(days: 7)),
            isRepeat: false, isDone: false),
        ReminderModel(reminderId: 'r3', petId: 'p1', petName: 'Test',
            title: 'Đã xong', type: 'bath',
            dateTime: now.subtract(const Duration(days: 5)),
            isRepeat: false, isDone: true), // done → không tính overdue
      ]);
      final overdueCount = MockDatabase.reminders.where((r) =>
          !r.isDone && r.dateTime.isBefore(now)
      ).length;
      expect(overdueCount, 2);
    });

    test('TC-MOCK-017: clear() xóa tất cả data', () {
      MockDatabase.pets.add(makePet(id: 'p1', owner: 'u1', name: 'Test'));
      MockDatabase.reminders.add(ReminderModel(
        reminderId: 'r1', petId: 'p1', petName: 'Test',
        title: 'Test', type: 'bath',
        dateTime: now, isRepeat: false, isDone: false,
      ));
      MockDatabase.clear();
      expect(MockDatabase.pets.isEmpty, isTrue);
      expect(MockDatabase.reminders.isEmpty, isTrue);
    });
  });
}
