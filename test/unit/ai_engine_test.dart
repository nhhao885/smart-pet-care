// TC-AI-R01 → TC-AI-R13 + TC-AI-COMBO
// Kiểm thử toàn bộ 13 quy tắc AI engine — không cần Firebase.
// PetAiEngine.generateSuggestions() chỉ dùng thuần Dart, không gọi platform channel.
import 'package:flutter_test/flutter_test.dart';
import 'package:smartpetcare/features/ai_recommendation/domain/pet_ai_engine.dart';
import 'package:smartpetcare/features/health_tracking/data/models/health_models.dart';
import 'package:smartpetcare/features/vaccine/data/models/vaccine_model.dart';
import 'package:smartpetcare/features/reminder/data/models/reminder_model.dart';

void main() {
  final now = DateTime.now();

  // ── Helper: tạo WeightLogModel nhanh ───────────────────────────────────────
  WeightLogModel makeWeight(int daysAgo, double kg) => WeightLogModel(
        logId: 'w_$daysAgo',
        petId: 'pet_test',
        weight: kg,
        date: now.subtract(Duration(days: daysAgo)),
      );

  HealthLogModel makeHealth(int daysAgo, String status) => HealthLogModel(
        logId: 'h_$daysAgo',
        petId: 'pet_test',
        date: now.subtract(Duration(days: daysAgo)),
        status: status,
        note: 'Test note',
      );

  VaccineModel makeVaccine(String status, {int daysFromNow = 5}) => VaccineModel(
        vaccineId: 'v_test',
        petId: 'pet_test',
        name: 'Vaccine Test',
        date: now.subtract(const Duration(days: 365)),
        nextDate: status == 'Quá hạn'
            ? now.subtract(Duration(days: daysFromNow.abs()))
            : now.add(Duration(days: daysFromNow)),
        status: status,
      );

  ReminderModel makeBathReminder({required int daysAgo, required bool isDone}) =>
      ReminderModel(
        reminderId: 'r_bath',
        petId: 'pet_test',
        petName: 'Test Pet',
        title: 'Tắm sấy lông',
        type: 'bath',
        dateTime: now.subtract(Duration(days: daysAgo)),
        isRepeat: false,
        isDone: isDone,
      );

  // ─── Rule R01: Thú cưng < 6 tháng tuổi ────────────────────────────────────
  group('AI-R01: Tuổi < 6 tháng → "Thú cưng còn nhỏ"', () {
    test('TC-AI-R01-a: Thú cưng 3 tháng (90 ngày) → trigger', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Chihuahua', weight: 1.5,
        birthDate: now.subtract(const Duration(days: 90)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(
        suggestions.any((s) => s.title == 'Thú cưng còn nhỏ'),
        isTrue,
        reason: 'Phải có gợi ý "Thú cưng còn nhỏ" khi < 6 tháng',
      );
    });

    test('TC-AI-R01-b: Thú cưng 5 tháng → vẫn trigger', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Mèo', breed: 'Munchkin', weight: 2.0,
        birthDate: DateTime(now.year, now.month - 5, now.day),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Thú cưng còn nhỏ'), isTrue);
    });

    test('TC-AI-R01-c: Thú cưng đúng 6 tháng → KHÔNG trigger', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 3.0,
        birthDate: now.subtract(const Duration(days: 182)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Thú cưng còn nhỏ'), isFalse);
    });
  });

  // ─── Rule R02: Thú cưng >= 7 tuổi (84 tháng) ──────────────────────────────
  group('AI-R02: Tuổi >= 7 tuổi → "Thú cưng lớn tuổi"', () {
    test('TC-AI-R02-a: Thú cưng 8 tuổi → trigger', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 4.8,
        birthDate: DateTime(now.year - 8, now.month, now.day),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(
        suggestions.any((s) => s.title == 'Thú cưng lớn tuổi'),
        isTrue,
        reason: 'Phải có gợi ý "Thú cưng lớn tuổi" khi >= 7 tuổi',
      );
    });

    test('TC-AI-R02-b: Thú cưng đúng 7 tuổi → trigger', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Mèo', breed: 'Persian', weight: 5.0,
        birthDate: DateTime(now.year - 7, now.month, now.day),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Thú cưng lớn tuổi'), isTrue);
    });

    test('TC-AI-R02-c: Thú cưng 6 tuổi 11 tháng → KHÔNG trigger', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Husky', weight: 20.0,
        birthDate: now.subtract(const Duration(days: 2525)), // ~6.9 năm
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Thú cưng lớn tuổi'), isFalse);
    });
  });

  // ─── Rules R03 + R04: Cân nặng so với chuẩn giống ──────────────────────────
  group('AI-R03: Cân nặng dưới mức chuẩn giống', () {
    test('TC-AI-R03: Poodle 1.5kg (min=2kg) → "Cân nặng dưới mức"', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 1.5,
        birthDate: now.subtract(const Duration(days: 365)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Cân nặng dưới mức'), isTrue);
    });

    test('TC-AI-R03b: Mèo Anh 2.0kg (min=3.5kg) → "Cân nặng dưới mức"', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Mèo', breed: 'Mèo Anh lông ngắn', weight: 2.0,
        birthDate: now.subtract(const Duration(days: 730)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Cân nặng dưới mức'), isTrue);
    });
  });

  group('AI-R04: Cân nặng vượt mức chuẩn giống', () {
    test('TC-AI-R04: Poodle 9kg (max=7kg) → "Cân nặng vượt mức"', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 9.0,
        birthDate: now.subtract(const Duration(days: 365)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Cân nặng vượt mức'), isTrue);
    });

    test('TC-AI-R04b: Poodle 4.2kg (trong range 2-7kg) → KHÔNG trigger', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 4.2,
        birthDate: now.subtract(const Duration(days: 365)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Cân nặng dưới mức'), isFalse);
      expect(suggestions.any((s) => s.title == 'Cân nặng vượt mức'), isFalse);
    });
  });

  // ─── Rule R05: Cân nặng tăng > 15% trong 30 ngày ──────────────────────────
  group('AI-R05: Cân nặng tăng > 15% → "Cân nặng tăng bất thường"', () {
    test('TC-AI-R05-a: Mochi scenario 4.0kg→5.1kg (+27.5%) → trigger', () {
      // weightLogs[0] là mới nhất (today), weightLogs[1] là cách đây 14 ngày
      final wLogs = [
        makeWeight(0, 5.1),   // hôm nay — index 0 = latest
        makeWeight(14, 4.0),  // 14 ngày trước (trong 30 ngày)
      ];
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Mèo', breed: 'Mèo Anh lông ngắn', weight: 5.1,
        birthDate: now.subtract(const Duration(days: 1825)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [],
        weightLogs: wLogs,
      );
      expect(
        suggestions.any((s) => s.title == 'Cân nặng tăng bất thường'),
        isTrue,
        reason: 'Tăng 27.5% phải trigger AI-R05',
      );
    });

    test('TC-AI-R05-b: Tăng đúng 15% → KHÔNG trigger (phải > 15%)', () {
      final wLogs = [
        makeWeight(0, 4.6),   // hôm nay
        makeWeight(20, 4.0),  // 20 ngày trước, tăng đúng 15%
      ];
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Mèo', breed: 'Mèo Anh lông ngắn', weight: 4.6,
        birthDate: now.subtract(const Duration(days: 1825)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [],
        weightLogs: wLogs,
      );
      expect(suggestions.any((s) => s.title == 'Cân nặng tăng bất thường'), isFalse);
    });

    test('TC-AI-R05-c: Tăng 20% nhưng log cách hơn 30 ngày → KHÔNG trigger', () {
      final wLogs = [
        makeWeight(0, 4.8),   // hôm nay
        makeWeight(45, 4.0),  // 45 ngày trước (> 30 ngày)
      ];
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Mèo', breed: 'Mèo Anh lông ngắn', weight: 4.8,
        birthDate: now.subtract(const Duration(days: 1825)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [],
        weightLogs: wLogs,
      );
      expect(suggestions.any((s) => s.title == 'Cân nặng tăng bất thường'), isFalse);
    });
  });

  // ─── Rule R06: Vaccine quá hạn ─────────────────────────────────────────────
  group('AI-R06: Vaccine quá hạn → "X vaccine quá hạn"', () {
    test('TC-AI-R06-a: 1 vaccine Quá hạn → trigger với tên vaccine', () {
      final vac = makeVaccine('Quá hạn', daysFromNow: 35);
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 4.2,
        birthDate: now.subtract(const Duration(days: 1095)),
        vaccines: [vac], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title.contains('vaccine quá hạn')), isTrue);
    });

    test('TC-AI-R06-b: Vaccine "Sắp tiêm" → KHÔNG trigger R06', () {
      final vac = makeVaccine('Sắp tiêm', daysFromNow: 5);
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 4.2,
        birthDate: now.subtract(const Duration(days: 1095)),
        vaccines: [vac], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title.contains('vaccine quá hạn')), isFalse);
    });
  });

  // ─── Rule R07: Chưa có vaccine + tuổi >= 2 tháng ──────────────────────────
  group('AI-R07: Không vaccine + tuổi >= 2 tháng → "Chưa có lịch tiêm"', () {
    test('TC-AI-R07-a: Chó 6 tháng, không có vaccine → trigger', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Golden Retriever', weight: 12.0,
        birthDate: now.subtract(const Duration(days: 180)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(
        suggestions.any((s) => s.title == 'Chưa có lịch tiêm vaccine'),
        isTrue,
      );
    });

    test('TC-AI-R07-b: Mèo 18 tháng, không có vaccine → trigger', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Mèo', breed: 'Bengal', weight: 4.5,
        birthDate: now.subtract(const Duration(days: 548)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Chưa có lịch tiêm vaccine'), isTrue);
    });

    test('TC-AI-R07-c: Có ít nhất 1 vaccine → KHÔNG trigger', () {
      final vac = makeVaccine('Đã tiêm', daysFromNow: 185);
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 4.0,
        birthDate: now.subtract(const Duration(days: 365)),
        vaccines: [vac], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Chưa có lịch tiêm vaccine'), isFalse);
    });

    test('TC-AI-R07-d: Chó 1.5 tháng (< 2 tháng), không vaccine → KHÔNG trigger', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 0.5,
        birthDate: now.subtract(const Duration(days: 45)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Chưa có lịch tiêm vaccine'), isFalse);
    });
  });

  // ─── Rule R08: >= 2 health log "kém/sick/ốm" ──────────────────────────────
  group('AI-R08: >= 2 log "kém/sick/ốm" → "Sức khỏe kém liên tục"', () {
    test('TC-AI-R08-a: 3 log "kém" → trigger', () {
      final logs = [makeHealth(0, 'kém'), makeHealth(5, 'kém'), makeHealth(10, 'kém')];
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Mèo', breed: 'Mèo Anh lông ngắn', weight: 5.1,
        birthDate: now.subtract(const Duration(days: 1825)),
        vaccines: [], recentHealthLogs: logs, upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Sức khỏe kém liên tục'), isTrue);
    });

    test('TC-AI-R08-b: 2 log "sick" → trigger', () {
      final logs = [makeHealth(0, 'sick'), makeHealth(3, 'sick')];
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Husky', weight: 18.5,
        birthDate: now.subtract(const Duration(days: 1825)),
        vaccines: [], recentHealthLogs: logs, upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Sức khỏe kém liên tục'), isTrue);
    });

    test('TC-AI-R08-c: 1 log "ốm" → KHÔNG trigger (cần >= 2)', () {
      final logs = [makeHealth(0, 'ốm')];
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 4.0,
        birthDate: now.subtract(const Duration(days: 365)),
        vaccines: [], recentHealthLogs: logs, upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Sức khỏe kém liên tục'), isFalse);
    });

    test('TC-AI-R08-d: Status "poor" (không phải kém/sick/ốm) → KHÔNG trigger', () {
      // Status 'poor' không nằm trong check của AI engine
      final logs = [makeHealth(0, 'poor'), makeHealth(3, 'poor'), makeHealth(7, 'poor')];
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 4.0,
        birthDate: now.subtract(const Duration(days: 365)),
        vaccines: [], recentHealthLogs: logs, upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Sức khỏe kém liên tục'), isFalse);
    });
  });

  // ─── Rule R09: 3 log đầu tiên liên tiếp "sick/ốm/kém/mệt" ────────────────
  group('AI-R09: 3 logs[0..2] sick/ốm/kém/mệt → "Dấu hiệu bệnh kéo dài"', () {
    test('TC-AI-R09-a: 3 logs "ốm" liên tiếp → trigger', () {
      final logs = [makeHealth(0, 'ốm'), makeHealth(1, 'ốm'), makeHealth(2, 'ốm')];
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Mèo', breed: 'Mèo Anh lông ngắn', weight: 5.1,
        birthDate: now.subtract(const Duration(days: 1825)),
        vaccines: [], recentHealthLogs: logs, upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Dấu hiệu bệnh kéo dài'), isTrue);
    });

    test('TC-AI-R09-b: Mix "mệt", "kém", "sick" → trigger', () {
      final logs = [
        makeHealth(0, 'sick'), makeHealth(1, 'mệt'), makeHealth(2, 'kém'),
      ];
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 4.0,
        birthDate: now.subtract(const Duration(days: 365)),
        vaccines: [], recentHealthLogs: logs, upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Dấu hiệu bệnh kéo dài'), isTrue);
    });

    test('TC-AI-R09-c: log[1] là "Tốt" → phá chuỗi, KHÔNG trigger', () {
      final logs = [
        makeHealth(0, 'sick'), makeHealth(1, 'Tốt'), makeHealth(2, 'sick'),
      ];
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 4.0,
        birthDate: now.subtract(const Duration(days: 365)),
        vaccines: [], recentHealthLogs: logs, upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Dấu hiệu bệnh kéo dài'), isFalse);
    });
  });

  // ─── Rule R10: activityLogs rỗng/null ─────────────────────────────────────
  group('AI-R10: Không activity logs → "Bé cần vận động thêm"', () {
    test('TC-AI-R10-a: activityLogs = null → trigger', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Corgi', weight: 12.0,
        birthDate: now.subtract(const Duration(days: 730)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
        activityLogs: null, // null → trigger
      );
      expect(suggestions.any((s) => s.title == 'Bé cần vận động thêm'), isTrue);
    });

    test('TC-AI-R10-b: activityLogs = [] → trigger', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Corgi', weight: 12.0,
        birthDate: now.subtract(const Duration(days: 730)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
        activityLogs: [], // empty list → trigger
      );
      expect(suggestions.any((s) => s.title == 'Bé cần vận động thêm'), isTrue);
    });
  });

  // ─── Rule R11: Bath reminder quá hạn > 14 ngày ───────────────────────────
  group('AI-R11: Bath reminder trễ > 14 ngày + isDone=false → "Đã lâu chưa tắm"', () {
    test('TC-AI-R11-a: Bath reminder trễ 20 ngày, chưa done → trigger', () {
      final rem = makeBathReminder(daysAgo: 20, isDone: false);
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 4.2,
        birthDate: now.subtract(const Duration(days: 730)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [rem], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Đã lâu chưa tắm cho bé'), isTrue);
    });

    test('TC-AI-R11-b: Bath reminder trễ đúng 14 ngày → KHÔNG trigger (phải > 14)', () {
      final rem = makeBathReminder(daysAgo: 14, isDone: false);
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 4.2,
        birthDate: now.subtract(const Duration(days: 730)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [rem], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Đã lâu chưa tắm cho bé'), isFalse);
    });

    test('TC-AI-R11-c: Bath reminder trễ 20 ngày nhưng isDone=true → KHÔNG trigger', () {
      final rem = makeBathReminder(daysAgo: 20, isDone: true);
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 4.2,
        birthDate: now.subtract(const Duration(days: 730)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [rem], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Đã lâu chưa tắm cho bé'), isFalse);
    });

    test('TC-AI-R11-d: Title chứa "Tắm" (không phải type bath) → vẫn trigger', () {
      final rem = ReminderModel(
        reminderId: 'r_tub',
        petId: 'pet_test',
        petName: 'Test',
        title: 'Tắm dịch vụ spa',   // title chứa "Tắm"
        type: 'checkup',              // type không phải 'bath'
        dateTime: now.subtract(const Duration(days: 20)),
        isRepeat: false,
        isDone: false,
      );
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 4.2,
        birthDate: now.subtract(const Duration(days: 730)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [rem], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Đã lâu chưa tắm cho bé'), isTrue);
    });
  });

  // ─── Rule R12 & R13: Mùa hè / Mùa đông ────────────────────────────────────
  group('AI-R12 & R13: Cảnh báo theo mùa', () {
    test('TC-AI-R12: Tháng 7 (hiện tại) → "Mùa hè nắng nóng" (nếu đang là tháng 5-8)', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Husky', weight: 18.5,
        birthDate: now.subtract(const Duration(days: 1825)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      final currentMonth = DateTime.now().month;
      if (currentMonth >= 5 && currentMonth <= 8) {
        expect(suggestions.any((s) => s.title == 'Mùa hè nắng nóng'), isTrue,
            reason: 'Tháng $currentMonth phải trigger R12');
      } else if (currentMonth >= 11 || currentMonth <= 2) {
        expect(suggestions.any((s) => s.title == 'Mùa đông lạnh'), isTrue,
            reason: 'Tháng $currentMonth phải trigger R13');
      }
    });

    test('TC-AI-R13: Kiểm tra mùa hiện tại khớp với output', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Mèo', breed: 'Persian', weight: 4.5,
        birthDate: now.subtract(const Duration(days: 730)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      final m = DateTime.now().month;
      // Chỉ 1 trong 2 rule mùa được trigger, không bao giờ cả hai
      final hasSummer = suggestions.any((s) => s.title == 'Mùa hè nắng nóng');
      final hasWinter = suggestions.any((s) => s.title == 'Mùa đông lạnh');
      expect(hasSummer && hasWinter, isFalse, reason: 'Không thể có cả hè lẫn đông');
      // Ít nhất 1 hoặc không có (tháng trung gian)
      final isValidMonth = (hasSummer && m >= 5 && m <= 8) ||
          (hasWinter && (m >= 11 || m <= 2)) ||
          (!hasSummer && !hasWinter);
      expect(isValidMonth, isTrue);
    });
  });

  // ─── Suggestions luôn có ───────────────────────────────────────────────────
  group('AI-CONST: Suggestions luôn xuất hiện bất kể input', () {
    test('TC-AI-CONST-01: Luôn có "Lượng nước cần mỗi ngày"', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 4.2,
        birthDate: now.subtract(const Duration(days: 730)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(
        suggestions.any((s) => s.title == 'Lượng nước cần mỗi ngày'),
        isTrue,
      );
    });

    test('TC-AI-CONST-02: Chó → luôn có "Lịch tắm gợi ý"', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Husky', weight: 18.5,
        birthDate: now.subtract(const Duration(days: 730)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Lịch tắm gợi ý'), isTrue);
    });

    test('TC-AI-CONST-03: Mèo → luôn có "Chải lông định kỳ"', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Mèo', breed: 'Mèo Anh lông ngắn', weight: 5.0,
        birthDate: now.subtract(const Duration(days: 730)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions.any((s) => s.title == 'Chải lông định kỳ'), isTrue);
    });

    test('TC-AI-CONST-04: Kết quả không bao giờ rỗng', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 4.0,
        birthDate: now.subtract(const Duration(days: 730)),
        vaccines: [], recentHealthLogs: [], upcomingReminders: [], weightLogs: [],
      );
      expect(suggestions, isNotEmpty);
    });
  });

  // ─── AiSuggestion Entity ───────────────────────────────────────────────────
  group('AiSuggestion: Priority levels hợp lệ', () {
    test('TC-AI-PRIO: Tất cả priority đều là Cao/Trung bình/Thấp', () {
      final suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó', breed: 'Poodle', weight: 1.5, // underweight → R03
        birthDate: now.subtract(const Duration(days: 90)), // < 6 tháng → R01
        vaccines: [], // no vaccines + age >= 2m → R07
        recentHealthLogs: [makeHealth(0, 'kém'), makeHealth(3, 'kém')], // R08
        upcomingReminders: [makeBathReminder(daysAgo: 20, isDone: false)], // R11
        weightLogs: [],
      );
      final validPriorities = {'Cao', 'Trung bình', 'Thấp'};
      for (final s in suggestions) {
        expect(validPriorities.contains(s.priority), isTrue,
            reason: '${s.title} có priority "${s.priority}" không hợp lệ');
      }
    });
  });
}
