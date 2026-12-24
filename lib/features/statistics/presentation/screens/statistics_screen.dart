import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../pet_management/presentation/providers/pet_provider.dart';
import '../../../health_tracking/presentation/providers/health_provider.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/shimmer_loading.dart';

class StatisticsScreen extends ConsumerStatefulWidget {
  const StatisticsScreen({super.key});

  @override
  ConsumerState<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends ConsumerState<StatisticsScreen> {
  String? _selectedPetId;

  @override
  Widget build(BuildContext context) {
    final petsState = ref.watch(petControllerProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Thống kê sức khỏe',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: petsState.when(
        loading: () => const ListShimmerPlaceholder(),
        error: (e, _) => Center(child: Text('Lỗi: $e')),
        data: (pets) {
          if (pets.isEmpty) {
            return const EmptyState(
              icon: '📊',
              title: 'Chưa có thú cưng nào',
              subtitle: 'Thêm bé đầu tiên để theo dõi số liệu thống kê nhé!',
            );
          }

          // Chọn pet đầu tiên nếu chưa chọn
          if (_selectedPetId == null || !pets.any((p) => p.petId == _selectedPetId)) {
            _selectedPetId = pets.first.petId;
          }

          final selectedPet = pets.firstWhere((p) => p.petId == _selectedPetId);
          final weightLogsState = ref.watch(weightLogControllerProvider(_selectedPetId!));

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Bộ chọn thú cưng (horizontal list)
                const Text(
                  'Chọn thú cưng:',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 50,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: pets.length,
                    itemBuilder: (context, index) {
                      final pet = pets[index];
                      final isSelected = pet.petId == _selectedPetId;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ChoiceChip(
                          avatar: pet.avatar != null
                              ? CircleAvatar(backgroundImage: NetworkImage(pet.avatar!))
                              : CircleAvatar(
                                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                                  child: Text(pet.name.substring(0, 1), style: const TextStyle(color: AppColors.primary)),
                                ),
                          label: Text(pet.name),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() {
                                _selectedPetId = pet.petId;
                              });
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),

                // Biểu đồ
                Expanded(
                  child: weightLogsState.when(
                    loading: () => const ShimmerLoading.rectangular(height: 250),
                    error: (e, _) => Center(child: Text('Lỗi tải dữ liệu: $e')),
                    data: (logs) {
                      if (logs.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.bar_chart_rounded, size: 64, color: AppColors.primary.withValues(alpha: 0.4)),
                              const SizedBox(height: 16),
                              const Text(
                                'Chưa có dữ liệu cân nặng',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Vui lòng thêm nhật ký cân nặng trong chi tiết pet.',
                                style: TextStyle(color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        );
                      }

                      // Sắp xếp logs theo ngày tăng dần
                      final sortedLogs = [...logs]..sort((a, b) => a.date.compareTo(b.date));
                      final spots = <FlSpot>[];
                      for (int i = 0; i < sortedLogs.length; i++) {
                        spots.add(FlSpot(i.toDouble(), sortedLogs[i].weight));
                      }

                      final double minWeight = logs.map((l) => l.weight).reduce((a, b) => a < b ? a : b);
                      final double maxWeight = logs.map((l) => l.weight).reduce((a, b) => a > b ? a : b);
                      final double yMin = (minWeight - 1).clamp(0, double.infinity);
                      final double yMax = maxWeight + 1;

                      final isDark = Theme.of(context).brightness == Brightness.dark;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Thẻ chỉ số nhanh
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.surfaceDark : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                )
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildQuickStat('Hiện tại', '${logs.first.weight} kg', AppColors.primary),
                                _buildQuickStat('Nhỏ nhất', '$minWeight kg', AppColors.accent),
                                _buildQuickStat('Lớn nhất', '$maxWeight kg', AppColors.error),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'Xu hướng cân nặng — ${selectedPet.name}',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 16),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(10, 20, 20, 10),
                              decoration: BoxDecoration(
                                color: isDark ? AppColors.surfaceDark : Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 10,
                                  )
                                ],
                              ),
                              child: LineChart(
                                LineChartData(
                                  gridData: const FlGridData(show: true, drawVerticalLine: false),
                                  titlesData: FlTitlesData(
                                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        getTitlesWidget: (value, meta) {
                                          final index = value.toInt();
                                          if (index >= 0 && index < sortedLogs.length) {
                                            if (sortedLogs.length <= 5 || index % (sortedLogs.length ~/ 3 + 1) == 0 || index == sortedLogs.length - 1) {
                                              return Padding(
                                                padding: const EdgeInsets.only(top: 8.0),
                                                child: Text(
                                                  DateFormat('dd/MM').format(sortedLogs[index].date),
                                                  style: TextStyle(fontSize: 10, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary),
                                                ),
                                              );
                                            }
                                          }
                                          return const SizedBox.shrink();
                                        },
                                      ),
                                    ),
                                    leftTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        reservedSize: 35,
                                        getTitlesWidget: (value, meta) {
                                          return Text(
                                            value.toStringAsFixed(1),
                                            style: TextStyle(fontSize: 10, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                  borderData: FlBorderData(show: false),
                                  minX: 0,
                                  maxX: sortedLogs.length > 1 ? (sortedLogs.length - 1).toDouble() : 1.0,
                                  minY: yMin,
                                  maxY: yMax,
                                  lineBarsData: [
                                    LineChartBarData(
                                      spots: spots,
                                      isCurved: true,
                                      gradient: const LinearGradient(
                                        colors: [AppColors.primary, AppColors.accent],
                                      ),
                                      barWidth: 4,
                                      isStrokeCapRound: true,
                                      dotData: const FlDotData(show: true),
                                      belowBarData: BarAreaData(
                                        show: true,
                                        gradient: LinearGradient(
                                          colors: [
                                            AppColors.primary.withValues(alpha: 0.25),
                                            AppColors.accent.withValues(alpha: 0.01),
                                          ],
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildQuickStat(String label, String value, Color color) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color),
        ),
      ],
    );
  }
}
