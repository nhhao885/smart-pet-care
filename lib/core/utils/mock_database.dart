import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../features/pet_management/data/models/pet_model.dart';
import '../../features/health_tracking/data/models/health_models.dart';
import '../../features/vaccine/data/models/vaccine_model.dart';
import '../../features/reminder/data/models/reminder_model.dart';

class MockDatabase {
  MockDatabase._();

  static final _uuid = const Uuid();

  // ── In-Memory Lists ────────────────────────────────────────────────────────
  static List<PetModel> pets = [];
  static List<WeightLogModel> weightLogs = [];
  static List<HealthLogModel> healthLogs = [];
  static List<MedicalRecordModel> medicalRecords = [];
  static List<VaccineModel> vaccines = [];
  static List<ReminderModel> reminders = [];

  // ── Initial Seed Data for Demo ─────────────────────────────────────────────
  static Future<void> seedData() async {
    await loadFromPrefs();
    await seedOneYearPet('user_demo_001');
    await seedOneYearPet('mock_user_123');
    if (pets.length > 1) return; // Already seeded

    final cobiId = _uuid.v4();
    final miuId = _uuid.v4();

    // 1. Seed Pets
    pets = [
      PetModel(
        petId: cobiId,
        ownerId: 'mock_user_123',
        name: 'Cobi',
        species: 'Chó',
        breed: 'Corgi',
        gender: 'Đực',
        birthDate: DateTime.now().subtract(const Duration(days: 365)), // 1 year old
        weight: 12.5,
        color: 'Vàng trắng',
        avatar: null,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
      PetModel(
        petId: miuId,
        ownerId: 'mock_user_123',
        name: 'Miu Miu',
        species: 'Mèo',
        breed: 'Mèo Anh lông ngắn',
        gender: 'Cái',
        birthDate: DateTime.now().subtract(const Duration(days: 180)), // 6 months old
        weight: 3.2,
        color: 'Xám tro',
        avatar: null,
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
        updatedAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
    ];

    // 2. Seed Weight Logs
    weightLogs = [
      // Logs for Cobi
      WeightLogModel(
        logId: _uuid.v4(),
        petId: cobiId,
        weight: 11.2,
        date: DateTime.now().subtract(const Duration(days: 60)),
        note: 'Kiểm tra cân nặng định kỳ',
      ),
      WeightLogModel(
        logId: _uuid.v4(),
        petId: cobiId,
        weight: 12.0,
        date: DateTime.now().subtract(const Duration(days: 30)),
        note: 'Tăng cân tốt',
      ),
      WeightLogModel(
        logId: _uuid.v4(),
        petId: cobiId,
        weight: 12.5,
        date: DateTime.now(),
        note: 'Cân nặng hiện tại ổn định',
      ),
      // Logs for Miu Miu
      WeightLogModel(
        logId: _uuid.v4(),
        petId: miuId,
        weight: 2.8,
        date: DateTime.now().subtract(const Duration(days: 30)),
      ),
      WeightLogModel(
        logId: _uuid.v4(),
        petId: miuId,
        weight: 3.2,
        date: DateTime.now(),
      ),
    ];

    // 3. Seed Health Logs
    healthLogs = [
      HealthLogModel(
        logId: _uuid.v4(),
        petId: cobiId,
        date: DateTime.now().subtract(const Duration(days: 2)),
        status: 'Tốt',
        note: 'Ăn khỏe, chạy nhảy hoạt bát',
      ),
      HealthLogModel(
        logId: _uuid.v4(),
        petId: cobiId,
        date: DateTime.now(),
        status: 'Bình thường',
        note: 'Hơi biếng ăn một chút buổi trưa',
      ),
    ];

    // 4. Seed Medical Records
    medicalRecords = [
      MedicalRecordModel(
        recordId: _uuid.v4(),
        petId: cobiId,
        date: DateTime.now().subtract(const Duration(days: 45)),
        diagnosis: 'Rối loạn tiêu hóa nhẹ',
        treatment: 'Uống men tiêu hóa 3 ngày',
        medicine: 'Enterogermina',
        clinic: 'Phòng khám thú y PetCare',
        vet: 'Bác sĩ Minh',
      ),
    ];

    // 5. Seed Vaccines
    vaccines = [
      VaccineModel(
        vaccineId: _uuid.v4(),
        petId: cobiId,
        name: 'Dại',
        date: DateTime.now().subtract(const Duration(days: 10)),
        nextDate: DateTime.now().add(const Duration(days: 355)),
        status: 'Đã tiêm',
        clinic: 'PetCare',
      ),
      VaccineModel(
        vaccineId: _uuid.v4(),
        petId: cobiId,
        name: '7 Bệnh (chó)',
        date: DateTime.now().subtract(const Duration(days: 15)),
        nextDate: DateTime.now().add(const Duration(days: 5)), // Sắp tiêm
        status: 'Sắp tiêm',
        clinic: 'PetCare',
      ),
    ];

    // 6. Seed Reminders
    reminders = [
      ReminderModel(
        reminderId: _uuid.v4(),
        petId: cobiId,
        petName: 'Cobi',
        title: 'Uống thuốc giun định kỳ',
        type: 'Thuốc',
        dateTime: DateTime.now().add(const Duration(days: 2, hours: 3)),
        isRepeat: false,
        isDone: false,
        note: '1 viên thuốc tẩy giun trước ăn sáng',
      ),
      ReminderModel(
        reminderId: _uuid.v4(),
        petId: miuId,
        petName: 'Miu Miu',
        title: 'Tắm rửa sấy lông',
        type: 'Tắm',
        dateTime: DateTime.now().add(const Duration(days: 4)),
        isRepeat: true,
        repeatUnit: 'tuần',
        repeatValue: 2,
        isDone: false,
      ),
    ];
    // Hậu seed dữ liệu ban đầu thì lưu vào SharedPreferences
    await saveToPrefs();
  }

  static Object? _toEncodable(Object? value) {
    if (value is Timestamp) {
      return value.toDate().toIso8601String();
    }
    return value;
  }

  static Future<void> saveToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('mock_pets', jsonEncode(pets.map((e) => e.toJson()).toList(), toEncodable: _toEncodable));
      await prefs.setString('mock_weight_logs', jsonEncode(weightLogs.map((e) => e.toJson()).toList(), toEncodable: _toEncodable));
      await prefs.setString('mock_health_logs', jsonEncode(healthLogs.map((e) => e.toJson()).toList(), toEncodable: _toEncodable));
      await prefs.setString('mock_medical_records', jsonEncode(medicalRecords.map((e) => e.toJson()).toList(), toEncodable: _toEncodable));
      await prefs.setString('mock_vaccines', jsonEncode(vaccines.map((e) => e.toJson()).toList(), toEncodable: _toEncodable));
      await prefs.setString('mock_reminders', jsonEncode(reminders.map((e) => e.toJson()).toList(), toEncodable: _toEncodable));
    } catch (e) {
      debugPrint('Lỗi lưu MockDatabase vào SharedPreferences: $e');
    }
  }

  static Future<void> loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      final petsStr = prefs.getString('mock_pets');
      if (petsStr != null) {
        final List decoded = jsonDecode(petsStr);
        pets = decoded.map((e) => PetModel.fromJson(e)).toList();
      }

      final weightStr = prefs.getString('mock_weight_logs');
      if (weightStr != null) {
        final List decoded = jsonDecode(weightStr);
        weightLogs = decoded.map((e) => WeightLogModel.fromJson(e)).toList();
      }

      final healthStr = prefs.getString('mock_health_logs');
      if (healthStr != null) {
        final List decoded = jsonDecode(healthStr);
        healthLogs = decoded.map((e) => HealthLogModel.fromJson(e)).toList();
      }

      final medicalStr = prefs.getString('mock_medical_records');
      if (medicalStr != null) {
        final List decoded = jsonDecode(medicalStr);
        medicalRecords = decoded.map((e) => MedicalRecordModel.fromJson(e)).toList();
      }

      final vaccineStr = prefs.getString('mock_vaccines');
      if (vaccineStr != null) {
        final List decoded = jsonDecode(vaccineStr);
        vaccines = decoded.map((e) => VaccineModel.fromJson(e)).toList();
      }

      final reminderStr = prefs.getString('mock_reminders');
      if (reminderStr != null) {
        final List decoded = jsonDecode(reminderStr);
        reminders = decoded.map((e) => ReminderModel.fromJson(e)).toList();
      }
    } catch (e) {
      debugPrint('Lỗi đọc MockDatabase từ SharedPreferences: $e');
    }
  }

  /// Tạo dữ liệu thú cưng 1 năm (Lucky - Golden Retriever) cho user
  static Future<void> seedOneYearPet(String ownerId) async {
    await loadFromPrefs();
    final luckyId = 'pet_lucky_${ownerId.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')}';
    final now = DateTime.now();
    DateTime daysAgo(int d) => now.subtract(Duration(days: d));
    DateTime daysFromNow(int d) => now.add(Duration(days: d));

    // Thêm bé Lucky (Chó Golden Retriever - 1.5 tuổi, quản lý 1 năm)
    pets.removeWhere((p) => p.petId == luckyId);
    pets.insert(
      0,
      PetModel(
        petId: luckyId,
        ownerId: ownerId,
        name: 'Lucky',
        species: 'Chó',
        breed: 'Golden Retriever',
        gender: 'Đực',
        birthDate: daysAgo(540), // 1.5 tuổi
        weight: 28.5,
        color: 'Vàng kim (Chip: 985141002384912)',
        avatar: null,
        createdAt: daysAgo(365),
        updatedAt: now,
      ),
    );

    // 12 Tháng Lịch sử cân nặng (tăng từ 24.0kg -> 28.5kg trong 1 năm)
    weightLogs.removeWhere((l) => l.petId == luckyId);
    final weightData = [
      (360, 21.0, 'Bắt đầu theo dõi cân nặng lúc 6 tháng tuổi'),
      (330, 22.2, 'Ăn hạt tốt, tiêu hóa khỏe'),
      (300, 23.1, 'Phát triển thể trạng tốt'),
      (270, 23.8, 'Tăng trưởng đều đặn'),
      (240, 24.0, 'Khỏe mạnh, lanh lợi'),
      (210, 24.8, 'Kiểm tra cân nặng giữa năm'),
      (180, 25.2, 'Tròn 1 tuổi, đạt 25.2 kg'),
      (150, 26.0, 'Thể trạng cân đối'),
      (120, 26.5, 'Tăng cường chạy bộ hằng ngày'),
      (90, 27.1, 'Cơ bắp săn chắc'),
      (60, 27.8, 'Cân nặng đạt chuẩn giống Golden'),
      (30, 28.0, 'Ổn định dinh dưỡng'),
      (0, 28.5, 'Cân nặng hiện tại rất khỏe mạnh (28.5 kg)'),
    ];
    for (int i = 0; i < weightData.length; i++) {
      final item = weightData[i];
      weightLogs.add(WeightLogModel(
        logId: '${luckyId}_w_$i',
        petId: luckyId,
        weight: item.$2,
        date: daysAgo(item.$1),
        note: item.$3,
      ));
    }

    // 12 Bản ghi Nhật ký sức khỏe 1 năm
    healthLogs.removeWhere((l) => l.petId == luckyId);
    final healthData = [
      (350, 'Tốt', 'Rèn thói quen đi dạo 30p mỗi sáng'),
      (315, 'Tốt', 'Ăn ngon miệng, chơi ném bóng hăng hái'),
      (280, 'Bình thường', 'Hơi ngứa tai nhẹ do thời tiết ẩm ướt'),
      (245, 'Tốt', 'Tai sạch sẽ hoàn toàn sau khi bôi thuốc'),
      (210, 'Tốt', 'Chạy nhảy tung tăng ở công viên'),
      (175, 'Tốt', 'Ngoan ngoãn, thích được chăm sóc chải lông'),
      (140, 'Bình thường', 'Hơi biếng ăn 1 bữa do giao mùa'),
      (105, 'Tốt', 'Sức ăn phục hồi mạnh mẽ'),
      (70, 'Tốt', 'Bộ lông bóng mượt, hoạt bát'),
      (35, 'Tốt', 'Răng miệng sạch sẽ, hơi thở thơm tho'),
      (10, 'Tốt', 'Năng nổ, chuẩn bị tiêm nhắc lại hàng năm'),
      (0, 'Tốt', 'Thể trạng tuyệt vời sau 1 năm đồng hành'),
    ];
    for (int i = 0; i < healthData.length; i++) {
      final item = healthData[i];
      healthLogs.add(HealthLogModel(
        logId: '${luckyId}_h_$i',
        petId: luckyId,
        date: daysAgo(item.$1),
        status: item.$2,
        note: item.$3,
      ));
    }

    // 4 Hồ sơ khám bệnh trong 1 năm
    medicalRecords.removeWhere((l) => l.petId == luckyId);
    medicalRecords.addAll([
      MedicalRecordModel(
        recordId: '${luckyId}_m_1',
        petId: luckyId,
        date: daysAgo(330),
        diagnosis: 'Khám sức khỏe tổng quát 6 tháng tuổi',
        treatment: 'Kiểm tra tim phổi, xét nghiệm máu cơ bản',
        medicine: 'Canxi Nano & D3',
        clinic: 'Bệnh viện Thú y Saigon Pet',
        vet: 'BS. Nguyễn Hoàng Nam',
      ),
      MedicalRecordModel(
        recordId: '${luckyId}_m_2',
        petId: luckyId,
        date: daysAgo(240),
        diagnosis: 'Viêm tai ngoài nhẹ',
        treatment: 'Vệ sinh rửa ống tai & nhỏ thuốc',
        medicine: 'Thuốc nhỏ tai Otibiovin 10ml',
        clinic: 'Phòng khám Thú y PetCare',
        vet: 'BS. Trần Thu Trang',
      ),
      MedicalRecordModel(
        recordId: '${luckyId}_m_3',
        petId: luckyId,
        date: daysAgo(180),
        diagnosis: 'Tẩy giun & Cắt móng 1 tuổi',
        treatment: 'Uống viên tẩy giun Endogard',
        medicine: 'Endogard 10',
        clinic: 'Bệnh viện Thú y Saigon Pet',
        vet: 'BS. Nguyễn Hoàng Nam',
      ),
      MedicalRecordModel(
        recordId: '${luckyId}_m_4',
        petId: luckyId,
        date: daysAgo(45),
        diagnosis: 'Khám định kỳ 6 tháng',
        treatment: 'Kiểm tra tổng thể, siêu âm bụng',
        medicine: 'Men tiêu hóa Probio',
        clinic: 'Phòng khám Thú y PetCare',
        vet: 'BS. Lê Minh Đức',
      ),
    ]);

    // 4 Lịch tiêm phòng trong 1 năm
    vaccines.removeWhere((v) => v.petId == luckyId);
    vaccines.addAll([
      VaccineModel(
        vaccineId: '${luckyId}_v_1',
        petId: luckyId,
        name: 'Vaccine 7 bệnh (Mũi 1)',
        date: daysAgo(350),
        nextDate: daysAgo(320),
        status: 'Đã tiêm',
        clinic: 'Saigon Pet',
      ),
      VaccineModel(
        vaccineId: '${luckyId}_v_2',
        petId: luckyId,
        name: 'Vaccine 7 bệnh (Mũi 2)',
        date: daysAgo(320),
        nextDate: daysFromNow(5),
        status: VaccineModel.calcStatus(daysFromNow(5)),
        clinic: 'Saigon Pet',
        note: 'Tiêm nhắc lại hàng năm',
      ),
      VaccineModel(
        vaccineId: '${luckyId}_v_3',
        petId: luckyId,
        name: 'Vaccine Dại hàng năm',
        date: daysAgo(300),
        nextDate: daysFromNow(65),
        status: VaccineModel.calcStatus(daysFromNow(65)),
        clinic: 'Saigon Pet',
      ),
      VaccineModel(
        vaccineId: '${luckyId}_v_4',
        petId: luckyId,
        name: 'Vaccine Phế quản (Bordetella)',
        date: daysAgo(120),
        nextDate: daysFromNow(245),
        status: 'Đã tiêm',
        clinic: 'PetCare',
      ),
    ]);

    // 6 Nhắc nhở (Đã hoàn thành & Sắp tới)
    reminders.removeWhere((r) => r.petId == luckyId);
    reminders.addAll([
      ReminderModel(
        reminderId: '${luckyId}_r_1',
        petId: luckyId,
        petName: 'Lucky',
        title: 'Tẩy giun định kỳ Q3',
        type: 'deworm',
        dateTime: daysAgo(270),
        isRepeat: false,
        isDone: true,
        note: 'Đã uống 1 viên Endogard',
      ),
      ReminderModel(
        reminderId: '${luckyId}_r_2',
        petId: luckyId,
        petName: 'Lucky',
        title: 'Tẩy giun định kỳ Q4',
        type: 'deworm',
        dateTime: daysAgo(180),
        isRepeat: false,
        isDone: true,
        note: 'Đã uống 1 viên Endogard',
      ),
      ReminderModel(
        reminderId: '${luckyId}_r_3',
        petId: luckyId,
        petName: 'Lucky',
        title: 'Tẩy giun định kỳ Q1',
        type: 'deworm',
        dateTime: daysAgo(90),
        isRepeat: false,
        isDone: true,
        note: 'Đã uống 1.5 viên Endogard',
      ),
      ReminderModel(
        reminderId: '${luckyId}_r_4',
        petId: luckyId,
        petName: 'Lucky',
        title: 'Tắm sấy & cắt tỉa lông Spa',
        type: 'bath',
        dateTime: daysAgo(3),
        isRepeat: false,
        isDone: true,
        note: 'Tắm dịch vụ tại PetCare',
      ),
      ReminderModel(
        reminderId: '${luckyId}_r_5',
        petId: luckyId,
        petName: 'Lucky',
        title: 'Tiêm nhắc lại Vaccine 7 bệnh',
        type: 'checkup',
        dateTime: daysFromNow(5),
        isRepeat: false,
        isDone: false,
        note: 'Đưa Lucky đi tiêm nhắc mũi 7 bệnh tại Saigon Pet',
      ),
      ReminderModel(
        reminderId: '${luckyId}_r_6',
        petId: luckyId,
        petName: 'Lucky',
        title: 'Tẩy giun định kỳ Q2',
        type: 'deworm',
        dateTime: daysFromNow(30),
        isRepeat: false,
        isDone: false,
        note: 'Cho uống 1.5 viên Endogard trước bữa ăn',
      ),
    ]);

    await saveToPrefs();
  }

  static void clear() {
    pets.clear();
    weightLogs.clear();
    healthLogs.clear();
    medicalRecords.clear();
    vaccines.clear();
    reminders.clear();
  }
}
