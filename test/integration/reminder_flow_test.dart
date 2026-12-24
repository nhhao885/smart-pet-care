// TC-REM-FLOW-001 → TC-REM-FLOW-015
// Kiểm thử luồng nhắc nhở đầy đủ: tạo → hiển thị → đánh dấu done → badge count.
// Sử dụng MockDatabase in-memory, không cần Firebase hoặc SharedPreferences.
import 'package:flutter_test/flutter_test.dart';
import 'package:smartpetcare/core/utils/mock_database.dart';
import 'package:smartpetcare/features/reminder/data/models/reminder_model.dart';

void main() {
  final now = DateTime.now();

  ReminderModel makeReminder({
    required String id,
    required String petId,
    required String title,
    required String type,
    required DateTime dateTime,
    bool isDone = false,
    bool isRepeat = false,
    String? note,
  }) =>
      ReminderModel(
        reminderId: id,
        petId: petId,
        petName: 'Test Pet',
        title: title,
        type: type,
        dateTime: dateTime,
        isRepeat: isRepeat,
        isDone: isDone,
        note: note,
      );

  setUp(() => MockDatabase.clear());

  // ─── 1. Tạo nhắc nhở ────────────────────────────────────────────────────────
  group('Luồng 1: Tạo nhắc nhở', () {
    test('TC-REM-FLOW-001: Tạo reminder checkup → lưu đúng thông tin', () {
      final rem = makeReminder(
        id: 'r1', petId: 'p1',
        title: 'Tiêm vaccine 5 bệnh nhắc lại',
        type: 'checkup',
        dateTime: now.add(const Duration(days: 5)),
      );
      MockDatabase.reminders.add(rem);
      expect(MockDatabase.reminders.length, 1);
      expect(MockDatabase.reminders.first.title, 'Tiêm vaccine 5 bệnh nhắc lại');
      expect(MockDatabase.reminders.first.type, 'checkup');
      expect(MockDatabase.reminders.first.isDone, false);
    });

    test('TC-REM-FLOW-002: Tạo reminder bath với repeat', () {
      final rem = makeReminder(
        id: 'r2', petId: 'p1',
        title: 'Tắm sấy định kỳ',
        type: 'bath',
        dateTime: now.add(const Duration(days: 7)),
        isRepeat: true,
      );
      MockDatabase.reminders.add(rem);
      expect(MockDatabase.reminders.first.isRepeat, true);
      expect(MockDatabase.reminders.first.type, 'bath');
    });

    test('TC-REM-FLOW-003: Tạo reminder với note bổ sung', () {
      final rem = makeReminder(
        id: 'r3', petId: 'p1',
        title: 'Tẩy giun định kỳ Q2',
        type: 'deworm',
        dateTime: now.add(const Duration(days: 30)),
        note: 'Cho uống 1.5 viên Endogard trước bữa ăn',
      );
      MockDatabase.reminders.add(rem);
      expect(MockDatabase.reminders.first.note, contains('Endogard'));
    });
  });

  // ─── 2. Phân loại nhắc nhở ──────────────────────────────────────────────────
  group('Luồng 2: Phân loại sắp tới / quá hạn / đã hoàn thành', () {
    setUp(() {
      MockDatabase.reminders.addAll([
        // Upcoming: trong 7 ngày tới, chưa done
        makeReminder(id: 'r_up1', petId: 'p1', title: 'Tiêm vaccine', type: 'checkup',
            dateTime: now.add(const Duration(days: 2))),
        makeReminder(id: 'r_up2', petId: 'p1', title: 'Tắm', type: 'bath',
            dateTime: now.add(const Duration(days: 5))),
        // Far upcoming: > 7 ngày, chưa done
        makeReminder(id: 'r_far', petId: 'p1', title: 'Khám định kỳ', type: 'checkup',
            dateTime: now.add(const Duration(days: 30))),
        // Overdue: đã qua, chưa done
        makeReminder(id: 'r_ov1', petId: 'p1', title: 'Uống thuốc', type: 'medicine',
            dateTime: now.subtract(const Duration(days: 3))),
        makeReminder(id: 'r_ov2', petId: 'p1', title: 'Tẩy giun', type: 'deworm',
            dateTime: now.subtract(const Duration(days: 7))),
        makeReminder(id: 'r_ov3', petId: 'p1', title: 'Khám da', type: 'checkup',
            dateTime: now.subtract(const Duration(days: 1))),
        // Done: đã hoàn thành
        makeReminder(id: 'r_done1', petId: 'p2', title: 'Tắm Mochi', type: 'bath',
            dateTime: now.subtract(const Duration(days: 5)), isDone: true),
      ]);
    });

    test('TC-REM-FLOW-004: Đếm upcoming 7 ngày = 2', () {
      final count = MockDatabase.reminders.where((r) =>
          !r.isDone &&
          r.dateTime.isAfter(now) &&
          r.dateTime.isBefore(now.add(const Duration(days: 7)))
      ).length;
      expect(count, 2);
    });

    test('TC-REM-FLOW-005: Đếm overdue (quá hạn, chưa done) = 3', () {
      final count = MockDatabase.reminders.where((r) =>
          !r.isDone && r.dateTime.isBefore(now)
      ).length;
      expect(count, 3);
    });

    test('TC-REM-FLOW-006: Đếm done = 1', () {
      final count = MockDatabase.reminders.where((r) => r.isDone).length;
      expect(count, 1);
    });

    test('TC-REM-FLOW-007: Bông có 3 reminder quá hạn (seed scenario)', () {
      final bongOverdue = MockDatabase.reminders.where((r) =>
          r.petId == 'p1' &&
          !r.isDone &&
          r.dateTime.isBefore(now)
      ).length;
      expect(bongOverdue, 3);
    });
  });

  // ─── 3. Đánh dấu hoàn thành ─────────────────────────────────────────────────
  group('Luồng 3: Đánh dấu reminder là done', () {
    setUp(() {
      MockDatabase.reminders.addAll([
        makeReminder(id: 'r1', petId: 'p1', title: 'Tắm Bông', type: 'bath',
            dateTime: now.add(const Duration(days: 2))),
        makeReminder(id: 'r2', petId: 'p1', title: 'Tẩy giun', type: 'deworm',
            dateTime: now.add(const Duration(days: 10))),
      ]);
    });

    test('TC-REM-FLOW-008: Đánh dấu r1 done → isDone = true', () {
      final idx = MockDatabase.reminders.indexWhere((r) => r.reminderId == 'r1');
      final old = MockDatabase.reminders[idx];
      MockDatabase.reminders[idx] = ReminderModel(
        reminderId: old.reminderId, petId: old.petId, petName: old.petName,
        title: old.title, type: old.type, dateTime: old.dateTime,
        isRepeat: old.isRepeat, isDone: true,
      );
      expect(MockDatabase.reminders.firstWhere((r) => r.reminderId == 'r1').isDone, true);
    });

    test('TC-REM-FLOW-009: Badge count giảm sau khi đánh dấu done', () {
      // Count before
      final countBefore = MockDatabase.reminders.where((r) =>
          !r.isDone && r.dateTime.isAfter(now) &&
          r.dateTime.isBefore(now.add(const Duration(days: 7)))
      ).length;
      expect(countBefore, 1); // chỉ r1 trong 7 ngày

      // Đánh dấu done
      final idx = MockDatabase.reminders.indexWhere((r) => r.reminderId == 'r1');
      final old = MockDatabase.reminders[idx];
      MockDatabase.reminders[idx] = ReminderModel(
        reminderId: old.reminderId, petId: old.petId, petName: old.petName,
        title: old.title, type: old.type, dateTime: old.dateTime,
        isRepeat: old.isRepeat, isDone: true,
      );

      final countAfter = MockDatabase.reminders.where((r) =>
          !r.isDone && r.dateTime.isAfter(now) &&
          r.dateTime.isBefore(now.add(const Duration(days: 7)))
      ).length;
      expect(countAfter, 0);
    });

    test('TC-REM-FLOW-010: r2 vẫn là false sau khi đánh dấu r1 done', () {
      final idx = MockDatabase.reminders.indexWhere((r) => r.reminderId == 'r1');
      final old = MockDatabase.reminders[idx];
      MockDatabase.reminders[idx] = ReminderModel(
        reminderId: old.reminderId, petId: old.petId, petName: old.petName,
        title: old.title, type: old.type, dateTime: old.dateTime,
        isRepeat: old.isRepeat, isDone: true,
      );
      expect(MockDatabase.reminders.firstWhere((r) => r.reminderId == 'r2').isDone, false);
    });
  });

  // ─── 4. Xóa nhắc nhở ────────────────────────────────────────────────────────
  group('Luồng 4: Xóa nhắc nhở', () {
    setUp(() {
      MockDatabase.reminders.addAll([
        makeReminder(id: 'r1', petId: 'p1', title: 'R1', type: 'bath',
            dateTime: now.add(const Duration(days: 1))),
        makeReminder(id: 'r2', petId: 'p1', title: 'R2', type: 'medicine',
            dateTime: now.add(const Duration(days: 5))),
      ]);
    });

    test('TC-REM-FLOW-011: Xóa r1 → còn lại r2', () {
      MockDatabase.reminders.removeWhere((r) => r.reminderId == 'r1');
      expect(MockDatabase.reminders.length, 1);
      expect(MockDatabase.reminders.first.reminderId, 'r2');
    });

    test('TC-REM-FLOW-012: Xóa tất cả reminder của pet → list rỗng', () {
      MockDatabase.reminders.removeWhere((r) => r.petId == 'p1');
      expect(MockDatabase.reminders.isEmpty, isTrue);
    });
  });

  // ─── 5. Nhắc nhở tắm + AI Rule ──────────────────────────────────────────────
  group('Luồng 5: Bath reminder + AI R11 condition', () {
    test('TC-REM-FLOW-013: Bath reminder 20 ngày trước, chưa done → AI trigger condition', () {
      final bathRem = makeReminder(
        id: 'r_bath', petId: 'p1', title: 'Tắm dịch vụ spa',
        type: 'bath', dateTime: now.subtract(const Duration(days: 20)),
      );
      MockDatabase.reminders.add(bathRem);

      final hasOverdueBath = MockDatabase.reminders.any((r) =>
          (r.type == 'bath' || r.title.contains('Tắm')) &&
          !r.isDone &&
          now.difference(r.dateTime).inDays > 14
      );
      expect(hasOverdueBath, isTrue);
    });

    test('TC-REM-FLOW-014: Bath done 20 ngày trước → KHÔNG trigger AI condition', () {
      final bathRem = makeReminder(
        id: 'r_bath_done', petId: 'p1', title: 'Tắm spa',
        type: 'bath', dateTime: now.subtract(const Duration(days: 20)),
        isDone: true,
      );
      MockDatabase.reminders.add(bathRem);

      final hasOverdueBath = MockDatabase.reminders.any((r) =>
          (r.type == 'bath' || r.title.contains('Tắm')) &&
          !r.isDone &&
          now.difference(r.dateTime).inDays > 14
      );
      expect(hasOverdueBath, isFalse);
    });

    test('TC-REM-FLOW-015: Bath 10 ngày trước (< 14) → KHÔNG trigger AI condition', () {
      final bathRem = makeReminder(
        id: 'r_bath_recent', petId: 'p1', title: 'Tắm',
        type: 'bath', dateTime: now.subtract(const Duration(days: 10)),
      );
      MockDatabase.reminders.add(bathRem);

      final hasOverdueBath = MockDatabase.reminders.any((r) =>
          (r.type == 'bath' || r.title.contains('Tắm')) &&
          !r.isDone &&
          now.difference(r.dateTime).inDays > 14
      );
      expect(hasOverdueBath, isFalse);
    });
  });
}
