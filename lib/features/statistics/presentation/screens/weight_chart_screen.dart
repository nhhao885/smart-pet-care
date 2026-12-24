import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../pet_management/domain/entities/pet_entity.dart';
import '../../../health_tracking/presentation/providers/health_provider.dart';

class WeightChartScreen extends ConsumerStatefulWidget {
  final PetEntity pet;
  const WeightChartScreen({super.key, required this.pet});

  @override
  ConsumerState<WeightChartScreen> createState() => _WeightChartScreenState();
}

class _WeightChartScreenState extends ConsumerState<WeightChartScreen> {
  @override
  Widget build(BuildContext context) {
    final weightLogsState = ref.watch(weightLogControllerProvider(widget.pet.petId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Thống kê cân nặng — ${widget.pet.name}',
          style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: weightLogsState.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Center(child: Text('Lỗi: $e')),
        data: (logs) {
          if (logs.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bar_chart_rounded, size: 64, color: AppColors.primary.withValues(alpha: 0.4)),
                  const SizedBox(height: 16),
                  const Text(
                    'Chưa có dữ liệu thống kê',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  const Text('Vui lòng thêm cân nặng ở phần Sức khỏe.', style: TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            );
          }

          // Chuẩn bị dữ liệu cho biểu đồ fl_chart (theo thứ tự thời gian tăng dần)
          final sortedLogs = listSortedByDate(logs);
          final spots = <FlSpot>[];
          for (int i = 0; i < sortedLogs.length; i++) {
            spots.add(FlSpot(i.toDouble(), sortedLogs[i].weight));
          }

          final double minWeight = logs.map((l) => l.weight).reduce((a, b) => a < b ? a : b);
          final double maxWeight = logs.map((l) => l.weight).reduce((a, b) => a > b ? a : b);
          final double yMin = (minWeight - 1).clamp(0, double.infinity);
          final double yMax = maxWeight + 1;

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Thẻ thông tin nhanh
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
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
                const Text(
                  'Biểu đồ xu hướng',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 16),
                // Biểu đồ
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 20, 20, 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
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
                                  // Hiển thị ngày/tháng cho các điểm chính để không bị đè chữ
                                  if (sortedLogs.length <= 5 || index % (sortedLogs.length ~/ 3 + 1) == 0 || index == sortedLogs.length - 1) {
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 8.0),
                                      child: Text(
                                        DateFormat('dd/MM').format(sortedLogs[index].date),
                                        style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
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
                                  style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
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
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  List listSortedByDate(List logs) {
    final list = [...logs];
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  Widget _buildQuickStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color),
        ),
      ],
    );
  }
}
