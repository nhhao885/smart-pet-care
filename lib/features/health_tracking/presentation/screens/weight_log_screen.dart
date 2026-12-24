import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../pet_management/domain/entities/pet_entity.dart';
import '../providers/health_provider.dart';

/// Màn hình theo dõi cân nặng thú cưng
class WeightLogScreen extends ConsumerStatefulWidget {
  final PetEntity pet;
  const WeightLogScreen({super.key, required this.pet});

  @override
  ConsumerState<WeightLogScreen> createState() => _WeightLogScreenState();
}

class _WeightLogScreenState extends ConsumerState<WeightLogScreen> {

  void _showAddDialog() {
    final weightCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    DateTime selectedDate = DateTime.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setBS) => Container(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Thêm cân nặng', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: weightCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Cân nặng (kg)',
                    prefixIcon: Icon(Icons.monitor_weight_rounded),
                    hintText: 'VD: 3.5',
                  ),
                ),
                const SizedBox(height: 12),
                // Date picker
                GestureDetector(
                  onTap: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (d != null) setBS(() => selectedDate = d);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded, color: AppColors.primary, size: 20),
                        const SizedBox(width: 12),
                        Text(DateFormat('dd/MM/yyyy').format(selectedDate),
                            style: const TextStyle(fontSize: 15)),
                        const Spacer(),
                        const Icon(Icons.edit_calendar_rounded, color: AppColors.textSecondary, size: 16),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Ghi chú (tuỳ chọn)',
                    prefixIcon: Icon(Icons.note_outlined),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.save_rounded, size: 18),
                    label: const Text('Lưu', style: TextStyle(fontWeight: FontWeight.w700)),
                    onPressed: () async {
                      final w = double.tryParse(weightCtrl.text.trim());
                      if (w == null || w <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Vui lòng nhập cân nặng hợp lệ'), backgroundColor: AppColors.error));
                        return;
                      }
                      Navigator.pop(ctx);
                      final messenger = ScaffoldMessenger.of(context);
                      final ok = await ref.read(weightLogControllerProvider(widget.pet.petId).notifier)
                          .add(w, selectedDate, noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim());
                      messenger.showSnackBar(SnackBar(
                        content: Text(ok ? '✅ Đã lưu cân nặng' : '❌ Lỗi lưu dữ liệu'),
                        backgroundColor: ok ? AppColors.success : AppColors.error,
                      ));
                    },
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final logs = ref.watch(weightLogControllerProvider(widget.pet.petId));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Cân nặng — ${widget.pet.name}',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Thêm', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: logs.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Center(child: Text('Lỗi: $e')),
        data: (list) {
          if (list.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.monitor_weight_rounded, size: 64, color: AppColors.accent.withValues(alpha: 0.5)),
                  const SizedBox(height: 16),
                  const Text('Chưa có dữ liệu cân nặng',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                  const SizedBox(height: 8),
                  const Text('Nhấn nút bên dưới để thêm', style: TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final log = list[i];
              final isPrev = i < list.length - 1;
              final diff = isPrev ? log.weight - list[i + 1].weight : 0.0;
              final pct = isPrev ? (diff / list[i + 1].weight) * 100 : 0.0;

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 3))],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42, height: 42,
                      decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.12), shape: BoxShape.circle),
                      child: const Icon(Icons.monitor_weight_rounded, color: AppColors.accent, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(DateFormat('dd/MM/yyyy').format(log.date),
                              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                          if (log.note?.isNotEmpty == true)
                            Text(log.note!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('${log.weight} kg',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        if (isPrev)
                          Row(
                            children: [
                              Icon(
                                diff > 0 ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                                size: 12,
                                color: diff > 0 ? AppColors.error : AppColors.success,
                              ),
                              Text(
                                '${diff.abs().toStringAsFixed(1)} kg (${diff > 0 ? '+' : '-'}${pct.abs().toStringAsFixed(1)}%)',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: diff > 0 ? AppColors.error : AppColors.success,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final ok = await ref.read(weightLogControllerProvider(widget.pet.petId).notifier).delete(log.logId);
                        messenger.showSnackBar(SnackBar(
                          content: Text(ok ? '🗑️ Đã xóa' : '❌ Xóa thất bại'),
                          backgroundColor: ok ? AppColors.success : AppColors.error,
                        ));
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
