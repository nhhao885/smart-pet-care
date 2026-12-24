// TC-SCEN-001 → TC-SCEN-030
// Kiểm thử 6 scenario AI phức hợp với dữ liệu đại diện từng tài khoản demo.
// Mỗi scenario kết hợp nhiều rules cùng lúc — phản ánh đúng thực tế app.
import 'package:flutter_test/flutter_test.dart';
import 'package:smartpetcare/features/ai_recommendation/domain/pet_ai_engine.dart';
import 'package:smartpetcare/features/health_tracking/data/models/health_models.dart';
import 'package:smartpetcare/features/vaccine/data/models/vaccine_model.dart';
import 'package:smartpetcare/features/reminder/data/models/reminder_model.dart';

void main() {
  final now = DateTime.now();

  WeightLogModel wLog(int daysAgo, double kg) => WeightLogModel(
      logId: 'wl_$daysAgo', petId: 'scenario_pet', weight: kg,
      date: now.subtract(Duration(days: daysAgo)));

  HealthLogModel hLog(int daysAgo, String status) => HealthLogModel(
      logId: 'hl_$daysAgo', petId: 'scenario_pet',
      date: now.subtract(Duration(days: daysAgo)), status: status, note: '');

  VaccineModel vac(String name, String status, {int nextDays = 5}) => VaccineModel(
      vaccineId: 'v_$name', petId: 'scenario_pet', name: name,
      date: now.subtract(const Duration(days: 365)),
      nextDate: status == 'Quá hạn'
          ? now.subtract(Duration(days: nextDays))
          : now.add(Duration(days: nextDays)),
      status: status);

  ReminderModel rem(String id, String type, int daysAgo, bool done, {String title = 'Nhắc'}) =>
      ReminderModel(
        reminderId: id, petId: 'scenario_pet', petName: 'Pet',
        title: title, type: type,
        dateTime: daysAgo >= 0
            ? now.subtract(Duration(days: daysAgo))
            : now.add(Duration(days: -daysAgo)),
        isRepeat: false, isDone: done,
      );

  // ─── SCENARIO 1: Lucky (Golden Retriever, 1.5 tuổi, khỏe mạnh) ─────────────
  group('SCENARIO-1: Lucky — Chó khỏe mạnh, vaccine sắp hết hạn', () {
    late List<AiSuggestion> suggestions;

    setUp(() {
      suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó',
        breed: 'Golden Retriever',
        weight: 14.2,
        birthDate: now.subtract(const Duration(days: 540)), // 1.5 tuổi
        vaccines: [
          vac('7 bệnh', 'Sắp tiêm', nextDays: 5),  // sắp hết hạn
          vac('Dại', 'Đã tiêm', nextDays: 65),
        ],
        recentHealthLogs: [
          hLog(0, 'Tốt'), hLog(10, 'Tốt'), hLog(35, 'Tốt'),
        ],
        upcomingReminders: [
          rem('r1', 'checkup', -5, false, title: 'Tiêm nhắc lại'),
        ],
        weightLogs: [
          wLog(0, 14.2), wLog(30, 14.0), wLog(60, 13.8),
        ],
        activityLogs: null, // không có → R10
      );
    });

    test('TC-SCEN-001: Không trigger R01 (tuổi > 6 tháng)', () {
      expect(suggestions.any((s) => s.title == 'Thú cưng còn nhỏ'), isFalse);
    });

    test('TC-SCEN-002: Không trigger R02 (tuổi < 7 năm)', () {
      expect(suggestions.any((s) => s.title == 'Thú cưng lớn tuổi'), isFalse);
    });

    test('TC-SCEN-003: Golden 14.2kg dưới range 25-35kg → R03 cân nặng thấp', () {
      // Golden Retriever chuẩn 25-35kg, Lucky đang 14.2kg (chưa trưởng thành fully)
      expect(suggestions.any((s) => s.title == 'Cân nặng dưới mức'), isTrue);
    });

    test('TC-SCEN-004: Không trigger R05 (cân nặng tăng bình thường)', () {
      // 14.0→14.2 = +1.4% (< 15%)
      expect(suggestions.any((s) => s.title == 'Cân nặng tăng bất thường'), isFalse);
    });

    test('TC-SCEN-005: Không trigger R06 (vaccine chưa quá hạn)', () {
      // "Sắp tiêm" != "Quá hạn"
      expect(suggestions.any((s) => s.title.contains('vaccine quá hạn')), isFalse);
    });

    test('TC-SCEN-006: R10 trigger — không có activity logs', () {
      expect(suggestions.any((s) => s.title == 'Bé cần vận động thêm'), isTrue);
    });

    test('TC-SCEN-007: Luôn có gợi ý lượng nước (14.2kg → ~710ml)', () {
      final waterSugg = suggestions.firstWhere(
        (s) => s.title == 'Lượng nước cần mỗi ngày',
        orElse: () => const AiSuggestion(
          category: 'N/A', priority: 'N/A', icon: '', title: 'NOT FOUND', description: '', color: 0,
        ),
      );
      expect(waterSugg.title, 'Lượng nước cần mỗi ngày');
      expect(waterSugg.description, contains('710'));
    });

    test('TC-SCEN-008: Chó → có "Lịch tắm gợi ý"', () {
      expect(suggestions.any((s) => s.title == 'Lịch tắm gợi ý'), isTrue);
    });
  });

  // ─── SCENARIO 2: Mochi (Mèo Anh, nhiều cảnh báo) ──────────────────────────
  group('SCENARIO-2: Mochi — Mèo nhiều rules trigger', () {
    late List<AiSuggestion> suggestions;

    setUp(() {
      suggestions = PetAiEngine.generateSuggestions(
        species: 'Mèo',
        breed: 'Mèo Anh lông ngắn',
        weight: 5.1,
        birthDate: DateTime(2021, 7, 20), // ~5 tuổi
        vaccines: [
          vac('3 bệnh mèo', 'Sắp tiêm', nextDays: 20),
          vac('Dại', 'Đã tiêm', nextDays: 165),
        ],
        recentHealthLogs: [
          // 3 logs "kém" liên tiếp → trigger R08 + R09
          hLog(0, 'kém'), hLog(5, 'kém'), hLog(15, 'kém'),
          hLog(25, 'Bình thường'),
        ],
        upcomingReminders: [
          rem('r_vac', 'checkup', -20, false, title: 'Tiêm vaccine nhắc'),
          rem('r_bath_done', 'bath', 5, true, title: 'Tắm Mochi'),
        ],
        weightLogs: [
          // Tăng từ 4.0 → 5.1 trong 14 ngày (+27.5%) → R05
          wLog(0, 5.1),
          wLog(14, 4.0),
          wLog(42, 4.1),
          wLog(56, 4.3),
        ],
        activityLogs: null,
      );
    });

    test('TC-SCEN-009: R05 trigger — cân nặng tăng 27.5%', () {
      expect(suggestions.any((s) => s.title == 'Cân nặng tăng bất thường'), isTrue);
    });

    test('TC-SCEN-010: R08 trigger — 3 logs "kém" (>= 2 bad)', () {
      expect(suggestions.any((s) => s.title == 'Sức khỏe kém liên tục'), isTrue);
    });

    test('TC-SCEN-011: R09 trigger — 3 logs[0..2] "kém" liên tiếp', () {
      expect(suggestions.any((s) => s.title == 'Dấu hiệu bệnh kéo dài'), isTrue);
    });

    test('TC-SCEN-012: R10 trigger — không có activity logs', () {
      expect(suggestions.any((s) => s.title == 'Bé cần vận động thêm'), isTrue);
    });

    test('TC-SCEN-013: Mèo → có "Chải lông định kỳ"', () {
      expect(suggestions.any((s) => s.title == 'Chải lông định kỳ'), isTrue);
    });

    test('TC-SCEN-014: Không R06 (vaccine "Sắp tiêm", chưa "Quá hạn")', () {
      expect(suggestions.any((s) => s.title.contains('vaccine quá hạn')), isFalse);
    });

    test('TC-SCEN-015: Mochi có ít nhất 4 suggestions (nhiều rules)', () {
      expect(suggestions.length, greaterThanOrEqualTo(4));
    });
  });

  // ─── SCENARIO 3: Bông (Poodle, vaccine quá hạn + bath overdue) ─────────────
  group('SCENARIO-3: Bông — Poodle với vaccine quá hạn và nhắc tắm trễ', () {
    late List<AiSuggestion> suggestions;

    setUp(() {
      suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó',
        breed: 'Poodle',
        weight: 4.2,
        birthDate: DateTime(2022, 3, 15), // ~4 tuổi
        vaccines: [
          // R06: vaccine quá hạn
          vac('5 bệnh', 'Quá hạn', nextDays: 35),
          vac('Dại', 'Đã tiêm', nextDays: 185),
        ],
        recentHealthLogs: [
          hLog(0, 'Tốt'), hLog(10, 'Bình thường'), hLog(20, 'Tốt'),
        ],
        upcomingReminders: [
          // R11: bath reminder trễ 20 ngày, chưa done
          rem('r_bath_late', 'bath', 20, false, title: 'Tắm Bông'),
          rem('r_med', 'medicine', 3, false, title: 'Uống thuốc'),
          rem('r_deworm', 'deworm', 7, false, title: 'Tẩy giun'),
        ],
        weightLogs: [
          wLog(0, 4.2), wLog(14, 4.1), wLog(28, 4.0),
        ],
        activityLogs: null,
      );
    });

    test('TC-SCEN-016: R06 trigger — vaccine 5 bệnh quá hạn', () {
      expect(suggestions.any((s) => s.title.contains('vaccine quá hạn')), isTrue);
    });

    test('TC-SCEN-017: R11 trigger — tắm trễ 20 ngày', () {
      expect(suggestions.any((s) => s.title == 'Đã lâu chưa tắm cho bé'), isTrue);
    });

    test('TC-SCEN-018: Không R08/R09 (health logs đều tốt)', () {
      expect(suggestions.any((s) => s.title == 'Sức khỏe kém liên tục'), isFalse);
      expect(suggestions.any((s) => s.title == 'Dấu hiệu bệnh kéo dài'), isFalse);
    });

    test('TC-SCEN-019: Poodle 4.2kg trong range 2-7kg → Không R03/R04', () {
      expect(suggestions.any((s) => s.title == 'Cân nặng dưới mức'), isFalse);
      expect(suggestions.any((s) => s.title == 'Cân nặng vượt mức'), isFalse);
    });
  });

  // ─── SCENARIO 4: Pet con (< 6 tháng, chưa có vaccine) ────────────────────
  group('SCENARIO-4: Bé Cam — Shiba Inu 3 tháng tuổi, không vaccine', () {
    late List<AiSuggestion> suggestions;

    setUp(() {
      suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó',
        breed: 'Shiba Inu',
        weight: 2.5,
        birthDate: now.subtract(const Duration(days: 90)), // 3 tháng
        vaccines: [], // chưa có → R07
        recentHealthLogs: [],
        upcomingReminders: [],
        weightLogs: [],
        activityLogs: null,
      );
    });

    test('TC-SCEN-020: R01 trigger — tuổi < 6 tháng', () {
      expect(suggestions.any((s) => s.title == 'Thú cưng còn nhỏ'), isTrue);
    });

    test('TC-SCEN-021: R07 trigger — tuổi 3 tháng >= 2 tháng, chưa có vaccine', () {
      expect(suggestions.any((s) => s.title == 'Chưa có lịch tiêm vaccine'), isTrue);
    });

    test('TC-SCEN-022: Không R02 (quá trẻ, không phải lớn tuổi)', () {
      expect(suggestions.any((s) => s.title == 'Thú cưng lớn tuổi'), isFalse);
    });
  });

  // ─── SCENARIO 5: Pet già (> 7 tuổi) ──────────────────────────────────────
  group('SCENARIO-5: Bụt — Poodle 8 tuổi, vaccine quá hạn', () {
    late List<AiSuggestion> suggestions;

    setUp(() {
      suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó',
        breed: 'Poodle',
        weight: 4.8,
        birthDate: DateTime(now.year - 8, now.month, now.day), // 8 tuổi
        vaccines: [
          vac('5 bệnh', 'Quá hạn', nextDays: 35), // quá hạn → R06
        ],
        recentHealthLogs: [
          hLog(0, 'Bình thường'), hLog(10, 'Tốt'),
        ],
        upcomingReminders: [],
        weightLogs: [wLog(0, 4.8), wLog(30, 4.8)],
        activityLogs: null,
      );
    });

    test('TC-SCEN-023: R02 trigger — tuổi 8 năm > 7 năm (84 tháng)', () {
      expect(suggestions.any((s) => s.title == 'Thú cưng lớn tuổi'), isTrue);
    });

    test('TC-SCEN-024: R06 trigger — vaccine quá hạn', () {
      expect(suggestions.any((s) => s.title.contains('vaccine quá hạn')), isTrue);
    });

    test('TC-SCEN-025: Không R01 (không còn nhỏ)', () {
      expect(suggestions.any((s) => s.title == 'Thú cưng còn nhỏ'), isFalse);
    });
  });

  // ─── SCENARIO 6: Gấu (Husky, khỏe mạnh, baseline) ────────────────────────
  group('SCENARIO-6: Gấu — Husky khỏe mạnh, làm baseline', () {
    late List<AiSuggestion> suggestions;

    setUp(() {
      suggestions = PetAiEngine.generateSuggestions(
        species: 'Chó',
        breed: 'Husky',
        weight: 18.5,
        birthDate: DateTime(2020, 11, 5), // ~5-6 tuổi
        vaccines: [
          vac('7 bệnh', 'Đã tiêm', nextDays: 335),
          vac('Dại', 'Đã tiêm', nextDays: 335),
        ],
        recentHealthLogs: [
          hLog(0, 'Tốt'), hLog(10, 'Tốt'), hLog(25, 'Tốt'), hLog(40, 'Tốt'),
        ],
        upcomingReminders: [
          rem('r_check', 'checkup', -30, false, title: 'Khám định kỳ'),
        ],
        weightLogs: [
          wLog(0, 18.5), wLog(14, 18.4), wLog(28, 18.3),
          wLog(42, 18.2), wLog(56, 18.1), wLog(70, 18.0),
        ],
        activityLogs: ['walk_01', 'walk_02'], // có activity → không R10
      );
    });

    test('TC-SCEN-026: Không R01/R02 (tuổi bình thường)', () {
      expect(suggestions.any((s) => s.title == 'Thú cưng còn nhỏ'), isFalse);
      expect(suggestions.any((s) => s.title == 'Thú cưng lớn tuổi'), isFalse);
    });

    test('TC-SCEN-027: Husky 18.5kg trong range 16-27kg → Không R03/R04', () {
      expect(suggestions.any((s) => s.title == 'Cân nặng dưới mức'), isFalse);
      expect(suggestions.any((s) => s.title == 'Cân nặng vượt mức'), isFalse);
    });

    test('TC-SCEN-028: Không R05 (cân nặng ổn định)', () {
      // 18.0→18.5 = +2.8% (< 15%)
      expect(suggestions.any((s) => s.title == 'Cân nặng tăng bất thường'), isFalse);
    });

    test('TC-SCEN-029: Không R06 (vaccines "Đã tiêm")', () {
      expect(suggestions.any((s) => s.title.contains('vaccine quá hạn')), isFalse);
    });

    test('TC-SCEN-030: Không R10 (có activity logs)', () {
      expect(suggestions.any((s) => s.title == 'Bé cần vận động thêm'), isFalse);
    });

    test('TC-SCEN-031: Không R08/R09 (health logs tốt)', () {
      expect(suggestions.any((s) => s.title == 'Sức khỏe kém liên tục'), isFalse);
      expect(suggestions.any((s) => s.title == 'Dấu hiệu bệnh kéo dài'), isFalse);
    });

    test('TC-SCEN-032: Gấu vẫn có suggestions luôn xuất hiện', () {
      expect(suggestions.any((s) => s.title == 'Lượng nước cần mỗi ngày'), isTrue);
      expect(suggestions.any((s) => s.title == 'Lịch tắm gợi ý'), isTrue);
    });
  });
}
