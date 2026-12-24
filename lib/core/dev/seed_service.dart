import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../features/authentication/data/models/user_model.dart';
import '../../features/pet_management/data/models/pet_model.dart';
import '../../features/health_tracking/data/models/health_models.dart';
import '../../features/vaccine/data/models/vaccine_model.dart';
import '../../features/reminder/data/models/reminder_model.dart';
import '../utils/mock_database.dart';

/// Service chỉ dùng trong môi trường development để tạo dữ liệu mẫu.
/// KHÔNG import hoặc sử dụng trong production build.
class SeedService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const String _defaultDemoPassword = String.fromEnvironment(
    'DEV_SEED_PASSWORD',
    defaultValue: 'SmartPetDemo!2026',
  );

  /// Helper: tính ngày tương đối từ hôm nay
  DateTime _daysFromNow(int days) => DateTime.now().add(Duration(days: days));
  DateTime _daysAgo(int days) => DateTime.now().subtract(Duration(days: days));

  /// Chạy toàn bộ seed: xóa cũ -> tạo users -> pets -> logs -> vaccines -> reminders
  /// Bao gồm 3 scenario AI đặc biệt: pet con (R01), pet già (R02), pet không vaccine (R07)
  Future<void> seedAll() async {
    // 1. Đảm bảo Firebase Auth đã có demo user đăng nhập để thỏa mãn Firestore Rule
    String primaryDemoUid = 'user_demo_001';
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: 'lan.demo@smartpetcare.vn',
        password: _defaultDemoPassword,
      );
      primaryDemoUid = cred.user!.uid;
    } on FirebaseAuthException catch (_) {
      try {
        final cred = await _auth.createUserWithEmailAndPassword(
          email: 'lan.demo@smartpetcare.vn',
          password: _defaultDemoPassword,
        );
        primaryDemoUid = cred.user!.uid;
        await cred.user!.updateDisplayName('Nguyễn Thị Lan');
      } catch (_) {}
    } catch (_) {}

    // 2. Xóa dữ liệu cũ an toàn
    try {
      await _clearDemoData();
    } catch (e) {
      debugPrint('Clear demo data notice: $e');
    }

    // 3. Seed toàn bộ
    final userMap = await _seedUsers();
    final realPrimaryUid = userMap['user_demo_001'] ?? primaryDemoUid;

    await _seedPets(userMap);
    await _seedWeightLogs();
    await _seedHealthLogs();
    await _seedMedicalRecords();
    await _seedVaccines();
    await _seedReminders();
    await _seedScenarioPets(userMap); // 3 scenario AI bổ sung
    
    // Seed 1-year pet Lucky cho tài khoản demo chính với real UID
    await seedOneYearPet(realPrimaryUid);

    // Đăng nhập lại với tài khoản demo chính
    try {
      await _auth.signInWithEmailAndPassword(
        email: 'lan.demo@smartpetcare.vn',
        password: _defaultDemoPassword,
      );
    } catch (_) {}
  }

  /// Xóa dữ liệu cũ của demo users và demo pets trước khi seed lại.
  Future<void> _clearDemoData() async {
    // Bao gồm cả 3 scenario pets mới thêm
    final demoPetIds = ['pet_001', 'pet_002', 'pet_003', 'pet_004', 'pet_005', 'pet_006'];
    final demoUserIds = ['user_demo_001', 'user_demo_002'];

    final collectionsWithPetId = [
      'pets',
      'weight_logs',
      'health_logs',
      'medical_records',
      'vaccines',
      'reminders',
    ];

    for (final col in collectionsWithPetId) {
      for (final petId in demoPetIds) {
        final snap = await _db.collection(col).where('petId', isEqualTo: petId).get();
        for (final doc in snap.docs) {
          await doc.reference.delete();
        }
      }
    }

    // Xóa các pet theo docId trực tiếp nếu có
    for (final petId in demoPetIds) {
      final docRef = _db.collection('pets').doc(petId);
      final docSnap = await docRef.get();
      if (docSnap.exists) {
        await docRef.delete();
      }
    }

    // Xóa user docs
    for (final uid in demoUserIds) {
      final docRef = _db.collection('users').doc(uid);
      final docSnap = await docRef.get();
      if (docSnap.exists) {
        await docRef.delete();
      }
    }

    // Tìm xóa theo email nếu user UID khác demoId
    final usersSnap = await _db
        .collection('users')
        .where('email', whereIn: ['lan.demo@smartpetcare.vn', 'minh.demo@smartpetcare.vn'])
        .get();
    for (final doc in usersSnap.docs) {
      await doc.reference.delete();
    }
  }

  /// Tạo 2 Demo Users trong Firebase Auth & Firestore
  Future<Map<String, String>> _seedUsers() async {
    final userMap = <String, String>{};

    final usersToSeed = [
      {
        'demoId': 'user_demo_001',
        'name': 'Nguyễn Thị Lan',
        'email': 'lan.demo@smartpetcare.vn',
        'password': _defaultDemoPassword,
      },
      {
        'demoId': 'user_demo_002',
        'name': 'Trần Văn Minh',
        'email': 'minh.demo@smartpetcare.vn',
        'password': _defaultDemoPassword,
      },
    ];

    for (final u in usersToSeed) {
      String uid;
      try {
        final cred = await _auth.createUserWithEmailAndPassword(
          email: u['email']!,
          password: u['password']!,
        );
        uid = cred.user!.uid;
        await cred.user!.updateDisplayName(u['name']);
      } on FirebaseAuthException catch (e) {
        if (e.code == 'email-already-in-use') {
          try {
            final cred = await _auth.signInWithEmailAndPassword(
              email: u['email']!,
              password: u['password']!,
            );
            uid = cred.user!.uid;
          } catch (_) {
            uid = u['demoId']!;
          }
        } else {
          uid = u['demoId']!;
        }
      } catch (_) {
        uid = u['demoId']!;
      }

      userMap[u['demoId']!] = uid;

      final userModel = UserModel(
        id: uid,
        name: u['name']!,
        email: u['email']!,
        avatar: null,
        createdAt: DateTime.now(),
      );

      // Lưu document vào Firestore
      await _db.collection('users').doc(uid).set(userModel.toJson());

      // Lưu thêm bản ghi tương ứng demoId nếu uid khác demoId để backup
      if (uid != u['demoId']!) {
        await _db.collection('users').doc(u['demoId']!).set(userModel.toJson());
      }
    }

    return userMap;
  }

  /// Tạo 3 Demo Pets theo đúng yêu cầu người dùng
  Future<void> _seedPets(Map<String, String> userMap) async {
    final currentUserUid = _auth.currentUser?.uid;
    final primaryOwner = userMap['user_demo_001'] ?? (currentUserUid ?? 'user_demo_001');
    final now = DateTime.now();

    final pets = [
      PetModel(
        petId: 'pet_001',
        ownerId: primaryOwner,
        name: 'Lucky',
        species: 'Chó',
        breed: 'Golden Retriever',
        gender: 'Đực',
        birthDate: DateTime(2025, 1, 15), // 1.5 tuổi
        weight: 28.5,
        color: 'Vàng kim (Chip: 985141002384912)',
        avatar: null,
        createdAt: now,
        updatedAt: now,
      ),
      PetModel(
        petId: 'pet_002',
        ownerId: primaryOwner,
        name: 'Miu Miu',
        species: 'Mèo',
        breed: 'Anh Lông Ngắn',
        gender: 'Cái',
        birthDate: DateTime(2025, 6, 10), // 1 tuổi
        weight: 4.2,
        color: 'Xám xanh (Chip: 985141008821034)',
        avatar: null,
        createdAt: now,
        updatedAt: now,
      ),
      PetModel(
        petId: 'pet_003',
        ownerId: primaryOwner,
        name: 'Búp Bê',
        species: 'Chó',
        breed: 'Poodle Toy',
        gender: 'Cái',
        birthDate: DateTime(2025, 12, 20), // 7 tháng tuổi
        weight: 3.8,
        color: 'Nâu đỏ (Chưa gắn chip)',
        avatar: null,
        createdAt: now,
        updatedAt: now,
      ),
    ];

    for (final pet in pets) {
      await _db.collection('pets').doc(pet.petId).set(pet.toJson());
      if (currentUserUid != null && currentUserUid != primaryOwner) {
        await _db.collection('pets').doc('${pet.petId}_$currentUserUid').set(
          PetModel(
            petId: '${pet.petId}_$currentUserUid',
            ownerId: currentUserUid,
            name: pet.name,
            species: pet.species,
            breed: pet.breed,
            gender: pet.gender,
            birthDate: pet.birthDate,
            weight: pet.weight,
            color: pet.color,
            avatar: pet.avatar,
            createdAt: pet.createdAt,
            updatedAt: pet.updatedAt,
          ).toJson(),
        );
      }
    }
  }

  /// Tạo chuỗi bản ghi cân nặng 6 tháng gần nhất cho Lucky, Miu Miu & Búp Bê
  Future<void> _seedWeightLogs() async {
    final weightLogs = <WeightLogModel>[
      // Lucky (pet_001): 24.0kg ➔ 25.2kg ➔ 26.5kg ➔ 27.1kg ➔ 28.0kg ➔ 28.5kg
      WeightLogModel(logId: 'wlog_001_1', petId: 'pet_001', date: _daysAgo(150), weight: 24.0, note: 'Theo dõi cân nặng tháng 1'),
      WeightLogModel(logId: 'wlog_001_2', petId: 'pet_001', date: _daysAgo(120), weight: 25.2, note: 'Tăng trưởng tốt'),
      WeightLogModel(logId: 'wlog_001_3', petId: 'pet_001', date: _daysAgo(90),  weight: 26.5, note: 'Cơ bắp săn chắc'),
      WeightLogModel(logId: 'wlog_001_4', petId: 'pet_001', date: _daysAgo(60),  weight: 27.1, note: 'Dinh dưỡng ổn định'),
      WeightLogModel(logId: 'wlog_001_5', petId: 'pet_001', date: _daysAgo(30),  weight: 28.0, note: 'Thể trạng rất khỏe mạnh'),
      WeightLogModel(logId: 'wlog_001_6', petId: 'pet_001', date: _daysAgo(0),   weight: 28.5, note: 'Cân nặng hiện tại đạt chuẩn'),

      // Miu Miu (pet_002): 3.6 -> 4.2 kg (Theo dõi giảm cân nhẹ)
      WeightLogModel(logId: 'wlog_002_1', petId: 'pet_002', date: _daysAgo(120), weight: 3.6),
      WeightLogModel(logId: 'wlog_002_2', petId: 'pet_002', date: _daysAgo(90),  weight: 3.8),
      WeightLogModel(logId: 'wlog_002_3', petId: 'pet_002', date: _daysAgo(60),  weight: 4.0),
      WeightLogModel(logId: 'wlog_002_4', petId: 'pet_002', date: _daysAgo(30),  weight: 4.1),
      WeightLogModel(logId: 'wlog_002_5', petId: 'pet_002', date: _daysAgo(0),   weight: 4.2, note: 'Chế độ ăn kiêng nhẹ'),

      // Búp Bê (pet_003): 2.5 -> 3.8 kg (Tăng trưởng cún con)
      WeightLogModel(logId: 'wlog_003_1', petId: 'pet_003', date: _daysAgo(90),  weight: 2.5, note: 'Lúc mới về nhà'),
      WeightLogModel(logId: 'wlog_003_2', petId: 'pet_003', date: _daysAgo(60),  weight: 3.0),
      WeightLogModel(logId: 'wlog_003_3', petId: 'pet_003', date: _daysAgo(30),  weight: 3.4),
      WeightLogModel(logId: 'wlog_003_4', petId: 'pet_003', date: _daysAgo(0),   weight: 3.8, note: 'Đang tăng trưởng đều'),
    ];

    for (final log in weightLogs) {
      await _db.collection('weight_logs').doc(log.logId).set(log.toJson());
    }
  }

  /// Tạo nhật ký sức khỏe
  Future<void> _seedHealthLogs() async {
    final healthLogs = <HealthLogModel>[
      HealthLogModel(logId: 'hlog_001_1', petId: 'pet_001', date: _daysAgo(30), status: 'good', note: 'Ăn uống ngon miệng, thích chạy nhảy'),
      HealthLogModel(logId: 'hlog_001_2', petId: 'pet_001', date: _daysAgo(15), status: 'good', note: 'Bộ lông mượt mà, năng động'),
      HealthLogModel(logId: 'hlog_001_3', petId: 'pet_001', date: _daysAgo(0),  status: 'good', note: 'Thể trạng tuyệt vời'),

      HealthLogModel(logId: 'hlog_002_1', petId: 'pet_002', date: _daysAgo(20), status: 'good', note: 'Ngoan ngoãn, ngủ đủ giấc'),
      HealthLogModel(logId: 'hlog_002_2', petId: 'pet_002', date: _daysAgo(0),  status: 'good', note: 'Tâm trạng thoải mái'),

      HealthLogModel(logId: 'hlog_003_1', petId: 'pet_003', date: _daysAgo(10), status: 'good', note: 'Hoạt bát, bắt đầu học đi dạo bằng dây dắt'),
      HealthLogModel(logId: 'hlog_003_2', petId: 'pet_003', date: _daysAgo(0),  status: 'good', note: 'Khỏe mạnh, mọc răng đầy đủ'),
    ];

    for (final log in healthLogs) {
      await _db.collection('health_logs').doc(log.logId).set(log.toJson());
    }
  }

  /// Tạo hồ sơ khám bệnh theo mốc thời gian của người dùng
  Future<void> _seedMedicalRecords() async {
    final medicalRecords = <MedicalRecordModel>[
      MedicalRecordModel(
        recordId: 'med_001_1',
        petId: 'pet_001',
        date: DateTime(2026, 1, 5),
        diagnosis: 'Tẩy giun định kỳ & Nhỏ thuốc trị ve rận',
        treatment: 'Cho uống Endogard & Nhỏ thuốc gáy Frontline Plus',
        medicine: 'Endogard 10, Frontline Plus',
        clinic: 'Bệnh viện Thú y Saigon Pet',
        vet: 'BS. Nguyễn Hoàng Nam',
      ),
      MedicalRecordModel(
        recordId: 'med_001_2',
        petId: 'pet_001',
        date: DateTime(2026, 4, 15),
        diagnosis: 'Khám tổng quát & Vệ sinh tai định kỳ',
        treatment: 'Kiểm tra răng miệng, rửa ống tai',
        medicine: 'Dung dịch rửa tai Epi-Otic',
        clinic: 'Phòng khám Thú y PetCare',
        vet: 'BS. Trần Thu Trang',
      ),
      MedicalRecordModel(
        recordId: 'med_001_3',
        petId: 'pet_001',
        date: DateTime(2026, 6, 10),
        diagnosis: 'Kiểm tra da & Dị ứng nhẹ do thời tiết',
        treatment: 'Bôi kem dưỡng ẩm chống dị ứng da',
        medicine: 'Dermacool Spray',
        clinic: 'Phòng khám Thú y PetCare',
        vet: 'BS. Lê Minh Đức',
      ),
    ];

    for (final record in medicalRecords) {
      await _db.collection('medical_records').doc(record.recordId).set(record.toJson());
    }
  }

  /// Tạo lịch tiêm phòng theo đúng yêu cầu người dùng
  Future<void> _seedVaccines() async {
    final vaccines = <VaccineModel>[
      // Lucky (Chó): Vắc-xin 7 bệnh & Dại
      VaccineModel(
        vaccineId: 'vac_001_1',
        petId: 'pet_001',
        name: 'Vắc-xin 7 bệnh (Vanguard 7 / Zoetis)',
        date: DateTime(2026, 2, 15),
        nextDate: DateTime(2027, 2, 15),
        status: 'Đã tiêm',
        clinic: 'Bệnh viện Thú y Saigon Pet',
      ),
      VaccineModel(
        vaccineId: 'vac_001_2',
        petId: 'pet_001',
        name: 'Vắc-xin Phòng Dại (Rabies)',
        date: DateTime(2026, 3, 20),
        nextDate: DateTime(2027, 3, 20),
        status: 'Đã tiêm',
        clinic: 'Bệnh viện Thú y Saigon Pet',
      ),

      // Miu Miu (Mèo): Vắc-xin 4 bệnh (Purevax RCPCh) - Sắp tiêm
      VaccineModel(
        vaccineId: 'vac_002_1',
        petId: 'pet_002',
        name: 'Vắc-xin 4 bệnh cho Mèo (Purevax RCPCh)',
        date: DateTime(2025, 7, 10),
        nextDate: DateTime(2026, 8, 10), // 10/08/2026 -> Sắp tiêm
        status: VaccineModel.calcStatus(DateTime(2026, 8, 10)),
        clinic: 'Phòng khám Thú y PetCare',
        note: 'Tiêm nhắc lại hàng năm cho Miu Miu',
      ),

      // Búp Bê (Poodle Toy): Vắc-xin 7 bệnh
      VaccineModel(
        vaccineId: 'vac_003_1',
        petId: 'pet_003',
        name: 'Vắc-xin 7 bệnh cho Chó con',
        date: DateTime(2026, 2, 1),
        nextDate: DateTime(2027, 2, 1),
        status: 'Đã tiêm',
        clinic: 'Phòng khám Thú y PetCare',
      ),
    ];

    for (final vac in vaccines) {
      await _db.collection('vaccines').doc(vac.vaccineId).set(vac.toJson());
    }
  }

  /// Tạo danh sách nhắc nhở theo đúng thời khóa biểu của người dùng
  Future<void> _seedReminders() async {
    final reminders = <ReminderModel>[
      // Lịch cho ăn hàng ngày
      ReminderModel(
        reminderId: 'rem_001_1',
        petId: 'pet_001',
        petName: 'Lucky',
        title: 'Cho Lucky ăn sáng (200g hạt + pate)',
        type: 'food',
        dateTime: DateTime.now().copyWith(hour: 7, minute: 30),
        isRepeat: true,
        isDone: false,
      ),
      ReminderModel(
        reminderId: 'rem_001_2',
        petId: 'pet_001',
        petName: 'Lucky',
        title: 'Cho Lucky ăn tối (200g hạt + ức gà xé)',
        type: 'food',
        dateTime: DateTime.now().copyWith(hour: 18, minute: 30),
        isRepeat: true,
        isDone: false,
      ),

      // Lịch đi Spa / Tắm rửa cuối tuần
      ReminderModel(
        reminderId: 'rem_001_3',
        petId: 'pet_001',
        petName: 'Lucky',
        title: 'Tắm rửa & cắt tỉa móng Spa cuối tuần',
        type: 'bath',
        dateTime: _daysFromNow(3).copyWith(hour: 15, minute: 0),
        isRepeat: false,
        isDone: false,
        note: 'Hẹn dịch vụ tại PetCare Spa',
      ),

      // Lịch uống thuốc / Tẩy giun sắp tới (15/08/2026)
      ReminderModel(
        reminderId: 'rem_001_4',
        petId: 'pet_001',
        petName: 'Lucky',
        title: 'Nhắc nhở tẩy giun đợt tiếp theo',
        type: 'deworm',
        dateTime: DateTime(2026, 8, 15, 9, 0),
        isRepeat: false,
        isDone: false,
        note: 'Cho uống 1.5 viên Endogard',
      ),

      // Lịch tái khám & tiêm phòng vắc-xin cho Miu Miu (10/08/2026)
      ReminderModel(
        reminderId: 'rem_002_1',
        petId: 'pet_002',
        petName: 'Miu Miu',
        title: 'Tái khám & Tiêm vắc-xin 4 bệnh nhắc lại',
        type: 'checkup',
        dateTime: DateTime(2026, 8, 10, 10, 0),
        isRepeat: false,
        isDone: false,
        note: 'Đưa Miu Miu đến PetCare tiêm nhắc mũi 4 bệnh',
      ),
    ];

    for (final rem in reminders) {
      await _db.collection('reminders').doc(rem.reminderId).set(rem.toJson());
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SCENARIO PETS — Bổ sung 3 thú cưng đặc biệt để test đủ 13 AI rules
  // ═══════════════════════════════════════════════════════════════════════════

  /// Seed 3 pet scenario đặc biệt:
  /// - pet_004 "Bé Cam" (Shiba Inu 3 tháng): trigger AI-R01 + AI-R07
  /// - pet_005 "Bụt" (Poodle 8 tuổi): trigger AI-R02 + AI-R06
  /// - pet_006 "Nova" (German Shepherd 18 tháng, KHÔNG có vaccine): trigger AI-R07
  Future<void> _seedScenarioPets(Map<String, String> userMap) async {
    final ownerA = userMap['user_demo_001'] ?? 'user_demo_001';
    final ownerB = userMap['user_demo_002'] ?? 'user_demo_002';
    final now = DateTime.now();

    // ─── pet_004: Bé Cam — Shiba Inu 3 tháng tuổi ────────────────────────────
    // Triggers: AI-R01 (tuổi < 6 tháng) + AI-R07 (không vaccine, tuổi >= 2 tháng)
    final puppy = PetModel(
      petId: 'pet_004',
      ownerId: ownerA,
      name: 'Bé Cam',
      species: 'Chó',     // Dùng 'Chó' để AI engine nhận diện
      breed: 'Shiba Inu',
      gender: 'female',
      birthDate: _daysAgo(90), // 3 tháng tuổi
      weight: 2.5,
      color: 'Vàng cam',
      avatar: null,
      createdAt: now,
      updatedAt: now,
    );

    // ─── pet_005: Bụt — Poodle 8 tuổi ────────────────────────────────────────
    // Triggers: AI-R02 (tuổi >= 7 năm = 84 tháng) + AI-R06 (vaccine quá hạn)
    final senior = PetModel(
      petId: 'pet_005',
      ownerId: ownerA,
      name: 'Bụt',
      species: 'Chó',
      breed: 'Poodle',
      gender: 'male',
      birthDate: _daysAgo(2920), // ~8 năm tuổi
      weight: 4.8,
      color: 'Trắng',
      avatar: null,
      createdAt: now,
      updatedAt: now,
    );

    // ─── pet_006: Nova — German Shepherd 18 tháng, KHÔNG CÓ VACCINE ───────────
    // Triggers: AI-R07 (không vaccine, tuổi >= 2 tháng)
    final noVaccinePet = PetModel(
      petId: 'pet_006',
      ownerId: ownerB,
      name: 'Nova',
      species: 'Chó',
      breed: 'German Shepherd',
      gender: 'female',
      birthDate: _daysAgo(548), // ~18 tháng
      weight: 22.0,
      color: 'Đen vàng',
      avatar: null,
      createdAt: now,
      updatedAt: now,
    );

    try {
      // Lưu 3 pet vào Firestore
      for (final pet in [puppy, senior, noVaccinePet]) {
        await _db.collection('pets').doc(pet.petId).set(pet.toJson());
      }

      // ── Weight logs cho pet_004 (Bé Cam - puppy) ──────────────────────────
      final puppyWeights = [
        WeightLogModel(logId: 'wlog_004_1', petId: 'pet_004', date: _daysAgo(30), weight: 2.0,
            note: 'Cân lúc mới đón về'),
        WeightLogModel(logId: 'wlog_004_2', petId: 'pet_004', date: _daysAgo(0), weight: 2.5,
            note: 'Đang phát triển tốt'),
      ];
      for (final log in puppyWeights) {
        await _db.collection('weight_logs').doc(log.logId).set(log.toJson());
      }

      // ── Health logs cho pet_004 (Bé Cam) ──────────────────────────────────
      final puppyHealth = [
        HealthLogModel(logId: 'hlog_004_1', petId: 'pet_004', date: _daysAgo(10),
            status: 'good', note: 'Ăn ngoan, tò mò khám phá'),
        HealthLogModel(logId: 'hlog_004_2', petId: 'pet_004', date: _daysAgo(0),
            status: 'good', note: 'Hoạt bát, đang học lệnh cơ bản'),
      ];
      for (final log in puppyHealth) {
        await _db.collection('health_logs').doc(log.logId).set(log.toJson());
      }

      // ── Vaccine cho pet_005 (Bụt - senior) - đã quá hạn 35 ngày → AI-R06 ─
      final seniorVaccine = VaccineModel(
        vaccineId: 'vac_005_1',
        petId: 'pet_005',
        name: 'Vaccine 5 bệnh',
        date: _daysAgo(400),
        nextDate: _daysAgo(35), // Quá hạn 35 ngày
        status: VaccineModel.calcStatus(_daysAgo(35)),
      );
      await _db.collection('vaccines').doc(seniorVaccine.vaccineId).set(seniorVaccine.toJson());

      // ── Weight + Health logs cho pet_005 (Bụt - senior) ──────────────────
      final seniorWeights = [
        WeightLogModel(logId: 'wlog_005_1', petId: 'pet_005', date: _daysAgo(60), weight: 4.9,
            note: 'Cân nặng ổn định tuổi cao'),
        WeightLogModel(logId: 'wlog_005_2', petId: 'pet_005', date: _daysAgo(0), weight: 4.8,
            note: 'Nhẹ hơn chút, theo dõi thêm'),
      ];
      for (final log in seniorWeights) {
        await _db.collection('weight_logs').doc(log.logId).set(log.toJson());
      }

      final seniorHealth = [
        HealthLogModel(logId: 'hlog_005_1', petId: 'pet_005', date: _daysAgo(30),
            status: 'good', note: 'Khỏe nhưng đi lại chậm hơn trước'),
        HealthLogModel(logId: 'hlog_005_2', petId: 'pet_005', date: _daysAgo(10),
            status: 'fair', note: 'Hơi đau khớp khi trời nóng'),
        HealthLogModel(logId: 'hlog_005_3', petId: 'pet_005', date: _daysAgo(0),
            status: 'good', note: 'Uống Glucosamine đều đặn, cải thiện'),
      ];
      for (final log in seniorHealth) {
        await _db.collection('health_logs').doc(log.logId).set(log.toJson());
      }

      // ── Medical record cho pet_005 (Bụt) ──────────────────────────────────
      final seniorMedical = MedicalRecordModel(
        recordId: 'med_005_1',
        petId: 'pet_005',
        date: _daysAgo(180),
        diagnosis: 'Khám lão khoa định kỳ',
        treatment: 'Kiểm tra khớp, răng, mắt',
        medicine: 'Glucosamine & Chondroitin',
        clinic: 'Bệnh viện Thú y Saigon Pet',
        vet: 'BS. Nguyễn Hoàng Nam',
      );
      await _db.collection('medical_records').doc(seniorMedical.recordId).set(seniorMedical.toJson());

      // ── Weight + Health logs cho pet_006 (Nova - no vaccine) ─────────────
      final novaWeights = [
        WeightLogModel(logId: 'wlog_006_1', petId: 'pet_006', date: _daysAgo(30), weight: 21.5,
            note: 'Tăng cân đều'),
        WeightLogModel(logId: 'wlog_006_2', petId: 'pet_006', date: _daysAgo(0), weight: 22.0,
            note: 'Thể trạng tốt'),
      ];
      for (final log in novaWeights) {
        await _db.collection('weight_logs').doc(log.logId).set(log.toJson());
      }

      final novaHealth = [
        HealthLogModel(logId: 'hlog_006_1', petId: 'pet_006', date: _daysAgo(20),
            status: 'good', note: 'Ăn khỏe, vui vẻ'),
        HealthLogModel(logId: 'hlog_006_2', petId: 'pet_006', date: _daysAgo(0),
            status: 'good', note: 'Hoạt bát, nhưng chưa được tiêm vaccine'),
      ];
      for (final log in novaHealth) {
        await _db.collection('health_logs').doc(log.logId).set(log.toJson());
      }

      // ── Reminder cho Nova — nhắc chủ đi tiêm vaccine ngay ────────────────
      final novaReminder = ReminderModel(
        reminderId: 'rem_006_1',
        petId: 'pet_006',
        petName: 'Nova',
        title: 'Đưa Nova đi tiêm vaccine lần đầu',
        type: 'checkup',
        dateTime: _daysFromNow(3),
        isRepeat: false,
        isDone: false,
        note: 'Nova 18 tháng chưa có vaccine — cần tiêm ngay',
      );
      await _db.collection('reminders').doc(novaReminder.reminderId).set(novaReminder.toJson());

    } catch (e) {
      debugPrint('Seed scenario pets notice: $e');
    }
  }

  /// Tạo thú cưng 1 năm (Lucky) cho 1 userId cụ thể trong cả Firestore & MockDatabase
  Future<void> seedOneYearPet(String ownerId) async {
    final luckyId = 'pet_lucky_${ownerId.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')}';
    final now = DateTime.now();

    // 1. Pet Lucky
    final pet = PetModel(
      petId: luckyId,
      ownerId: ownerId,
      name: 'Lucky',
      species: 'Chó',
      breed: 'Golden Retriever',
      gender: 'Đực',
      birthDate: _daysAgo(540),
      weight: 14.2,
      color: 'Vàng kim',
      avatar: null,
      createdAt: _daysAgo(365),
      updatedAt: now,
    );

    try {
      await _db.collection('pets').doc(luckyId).set(pet.toJson());

      // 2. 13 bản ghi Cân nặng (8.5kg -> 14.2kg)
      final weightData = [
        (360, 8.5, 'Bắt đầu theo dõi cân nặng lúc 6 tháng tuổi'),
        (330, 9.0, 'Ăn hạt tốt, tiêu hóa khỏe'),
        (300, 9.6, 'Phát triển thể trạng tốt'),
        (270, 10.2, 'Tăng trưởng đều đặn'),
        (240, 10.8, 'Khỏe mạnh, lanh lợi'),
        (210, 11.4, 'Kiểm tra cân nặng giữa năm'),
        (180, 12.0, 'Tròn 1 tuổi, đạt 12.0 kg'),
        (150, 12.5, 'Thể trạng cân đối'),
        (120, 13.0, 'Tăng cường chạy bộ hằng ngày'),
        (90, 13.4, 'Cơ bắp săn chắc'),
        (60, 13.8, 'Cân nặng đạt chuẩn giống Golden'),
        (30, 14.0, 'Ổn định dinh dưỡng'),
        (0, 14.2, 'Cân nặng hiện tại rất khỏe mạnh'),
      ];
      for (int i = 0; i < weightData.length; i++) {
        final item = weightData[i];
        final log = WeightLogModel(
          logId: '${luckyId}_w_$i',
          petId: luckyId,
          weight: item.$2,
          date: _daysAgo(item.$1),
          note: item.$3,
        );
        await _db.collection('weight_logs').doc(log.logId).set(log.toJson());
      }

      // 3. 12 bản ghi Sức khỏe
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
        final log = HealthLogModel(
          logId: '${luckyId}_h_$i',
          petId: luckyId,
          date: _daysAgo(item.$1),
          status: item.$2,
          note: item.$3,
        );
        await _db.collection('health_logs').doc(log.logId).set(log.toJson());
      }

      // 4. Hồ sơ khám bệnh
      final medicals = [
        MedicalRecordModel(
          recordId: '${luckyId}_m_1',
          petId: luckyId,
          date: _daysAgo(330),
          diagnosis: 'Khám sức khỏe tổng quát 6 tháng tuổi',
          treatment: 'Kiểm tra tim phổi, xét nghiệm máu cơ bản',
          medicine: 'Canxi Nano & D3',
          clinic: 'Bệnh viện Thú y Saigon Pet',
          vet: 'BS. Nguyễn Hoàng Nam',
        ),
        MedicalRecordModel(
          recordId: '${luckyId}_m_2',
          petId: luckyId,
          date: _daysAgo(240),
          diagnosis: 'Viêm tai ngoài nhẹ',
          treatment: 'Vệ sinh rửa ống tai & nhỏ thuốc',
          medicine: 'Thuốc nhỏ tai Otibiovin 10ml',
          clinic: 'Phòng khám Thú y PetCare',
          vet: 'BS. Trần Thu Trang',
        ),
        MedicalRecordModel(
          recordId: '${luckyId}_m_3',
          petId: luckyId,
          date: _daysAgo(180),
          diagnosis: 'Tẩy giun & Cắt móng 1 tuổi',
          treatment: 'Uống viên tẩy giun Endogard',
          medicine: 'Endogard 10',
          clinic: 'Bệnh viện Thú y Saigon Pet',
          vet: 'BS. Nguyễn Hoàng Nam',
        ),
        MedicalRecordModel(
          recordId: '${luckyId}_m_4',
          petId: luckyId,
          date: _daysAgo(45),
          diagnosis: 'Khám định kỳ 6 tháng',
          treatment: 'Kiểm tra tổng thể, siêu âm bụng',
          medicine: 'Men tiêu hóa Probio',
          clinic: 'Phòng khám Thú y PetCare',
          vet: 'BS. Lê Minh Đức',
        ),
      ];
      for (final m in medicals) {
        await _db.collection('medical_records').doc(m.recordId).set(m.toJson());
      }

      // 5. Lịch tiêm phòng
      final vacs = [
        VaccineModel(
          vaccineId: '${luckyId}_v_1',
          petId: luckyId,
          name: 'Vaccine 7 bệnh (Mũi 1)',
          date: _daysAgo(350),
          nextDate: _daysAgo(320),
          status: 'Đã tiêm',
          clinic: 'Saigon Pet',
        ),
        VaccineModel(
          vaccineId: '${luckyId}_v_2',
          petId: luckyId,
          name: 'Vaccine 7 bệnh (Mũi 2)',
          date: _daysAgo(320),
          nextDate: _daysFromNow(5),
          status: VaccineModel.calcStatus(_daysFromNow(5)),
          clinic: 'Saigon Pet',
          note: 'Tiêm nhắc lại hàng năm',
        ),
        VaccineModel(
          vaccineId: '${luckyId}_v_3',
          petId: luckyId,
          name: 'Vaccine Dại hàng năm',
          date: _daysAgo(300),
          nextDate: _daysFromNow(65),
          status: VaccineModel.calcStatus(_daysFromNow(65)),
          clinic: 'Saigon Pet',
        ),
        VaccineModel(
          vaccineId: '${luckyId}_v_4',
          petId: luckyId,
          name: 'Vaccine Phế quản (Bordetella)',
          date: _daysAgo(120),
          nextDate: _daysFromNow(245),
          status: 'Đã tiêm',
          clinic: 'PetCare',
        ),
      ];
      for (final v in vacs) {
        await _db.collection('vaccines').doc(v.vaccineId).set(v.toJson());
      }

      // 6. Nhắc nhở
      final rems = [
        ReminderModel(
          reminderId: '${luckyId}_r_1',
          petId: luckyId,
          petName: 'Lucky',
          title: 'Tẩy giun định kỳ Q3',
          type: 'deworm',
          dateTime: _daysAgo(270),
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
          dateTime: _daysAgo(180),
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
          dateTime: _daysAgo(90),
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
          dateTime: _daysAgo(3),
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
          dateTime: _daysFromNow(5),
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
          dateTime: _daysFromNow(30),
          isRepeat: false,
          isDone: false,
          note: 'Cho uống 1.5 viên Endogard trước bữa ăn',
        ),
      ];
      for (final r in rems) {
        await _db.collection('reminders').doc(r.reminderId).set(r.toJson());
      }
    } catch (e) {
      debugPrint('Seed Firestore notice: $e');
    }

    // Luôn seed cả vào MockDatabase
    await MockDatabase.seedOneYearPet(ownerId);
  }
}
