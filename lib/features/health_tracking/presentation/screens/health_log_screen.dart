import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../pet_management/domain/entities/pet_entity.dart';
import '../providers/health_provider.dart';

/// Màn hình nhật ký sức khỏe
class HealthLogScreen extends ConsumerStatefulWidget {
  final PetEntity pet;
  const HealthLogScreen({super.key, required this.pet});

  @override
  ConsumerState<HealthLogScreen> createState() => _HealthLogScreenState();
}

class _HealthLogScreenState extends ConsumerState<HealthLogScreen> {

  static const _statuses = ['Tốt', 'Bình thường', 'Kém'];

  void _showAddDialog() {
    String selectedStatus = 'Tốt';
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
                    const Text('Nhật ký sức khỏe', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Tình trạng sức khỏe', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textSecondary, fontSize: 13)),
                const SizedBox(height: 8),
                Row(
                  children: _statuses.map((s) {
                    final sel = s == selectedStatus;
                    final color = s == 'Tốt' ? AppColors.success : s == 'Bình thường' ? AppColors.warning : AppColors.error;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setBS(() => selectedStatus = s),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: sel ? color.withValues(alpha: 0.15) : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: sel ? color : Colors.grey.shade300, width: sel ? 1.5 : 1),
                          ),
                          child: Text(s, textAlign: TextAlign.center,
                              style: TextStyle(color: sel ? color : AppColors.textSecondary, fontWeight: sel ? FontWeight.w700 : FontWeight.normal, fontSize: 13)),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                GestureDetector(
                  onTap: () async {
                    final d = await showDatePicker(context: ctx, initialDate: selectedDate, firstDate: DateTime(2020), lastDate: DateTime.now());
                    if (d != null) setBS(() => selectedDate = d);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(14)),
                    child: Row(children: [
                      const Icon(Icons.calendar_today_rounded, color: AppColors.primary, size: 18),
                      const SizedBox(width: 12),
                      Text(DateFormat('dd/MM/yyyy').format(selectedDate)),
                    ]),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: noteCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Ghi chú (triệu chứng, hoạt động...)',
                    prefixIcon: Icon(Icons.note_outlined),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.save_rounded, size: 18),
                    label: const Text('Lưu nhật ký', style: TextStyle(fontWeight: FontWeight.w700)),
                    onPressed: () async {
                      Navigator.pop(ctx);
                       final ok = await ref.read(healthLogControllerProvider(widget.pet.petId).notifier)
                          .add(selectedStatus, noteCtrl.text.trim(), selectedDate);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(ok ? '✅ Đã lưu nhật ký' : '❌ Lỗi'),
                          backgroundColor: ok ? AppColors.success : AppColors.error,
                        ));
                      }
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
    final logs = ref.watch(healthLogControllerProvider(widget.pet.petId));

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Nhật ký SC — ${widget.pet.name}',
            style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        backgroundColor: AppColors.secondary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Thêm nhật ký', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: logs.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Center(child: Text('Lỗi: $e')),
        data: (list) {
          if (list.isEmpty) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.favorite_rounded, size: 64, color: AppColors.error.withValues(alpha: 0.4)),
                const SizedBox(height: 16),
                const Text('Chưa có nhật ký sức khỏe',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
              ]),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final log = list[i];
              final color = log.status == 'Tốt' ? AppColors.success : log.status == 'Bình thường' ? AppColors.warning : AppColors.error;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)],
                  border: Border(left: BorderSide(color: color, width: 3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
                              child: Text(log.status, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
                            ),
                            const SizedBox(width: 8),
                            Text(DateFormat('dd/MM/yyyy').format(log.date),
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ]),
                          if (log.note.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(log.note, style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
                          ],
                        ],
                      ),
                    ),
                     IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 18),
                      onPressed: () => ref.read(healthLogControllerProvider(widget.pet.petId).notifier).delete(log.logId),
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
