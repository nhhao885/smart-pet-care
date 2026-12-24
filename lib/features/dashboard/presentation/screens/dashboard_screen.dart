import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../pet_management/presentation/providers/pet_provider.dart';
import '../../../pet_management/domain/entities/pet_entity.dart';
import '../../../pet_management/presentation/screens/add_pet_screen.dart';
import '../../../pet_management/presentation/screens/pet_detail_screen.dart';
import '../../../reminder/presentation/providers/reminder_provider.dart';
import '../../../health_tracking/presentation/providers/health_provider.dart';
import '../../../vaccine/presentation/providers/vaccine_provider.dart';
import '../../../ai_recommendation/presentation/screens/ai_recommendation_screen.dart';
import '../../../qr_profile/presentation/screens/qr_profile_screen.dart';
import '../../../../main.dart';
import '../../../../main_screen.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/shimmer_loading.dart';

class SelectedPetIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void update(String? id) => state = id;
}
final selectedPetIdProvider = NotifierProvider<SelectedPetIdNotifier, String?>(SelectedPetIdNotifier.new);

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  static const String txtTotalPets = 'Thú cưng';
  static const String txtReminders = 'Nhắc nhở';

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final petsState = ref.watch(petControllerProvider);
    final allReminders = ref.watch(reminderControllerProvider).value ?? [];
    final userName = authState.value?.name.split(' ').last ?? 'bạn';

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // Header gradient và Thông tin người dùng
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: isDark
                      ? const LinearGradient(
                          colors: [Color(0xFF1E272C), Color(0xFF1A1A2E)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        )
                      : const LinearGradient(
                          colors: [Color(0xFFFFF8F0), Color(0xFFFFEAA7)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _greeting(),
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              'Xin chào, $userName! 👋',
                              style: GoogleFonts.nunito(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        // QR Profile & Dark Mode Toggle
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Mã QR thú cưng',
                              icon: Icon(
                                Icons.qr_code_scanner_rounded,
                                color: isDark ? AppColors.primary : AppColors.textSecondary,
                              ),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const QrProfileScreen()),
                                );
                              },
                            ),
                            IconButton(
                              tooltip: 'Đổi giao diện Sáng/Tối',
                              icon: Icon(
                                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                                color: isDark ? AppColors.primary : AppColors.textSecondary,
                              ),
                              onPressed: () {
                                ref.read(themeModeProvider.notifier).toggle();
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Quick Stats Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildHeaderQuickStat('🐾', petsState.value?.length.toString() ?? '0', txtTotalPets, isDark),
                        _buildHeaderQuickStat('🔔', allReminders.where((r) => !r.isDone).length.toString(), txtReminders, isDark),
                        _buildHeaderQuickStat('📅', DateFormat('dd/MM').format(DateTime.now()), 'Hôm nay', isDark),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // ── BODY ──────────────────────────────────────────────────────
            petsState.when(
              loading: () => const SliverFillRemaining(
                child: ListShimmerPlaceholder(),
              ),
              error: (e, _) => SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Center(child: Text('Lỗi: $e')),
                ),
              ),
              data: (pets) {
                if (pets.isEmpty) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: EmptyState(
                        icon: '🐾',
                        title: 'Chưa có thú cưng nào',
                        subtitle: 'Hãy thêm bé thú cưng đầu tiên của bạn ngay!',
                        actionLabel: 'Thêm bé cưng',
                        onActionPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AddPetScreen()),
                        ),
                      ),
                    ),
                  );
                }

                // Cập nhật selectedPetId nếu cần
                final selectedPetId = ref.watch(selectedPetIdProvider);
                PetEntity selectedPet;
                if (selectedPetId != null && pets.any((p) => p.petId == selectedPetId)) {
                  selectedPet = pets.firstWhere((p) => p.petId == selectedPetId);
                } else {
                  selectedPet = pets.first;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      ref.read(selectedPetIdProvider.notifier).update(selectedPet.petId);
                    }
                  });
                }

                return SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // Cảnh báo vaccine quá hạn (quét trên tất cả pets)
                      _buildVaccineWarningBanner(pets),
                      const SizedBox(height: 12),

                      // Widget 1: Pet Carousel
                      _buildSectionHeader('Bé cưng của bạn', () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AddPetScreen()),
                        );
                      }),
                      const SizedBox(height: 10),
                      _buildPetCarousel(pets, selectedPetId ?? selectedPet.petId),
                      const SizedBox(height: 24),

                      // Widget 2: Health Score Card
                      _buildHealthScoreCard(selectedPet),
                      const SizedBox(height: 20),

                      // Widget 3: Upcoming Reminders
                      _buildSectionHeader('Lịch nhắc tiếp theo', () {
                        ref.read(currentTabProvider.notifier).setTab(2); // Đi tới tab nhắc nhở
                      }),
                      const SizedBox(height: 10),
                      _buildUpcomingRemindersWidget(selectedPet.petId),
                      const SizedBox(height: 24),

                      // Widget 4: Vaccine Status
                      _buildSectionHeader('Tình trạng tiêm phòng', null),
                      const SizedBox(height: 10),
                      _buildVaccineStatusWidget(selectedPet.petId),
                      const SizedBox(height: 24),

                      // Widget 5: AI Tip of the Day
                      _buildSectionHeader('AI Gợi ý cho bạn', null),
                      const SizedBox(height: 10),
                      _buildAiTipOfTheDayWidget(selectedPet),
                      const SizedBox(height: 32),
                    ]),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ── Header Quick Stat ──
  Widget _buildHeaderQuickStat(String emoji, String value, String label, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // ── Section Header ──
  Widget _buildSectionHeader(String title, VoidCallback? onAdd) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        if (onAdd != null)
          TextButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_circle_outline, size: 16),
            label: const Text('Thêm', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
      ],
    );
  }

  // ── Widget 1: Pet Circle Selector + Selected Pet Card ──
  Widget _buildPetCarousel(List<PetEntity> pets, String selectedPetId) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Tìm thú cưng được chọn (mặc định là bé đầu tiên)
    PetEntity selectedPet = pets.first;
    for (final p in pets) {
      if (p.petId == selectedPetId) {
        selectedPet = p;
        break;
      }
    }
    final selectedAgeStr = _calculateAge(selectedPet.birthDate);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Thanh chọn thú cưng hình tròn (Instagram style)
        SizedBox(
          height: 95,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: pets.length + 1, // +1 cho nút "Thêm mới"
            itemBuilder: (context, index) {
              if (index == pets.length) {
                // Nút thêm mới cún/mèo dạng tròn ở cuối danh sách
                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AddPetScreen()),
                    );
                  },
                  child: Container(
                    width: 76,
                    margin: const EdgeInsets.only(right: 8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark ? Colors.white30 : Colors.grey.shade300,
                              width: 1.5,
                            ),
                          ),
                          child: Icon(
                            Icons.add_rounded,
                            color: isDark ? Colors.grey.shade400 : AppColors.textSecondary,
                            size: 24,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Thêm mới',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark ? Colors.grey.shade400 : AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final pet = pets[index];
              final isSelected = pet.petId == selectedPetId;

              return GestureDetector(
                onTap: () {
                  ref.read(selectedPetIdProvider.notifier).update(pet.petId);
                },
                onDoubleTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => PetDetailScreen(pet: pet)),
                  );
                },
                child: Container(
                  width: 76,
                  margin: const EdgeInsets.only(right: 8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Vòng tròn avatar (sáng viền khi chọn)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 56,
                        height: 56,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? AppColors.primary : Colors.transparent,
                            width: 2.5,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(alpha: 0.25),
                                    blurRadius: 8,
                                    spreadRadius: 1,
                                  )
                                ]
                              : [],
                        ),
                        child: CircleAvatar(
                          backgroundColor: isSelected
                              ? AppColors.primary.withValues(alpha: 0.15)
                              : (isDark ? Colors.white10 : Colors.grey.shade100),
                          backgroundImage: pet.avatar != null && pet.avatar!.isNotEmpty
                              ? NetworkImage(pet.avatar!)
                              : null,
                          child: pet.avatar == null || pet.avatar!.isEmpty
                              ? Text(
                                  pet.species == 'Chó' ? '🐶' : '🐱',
                                  style: const TextStyle(fontSize: 22),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        pet.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                          color: isSelected
                              ? AppColors.primary
                              : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        
        // 2. Thẻ hồ sơ chi tiết thú cưng được chọn
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => PetDetailScreen(pet: selectedPet)),
            );
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                // Biểu tượng động vật lớn
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      selectedPet.species == 'Chó' ? '🐕' : '🐈',
                      style: const TextStyle(fontSize: 32),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // Chi tiết nội dung giống, giới tính, cân nặng, tuổi
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            selectedPet.name,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: (selectedPet.gender == 'Đực' ? Colors.blue : Colors.pink).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              selectedPet.gender,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: selectedPet.gender == 'Đực' ? Colors.blue : Colors.pink,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        selectedPet.breed,
                        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.cake_outlined, size: 13, color: Colors.grey.shade500),
                          const SizedBox(width: 4),
                          Text(selectedAgeStr, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          const SizedBox(width: 12),
                          Icon(Icons.scale_outlined, size: 13, color: Colors.grey.shade500),
                          const SizedBox(width: 4),
                          Text('${selectedPet.weight} kg', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: Colors.grey.shade400,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Widget 2: Health Score Card ──
  Widget _buildHealthScoreCard(PetEntity pet) {
    final weightLogs = ref.watch(weightLogControllerProvider(pet.petId)).value ?? [];
    final healthLogs = ref.watch(healthLogControllerProvider(pet.petId)).value ?? [];
    final vaccines = ref.watch(vaccineControllerProvider(pet.petId)).value ?? [];
    final medicalRecords = ref.watch(medicalRecordControllerProvider(pet.petId)).value ?? [];

    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Tính điểm sức khỏe
    int score = 0;
    final now = DateTime.now();

    // 1. Cân nặng trong 7 ngày gần nhất (+20)
    final hasWeightIn7Days = weightLogs.any((l) => now.difference(l.date).inDays <= 7);
    if (hasWeightIn7Days) score += 20;

    // 2. Health log trong 30 ngày (+20)
    final hasHealthLogIn30Days = healthLogs.any((l) => now.difference(l.date).inDays <= 30);
    if (hasHealthLogIn30Days) score += 20;

    // 3. Vaccine không quá hạn (+30)
    final hasOverdueVaccine = vaccines.any((v) => v.nextDate != null && v.nextDate!.isBefore(now));
    if (!hasOverdueVaccine) score += 30;

    // 4. Có lịch khám trong 6 tháng (+30)
    final hasMedicalIn6Months = medicalRecords.any((r) => now.difference(r.date).inDays <= 180);
    if (hasMedicalIn6Months) score += 30;

    // Xác định màu sắc theo điểm
    Color scoreColor;
    String scoreStatus;
    if (score < 50) {
      scoreColor = AppColors.error;
      scoreStatus = 'Cần lưu ý! ⚠️';
    } else if (score < 80) {
      scoreColor = AppColors.warning;
      scoreStatus = 'Khá ổn định 🙂';
    } else {
      scoreColor = AppColors.success;
      scoreStatus = 'Rất khỏe mạnh! 🎉';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Circular Progress Indicator
          SizedBox(
            width: 84,
            height: 84,
            child: Stack(
              children: [
                Center(
                  child: SizedBox(
                    width: 80,
                    height: 80,
                    child: CircularProgressIndicator(
                      value: score / 100,
                      strokeWidth: 8,
                      backgroundColor: scoreColor.withValues(alpha: 0.15),
                      valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
                    ),
                  ),
                ),
                Center(
                  child: Text(
                    '$score',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: scoreColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          // Mô tả điểm
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Chỉ số sức khỏe (Health Score)',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tình trạng: $scoreStatus',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: scoreColor),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Điểm số được tính tự động dựa trên nhật ký cân nặng, sức khỏe, lịch tiêm phòng và khám định kỳ.',
                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Widget 3: Upcoming Reminders ──
  Widget _buildUpcomingRemindersWidget(String petId) {
    final allReminders = ref.watch(reminderControllerProvider).value ?? [];
    final petReminders = allReminders.where((r) => r.petId == petId && !r.isDone).toList();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (petReminders.isEmpty) {
      return Container(
        height: 70,
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
          child: Text('Không có lịch nhắc nào sắp tới', style: TextStyle(color: AppColors.textSecondary)),
        ),
      );
    }

    // Lấy tối đa 3 nhắc nhở gần nhất
    final listToShow = petReminders.take(3).toList();

    return Column(
      children: listToShow.map((r) {
        final timeDiff = r.dateTime.difference(DateTime.now());
        String timeLeftStr = '';
        bool isOverdue = timeDiff.isNegative;
        if (isOverdue) {
          timeLeftStr = 'Quá hạn ${timeDiff.abs().inDays} ngày';
        } else {
          if (timeDiff.inDays > 0) {
            timeLeftStr = 'Còn ${timeDiff.inDays} ngày';
          } else {
            timeLeftStr = 'Còn ${timeDiff.inHours} giờ';
          }
        }

        IconData typeIcon = Icons.notifications_rounded;
        if (r.type == 'Thuốc') typeIcon = Icons.medication_rounded;
        if (r.type == 'Khám định kỳ') typeIcon = Icons.local_hospital_rounded;
        if (r.type == 'Tắm') typeIcon = Icons.bathtub_rounded;
        if (r.type == 'Cắt móng') typeIcon = Icons.content_cut_rounded;
        if (r.type == 'Vaccine') typeIcon = Icons.vaccines_rounded;

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          elevation: 1,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                // Icon loại
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(typeIcon, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 14),
                // Chi tiết nhắc lịch
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(
                            DateFormat('HH:mm dd/MM').format(r.dateTime),
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            timeLeftStr,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: isOverdue ? AppColors.error : AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Nút Done
                IconButton(
                  icon: const Icon(Icons.check_circle_outline_rounded, color: AppColors.success),
                  onPressed: () async {
                    await ref.read(reminderControllerProvider.notifier).toggleDone(r.reminderId, true);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Đã đánh dấu hoàn thành nhắc nhở!')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // ── Widget 4: Vaccine Status ──
  Widget _buildVaccineStatusWidget(String petId) {
    final vaccines = ref.watch(vaccineControllerProvider(petId)).value ?? [];
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (vaccines.isEmpty) {
      return Container(
        height: 70,
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
          child: Text('Chưa có lịch sử tiêm vaccine', style: TextStyle(color: AppColors.textSecondary)),
        ),
      );
    }

    final now = DateTime.now();
    int countCompleted = 0;
    int countUpcoming = 0;
    int countOverdue = 0;

    for (final v in vaccines) {
      if (v.nextDate == null) {
        countCompleted++;
      } else {
        if (v.nextDate!.isBefore(now)) {
          countOverdue++;
        } else if (v.nextDate!.difference(now).inDays <= 30) {
          countUpcoming++;
        } else {
          countCompleted++;
        }
      }
    }

    final hasOverdue = countOverdue > 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: hasOverdue ? Border.all(color: AppColors.error.withValues(alpha: 0.5), width: 1.5) : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Tình trạng vaccine', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
              if (hasOverdue)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
                  child: const Text(
                    'QUÁ HẠN TIÊM ⚠️',
                    style: TextStyle(fontSize: 10, color: AppColors.error, fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          // Chip list đếm số lượng vaccine
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildVaccineChip('Đã tiêm', countCompleted, AppColors.success),
              _buildVaccineChip('Sắp đến hạn', countUpcoming, AppColors.warning),
              _buildVaccineChip('Quá hạn', countOverdue, AppColors.error),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVaccineChip(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            '$label: $count',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  // ── Widget 5: AI Tip of the Day ──
  Widget _buildAiTipOfTheDayWidget(PetEntity pet) {
    final healthLogs = ref.watch(healthLogControllerProvider(pet.petId)).value ?? [];
    final weightLogs = ref.watch(weightLogControllerProvider(pet.petId)).value ?? [];
    final reminders = ref.watch(reminderControllerProvider).value ?? [];

    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Logic sinh AI tip dựa trên rule-based
    String tip = 'Hãy cho ${pet.name} đi dạo ít nhất 15 phút mỗi ngày để nâng cao sức đề kháng nhé!';

    // Rule 1: Bệnh liên tục
    if (healthLogs.length >= 3) {
      bool isSick3Days = true;
      for (int i = 0; i < 3; i++) {
        if (healthLogs[i].status != 'sick' && healthLogs[i].status != 'Ốm' && healthLogs[i].status != 'Mệt') {
          isSick3Days = false;
        }
      }
      if (isSick3Days) {
        tip = '${pet.name} có dấu hiệu bệnh kéo dài trong 3 ngày qua. Bạn nên đưa bé đi khám thú y sớm.';
      }
    }

    // Rule 2: Cân nặng tăng bất thường (>15% trong tháng qua)
    if (weightLogs.length >= 2) {
      final latest = weightLogs[0];
      final monthAgoLogs = weightLogs.where((l) => latest.date.difference(l.date).inDays <= 30 && latest.date.difference(l.date).inDays > 0).toList();
      if (monthAgoLogs.isNotEmpty) {
        final oldestInMonth = monthAgoLogs.last;
        final pctDiff = ((latest.weight - oldestInMonth.weight) / oldestInMonth.weight) * 100;
        if (pctDiff > 15) {
          tip = 'Cân nặng của ${pet.name} tăng bất thường (>15% so với tháng trước). Bạn hãy xem lại chế độ ăn.';
        }
      }
    }

    // Rule 3: Bath reminder trễ hạn > 14 ngày
    final bathReminders = reminders.where((r) => r.petId == pet.petId && r.type == 'Tắm' && !r.isDone).toList();
    if (bathReminders.isNotEmpty) {
      final now = DateTime.now();
      final overdueBath = bathReminders.any((r) => now.difference(r.dateTime).inDays > 14);
      if (overdueBath) {
        tip = 'Đã lâu bạn chưa tắm cho ${pet.name}. Hãy sắp xếp thời gian tắm sấy để bé thơm tho sạch sẽ nhé!';
      }
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AiRecommendationScreen()),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : const Color(0xFFF0F3FF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.accent.withValues(alpha: 0.3), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.lightbulb_outline_rounded, color: AppColors.accent, size: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                tip,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, height: 1.5),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded, color: AppColors.accent),
          ],
        ),
      ),
    );
  }

  // ── Vaccine Warning Banner ──
  Widget _buildVaccineWarningBanner(List<PetEntity> pets) {
    final now = DateTime.now();
    bool hasUrgentVaccine = false;
    String warningMessage = '';

    for (final pet in pets) {
      final vaccines = ref.watch(vaccineControllerProvider(pet.petId)).value ?? [];
      for (final v in vaccines) {
        if (v.nextDate != null) {
          final diffDays = v.nextDate!.difference(now).inDays;
          if (diffDays <= 7) {
            hasUrgentVaccine = true;
            warningMessage = 'Cảnh báo: Có vaccine của thú cưng sắp đến hạn hoặc quá hạn!';
            break;
          }
        }
      }
      if (hasUrgentVaccine) break;
    }

    if (!hasUrgentVaccine) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.error),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              warningMessage,
              style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  // ── Tính tuổi tự động từ birthDate ──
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

  // ── Lấy lời chào theo thời gian ──
  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return '☀️ Chúc buổi sáng tốt lành!';
    if (h < 18) return '🌤️ Chúc buổi chiều vui vẻ!';
    return '🌙 Chúc buổi tối an lành!';
  }
}
