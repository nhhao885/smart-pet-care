import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../pet_management/domain/entities/pet_entity.dart';
import '../providers/health_provider.dart';
import '../screens/weight_log_screen.dart';
import '../screens/health_log_screen.dart';
import '../screens/medical_record_screen.dart';
import '../../../vaccine/presentation/providers/vaccine_provider.dart';
import '../../../statistics/presentation/screens/weight_chart_screen.dart';

/// Màn hình tổng hợp sức khỏe thú cưng — hub điều hướng
class HealthTrackingScreen extends ConsumerStatefulWidget {
  final PetEntity pet;
  final bool hideAppBar;
  const HealthTrackingScreen({super.key, required this.pet, this.hideAppBar = false});

  @override
  ConsumerState<HealthTrackingScreen> createState() => _HealthTrackingScreenState();
}

class _HealthTrackingScreenState extends ConsumerState<HealthTrackingScreen> {
  @override
  Widget build(BuildContext context) {
    final weightLogs = ref.watch(weightLogControllerProvider(widget.pet.petId));
    final healthLogs = ref.watch(healthLogControllerProvider(widget.pet.petId));
    final medicalRecords = ref.watch(medicalRecordControllerProvider(widget.pet.petId));
    final vaccines = ref.watch(vaccineControllerProvider(widget.pet.petId));

    // Tính Health Score
    final score = _calcHealthScore(
      weightLogs.value ?? [],
      healthLogs.value ?? [],
      vaccines.value ?? [],
      medicalRecords.value ?? [],
    );

    if (widget.hideAppBar) {
      return SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('Theo dõi'),
              const SizedBox(height: 12),
              Row(
                children: [
                  _categoryCard(
                    context,
                    icon: Icons.monitor_weight_rounded,
                    title: 'Cân nặng',
                    subtitle: weightLogs.when(
                      data: (l) => l.isEmpty ? 'Chưa có dữ liệu' : '${l.first.weight} kg lần cuối',
                      loading: () => 'Đang tải...',
                      error: (e, _) => 'Lỗi',
                    ),
                    color: AppColors.accent,
                    onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => WeightLogScreen(pet: widget.pet))),
                  ),
                  const SizedBox(width: 12),
                  _categoryCard(
                    context,
                    icon: Icons.favorite_rounded,
                    title: 'Nhật ký SC',
                    subtitle: healthLogs.when(
                      data: (l) => l.isEmpty ? 'Chưa có dữ liệu' : l.first.status,
                      loading: () => 'Đang tải...',
                      error: (e, _) => 'Lỗi',
                    ),
                    color: AppColors.error,
                    onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => HealthLogScreen(pet: widget.pet))),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _categoryCard(
                context,
                icon: Icons.local_hospital_rounded,
                title: 'Hồ sơ khám bệnh',
                subtitle: medicalRecords.when(
                  data: (r) => r.isEmpty ? 'Chưa có hồ sơ' : '${r.length} lần khám',
                  loading: () => 'Đang tải...',
                  error: (e, _) => 'Lỗi',
                ),
                color: AppColors.primary,
                isWide: true,
                onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => MedicalRecordScreen(pet: widget.pet))),
              ),
              const SizedBox(height: 24),

              // ── Recent weight chart preview ─────────────────────────
              if (weightLogs.value?.isNotEmpty == true) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _sectionTitle('Cân nặng gần đây'),
                    TextButton.icon(
                      onPressed: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => WeightChartScreen(pet: widget.pet))),
                      icon: const Icon(Icons.bar_chart_rounded, size: 18, color: AppColors.primary),
                      label: const Text(
                        'Xem biểu đồ',
                        style: TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _recentWeightPreview(weightLogs.value!),
                const SizedBox(height: 24),
              ],

              // ── Recent health logs ──────────────────────────────────
              if (healthLogs.value?.isNotEmpty == true) ...[
                _sectionTitle('Nhật ký sức khỏe gần đây'),
                const SizedBox(height: 12),
                ...((healthLogs.value ?? []).take(3).map((log) => _healthLogItem(log))),
                const SizedBox(height: 24),
              ],
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          // ── AppBar ──────────────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: AppColors.secondary,
            leading: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(color: Colors.black26, shape: BoxShape.circle),
                child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16),
              ),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF55EFC4), Color(0xFF00B894)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        const Text('Sức khỏe', style: TextStyle(fontSize: 14, color: Colors.white70)),
                        Text(
                          widget.pet.name,
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                        const SizedBox(height: 12),
                        // Health Score bar
                        Row(
                          children: [
                            Text(
                              'Health Score: $score/100',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: score / 100,
                                  backgroundColor: Colors.white30,
                                  color: _scoreColor(score),
                                  minHeight: 8,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Category cards ─────────────────────────────────────────
                  _sectionTitle('Theo dõi'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _categoryCard(
                        context,
                        icon: Icons.monitor_weight_rounded,
                        title: 'Cân nặng',
                        subtitle: weightLogs.when(
                          data: (l) => l.isEmpty ? 'Chưa có dữ liệu' : '${l.first.weight} kg lần cuối',
                          loading: () => 'Đang tải...',
                          error: (e, _) => 'Lỗi',
                        ),
                        color: AppColors.accent,
                        onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => WeightLogScreen(pet: widget.pet))),
                      ),
                      const SizedBox(width: 12),
                      _categoryCard(
                        context,
                        icon: Icons.favorite_rounded,
                        title: 'Nhật ký SC',
                        subtitle: healthLogs.when(
                          data: (l) => l.isEmpty ? 'Chưa có dữ liệu' : l.first.status,
                          loading: () => 'Đang tải...',
                          error: (e, _) => 'Lỗi',
                        ),
                        color: AppColors.error,
                        onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => HealthLogScreen(pet: widget.pet))),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _categoryCard(
                    context,
                    icon: Icons.local_hospital_rounded,
                    title: 'Hồ sơ khám bệnh',
                    subtitle: medicalRecords.when(
                      data: (r) => r.isEmpty ? 'Chưa có hồ sơ' : '${r.length} lần khám',
                      loading: () => 'Đang tải...',
                      error: (e, _) => 'Lỗi',
                    ),
                    color: AppColors.primary,
                    isWide: true,
                    onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => MedicalRecordScreen(pet: widget.pet))),
                  ),
                  const SizedBox(height: 24),

                  // ── Recent weight chart preview ─────────────────────────
                  if (weightLogs.value?.isNotEmpty == true) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _sectionTitle('Cân nặng gần đây'),
                        TextButton.icon(
                          onPressed: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => WeightChartScreen(pet: widget.pet))),
                          icon: const Icon(Icons.bar_chart_rounded, size: 18, color: AppColors.primary),
                          label: const Text(
                            'Xem biểu đồ',
                            style: TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _recentWeightPreview(weightLogs.value!),
                    const SizedBox(height: 24),
                  ],

                  // ── Recent health logs ──────────────────────────────────
                  if (healthLogs.value?.isNotEmpty == true) ...[
                    _sectionTitle('Nhật ký sức khỏe gần đây'),
                    const SizedBox(height: 12),
                    ...((healthLogs.value ?? []).take(3).map((log) => _healthLogItem(log))),
                    const SizedBox(height: 24),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(
    title,
    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
  );

  Widget _categoryCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    bool isWide = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textPrimary)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('Xem thêm', style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
                Icon(Icons.arrow_forward_ios_rounded, size: 10, color: color),
              ],
            ),
          ],
        ),
      ),
    );
    return isWide ? card : Expanded(child: card);
  }

  Widget _recentWeightPreview(List weightLogs) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(
        children: weightLogs.take(4).map<Widget>((log) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.1), shape: BoxShape.circle),
                  child: const Icon(Icons.monitor_weight_rounded, size: 18, color: AppColors.accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    DateFormat('dd/MM/yyyy').format(log.date),
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ),
                Text(
                  '${log.weight} kg',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _healthLogItem(dynamic log) {
    final statusColor = log.status == 'Tốt' ? AppColors.success : log.status == 'Bình thường' ? AppColors.warning : AppColors.error;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
            child: Text(log.status, style: TextStyle(color: statusColor, fontWeight: FontWeight.w600, fontSize: 12)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(log.note, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
          Text(DateFormat('dd/MM').format(log.date), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  int _calcHealthScore(List weightLogs, List healthLogs, List vaccines, List medicalRecords) {
    int score = 0;
    final now = DateTime.now();

    final hasWeightIn7Days = weightLogs.any((l) => now.difference(l.date).inDays <= 7);
    if (hasWeightIn7Days) score += 20;

    final hasHealthLogIn30Days = healthLogs.any((l) => now.difference(l.date).inDays <= 30);
    if (hasHealthLogIn30Days) score += 20;

    final hasOverdueVaccine = vaccines.any((v) => v.nextDate != null && v.nextDate!.isBefore(now));
    if (!hasOverdueVaccine) score += 30;

    final hasMedicalIn6Months = medicalRecords.any((r) => now.difference(r.date).inDays <= 180);
    if (hasMedicalIn6Months) score += 30;

    return score;
  }

  Color _scoreColor(int score) {
    if (score >= 80) return AppColors.success;
    if (score >= 60) return AppColors.warning;
    return AppColors.error;
  }
}
