import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../pet_management/domain/entities/pet_entity.dart';
import '../../../pet_management/presentation/providers/pet_provider.dart';
import 'qr_pet_viewer_screen.dart';

class QrProfileScreen extends ConsumerStatefulWidget {
  const QrProfileScreen({super.key});

  @override
  ConsumerState<QrProfileScreen> createState() => _QrProfileScreenState();
}

class _QrProfileScreenState extends ConsumerState<QrProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _selectedPetId;
  final MobileScannerController _scannerController = MobileScannerController();
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  String _calculateAge(DateTime birthDate) {
    final now = DateTime.now();
    int years = now.year - birthDate.year;
    int months = now.month - birthDate.month;
    if (now.day < birthDate.day) {
      months--;
    }
    if (months < 0) {
      years--;
      months += 12;
    }
    if (years > 0) {
      return '$years tuổi${months > 0 ? ' $months th' : ''}';
    } else {
      return '$months tháng';
    }
  }

  @override
  Widget build(BuildContext context) {
    final petsState = ref.watch(petControllerProvider);
    final pets = petsState.value ?? [];

    if (pets.isNotEmpty && _selectedPetId == null) {
      _selectedPetId = pets.first.petId;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Mã QR Thú Cưng', style: TextStyle(fontWeight: FontWeight.w700)),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'Tạo mã QR', icon: Icon(Icons.qr_code_2_rounded)),
            Tab(text: 'Quét mã QR', icon: Icon(Icons.qr_code_scanner_rounded)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        physics: const NeverScrollableScrollPhysics(), // Prevent camera dispose issues on swipe
        children: [
          // ── TẠO MÃ QR ──────────────────────────────────────────────────────
          _buildQrGenerateTab(pets, isDark),

          // ── QUÉT MÃ QR ─────────────────────────────────────────────────────
          _buildQrScanTab(pets),
        ],
      ),
    );
  }

  Widget _buildQrGenerateTab(List<PetEntity> pets, bool isDark) {
    if (pets.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('🐾', style: TextStyle(fontSize: 48)),
            SizedBox(height: 12),
            Text(
              'Chưa có thú cưng để tạo QR',
              style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    PetEntity selectedPet = pets.first;
    for (final p in pets) {
      if (p.petId == _selectedPetId) {
        selectedPet = p;
        break;
      }
    }
    final ageStr = _calculateAge(selectedPet.birthDate);
    final qrData = jsonEncode({
      'petId': selectedPet.petId,
      'name': selectedPet.name,
      'breed': selectedPet.breed,
      'age': ageStr,
      'healthScore': 90,
      'ownerContact': selectedPet.ownerId,
    });

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        children: [
          const Text(
            'Chọn thú cưng để tạo thẻ QR lý lịch',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          // Dropdown chọn thú cưng
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedPetId,
                isExpanded: true,
                items: pets.map<DropdownMenuItem<String>>((p) {
                  return DropdownMenuItem<String>(
                    value: p.petId,
                    child: Text('${p.species == 'Chó' ? '🐕' : '🐈'} ${p.name} (${p.breed})'),
                  );
                }).toList(),
                onChanged: (val) {
                  setState(() => _selectedPetId = val);
                },
              ),
            ),
          ),
          const SizedBox(height: 32),
          // Khung thẻ QR
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                )
              ],
            ),
            child: Column(
              children: [
                Text(
                  selectedPet.name.toUpperCase(),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  selectedPet.breed,
                  style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 24),
                // QR code image
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white, // Luôn giữ nền trắng cho QR để camera quét dễ
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: QrImageView(
                    data: qrData,
                    version: QrVersions.auto,
                    size: 200.0,
                    gapless: false,
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.info_outline_rounded, size: 16, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text(
                        'Quét mã này để xem hồ sơ bệnh án nhanh',
                        style: TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQrScanTab(List<PetEntity> pets) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(16.0),
          child: Text(
            'Hướng camera vào mã QR thú cưng để quét lý lịch',
            style: TextStyle(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ),
        Expanded(
          child: Stack(
            children: [
              MobileScanner(
                controller: _scannerController,
                onDetect: (capture) {
                  final List<Barcode> barcodes = capture.barcodes;
                  for (final barcode in barcodes) {
                    final rawValue = barcode.rawValue;
                    if (rawValue != null && !_isNavigating) {
                      _isNavigating = true;
                      _handleScannedData(rawValue, pets);
                      break;
                    }
                  }
                },
              ),
              // Khung overlay quét QR
              Center(
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.primary, width: 3),
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  void _handleScannedData(String data, List<PetEntity> pets) {
    try {
      final json = jsonDecode(data);
      if (json is Map && json.containsKey('petId')) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => QrPetViewerScreen(
              petId: json['petId'] as String,
              name: json['name'] as String? ?? 'Chưa rõ',
              breed: json['breed'] as String? ?? 'Chưa rõ',
              age: json['age'] as String? ?? 'Chưa rõ',
              healthScore: (json['healthScore'] as num?)?.toInt() ?? 80,
              ownerContact: json['ownerContact'] as String? ?? 'Chưa rõ',
            ),
          ),
        );
      } else {
        _isNavigating = false;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Mã QR không đúng định dạng lý lịch thú cưng')),
        );
      }
    } catch (_) {
      // Nếu không parse được JSON, xem là dạng cũ
      String petId = data;
      if (data.startsWith('pet_care://pet/')) {
        petId = data.replaceFirst('pet_care://pet/', '');
      }
      _handleScannedPetId(petId, pets);
    }
  }

  void _handleScannedPetId(String petId, List<PetEntity> pets) async {
    // Tìm thú cưng trong danh sách local của user hiện tại
    final matchedPet = pets.where((p) => p.petId == petId).toList();

    if (matchedPet.isNotEmpty) {
      final pet = matchedPet.first;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => QrPetViewerScreen(
            petId: pet.petId,
            name: pet.name,
            breed: pet.breed,
            age: _calculateAge(pet.birthDate),
            healthScore: 90,
            ownerContact: pet.ownerId,
          ),
        ),
      );
    } else {
      // Nếu không tìm thấy cục bộ, truy vấn trực tiếp Firestore (hỗ trợ quét hồ sơ công khai)
      final messenger = ScaffoldMessenger.of(context);
      final result = await ref.read(petRepositoryProvider).getPet(petId);

      if (!mounted) return;
      _isNavigating = false;

      result.fold(
        (failure) {
          messenger.showSnackBar(
            SnackBar(
              content: Text('❌ Lỗi tải dữ liệu: ${failure.message}'),
              backgroundColor: AppColors.error,
            ),
          );
        },
        (scannedPet) {
          if (scannedPet != null) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => QrPetViewerScreen(
                  petId: scannedPet.petId,
                  name: scannedPet.name,
                  breed: scannedPet.breed,
                  age: _calculateAge(scannedPet.birthDate),
                  healthScore: 90,
                  ownerContact: scannedPet.ownerId,
                ),
              ),
            );
          } else {
            messenger.showSnackBar(
              const SnackBar(
                content: Text('❌ Không tìm thấy thông tin thú cưng này trên hệ thống'),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
      );
    }
  }
}
