import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../pet_management/domain/entities/pet_entity.dart';
import '../../data/models/vaccine_model.dart';
import '../../domain/entities/vaccine_entity.dart';
import '../providers/vaccine_provider.dart';

// Danh sách vaccine phổ biến
const _commonVaccines = [
  'Dại', '5 Bệnh (chó)', '7 Bệnh (chó)', 'Cúm mèo', 'Leukemia mèo',
  'Viêm phúc mạc truyền nhiễm (FIP)', 'Parvovirus', 'Khác',
];

/// Màn hình quản lý vaccine
class VaccineScreen extends ConsumerStatefulWidget {
  final PetEntity pet;
  final bool hideAppBar;
  const VaccineScreen({super.key, required this.pet, this.hideAppBar = false});

  @override
  ConsumerState<VaccineScreen> createState() => _VaccineScreenState();
}

class _VaccineScreenState extends ConsumerState<VaccineScreen> {
  bool _isSheetOpen = false;
  bool _isPickerOpen = false;

  void _showAddSheet() async {
    if (_isSheetOpen) return;
    _isSheetOpen = true;

    String selectedVaccine = _commonVaccines.first;
    final customCtrl = TextEditingController();
    final clinicCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    DateTime vaccineDate = DateTime.now();
    DateTime? nextDate;

    try {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setBS) {
            final isCustom = selectedVaccine == 'Khác';
            return Container(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Thêm lịch tiêm vaccine', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                          IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Chọn vaccine
                      const Text('Loại vaccine', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textSecondary, fontSize: 13)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6, runSpacing: 6,
                        children: _commonVaccines.map((v) {
                          final sel = v == selectedVaccine;
                          return GestureDetector(
                            onTap: () => setBS(() => selectedVaccine = v),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: sel ? AppColors.primary : Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: sel ? AppColors.primary : Colors.grey.shade300),
                              ),
                              child: Text(v, style: TextStyle(
                                color: sel ? Colors.white : AppColors.textSecondary,
                                fontWeight: sel ? FontWeight.w600 : FontWeight.normal,
                                fontSize: 13,
                              )),
                            ),
                          );
                        }).toList(),
                      ),
                      if (isCustom) ...[
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: customCtrl,
                          decoration: const InputDecoration(labelText: 'Tên vaccine khác', prefixIcon: Icon(Icons.vaccines_rounded)),
                        ),
                      ],
                      const SizedBox(height: 14),

                      // Ngày tiêm
                      _datePicker(ctx, 'Ngày tiêm', vaccineDate, (d) => setBS(() => vaccineDate = d)),
                      const SizedBox(height: 10),
                      _datePicker(ctx, 'Ngày tiêm tiếp (tuỳ chọn)', nextDate, (d) => setBS(() => nextDate = d), allowClear: true),
                      const SizedBox(height: 10),
                      TextFormField(controller: clinicCtrl, decoration: const InputDecoration(labelText: 'Phòng khám', prefixIcon: Icon(Icons.local_hospital_rounded))),
                      const SizedBox(height: 10),
                      TextFormField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'Ghi chú', prefixIcon: Icon(Icons.note_outlined))),
                      const SizedBox(height: 20),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.vaccines_rounded, size: 18),
                          label: const Text('Lưu lịch tiêm', style: TextStyle(fontWeight: FontWeight.w700)),
                          onPressed: () async {
                            final name = isCustom ? customCtrl.text.trim() : selectedVaccine;
                            if (name.isEmpty) return;
                            Navigator.pop(ctx);
                            final v = VaccineModel(
                              vaccineId: '', petId: widget.pet.petId, name: name,
                              date: vaccineDate, nextDate: nextDate,
                              clinic: clinicCtrl.text.trim().isEmpty ? null : clinicCtrl.text.trim(),
                              note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
                              status: VaccineModel.calcStatus(nextDate),
                            );
                            final ok = await ref.read(vaccineControllerProvider(widget.pet.petId).notifier).add(v);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(ok ? '✅ Đã lưu lịch tiêm' : '❌ Lỗi'),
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
            );
          },
        ),
      );
    } finally {
      _isSheetOpen = false;
    }
  }

  Widget _datePicker(BuildContext ctx, String label, DateTime? value, Function(DateTime) onPick, {bool allowClear = false}) {
    return GestureDetector(
      onTap: () async {
        if (_isPickerOpen) return;
        _isPickerOpen = true;
        try {
          final now = DateTime.now();
          final initial = value ?? now;
          final first = DateTime(2015);
          final last = now.add(const Duration(days: 365 * 3));
          final safeInitial = initial.isBefore(first)
              ? first
              : (initial.isAfter(last) ? last : initial);

          final d = await showDatePicker(
            context: ctx,
            initialDate: safeInitial,
            firstDate: first,
            lastDate: last,
          );
          if (d != null) onPick(d);
        } catch (_) {
        } finally {
          _isPickerOpen = false;
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          const Icon(Icons.calendar_today_rounded, color: AppColors.primary, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(
            value != null ? '$label: ${DateFormat('dd/MM/yyyy').format(value)}' : label,
            style: TextStyle(color: value != null ? AppColors.textPrimary : AppColors.textSecondary),
          )),
          if (allowClear && value != null) const Icon(Icons.clear_rounded, size: 16, color: AppColors.textSecondary),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vaccines = ref.watch(vaccineControllerProvider(widget.pet.petId));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: widget.hideAppBar
          ? null
          : AppBar(
              title: Text('Vaccine — ${widget.pet.name}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddSheet,
        icon: const Icon(Icons.vaccines_rounded, color: Colors.white),
        label: const Text('Thêm vaccine', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: vaccines.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Center(child: Text('Lỗi: $e')),
        data: (list) {
          if (list.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.vaccines_rounded, size: 64, color: AppColors.primary.withValues(alpha: 0.4)),
                  const SizedBox(height: 16),
                  const Text('Chưa có lịch tiêm vaccine',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                ],
              ),
            );
          }
          final sortedList = List<VaccineEntity>.from(list);
          sortedList.sort((a, b) {
            int rank(String s) {
              if (s == 'Quá hạn') return 0;
              if (s == 'Sắp tiêm') return 1;
              return 2;
            }
            int rA = rank(a.status);
            int rB = rank(b.status);
            if (rA != rB) return rA.compareTo(rB);
            if (rA < 2) {
              return (a.nextDate ?? DateTime.now()).compareTo(b.nextDate ?? DateTime.now());
            }
            return b.date.compareTo(a.date);
          });

          int completed = sortedList.where((v) => v.status == 'Đã tiêm').length;
          double progress = sortedList.isEmpty ? 0 : completed / sortedList.length;

          return Column(
            children: [
              // Progress Bar
              Container(
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Tỷ lệ hoàn thành tiêm phòng', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        Text('${(progress * 100).toInt()}%', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                  itemCount: sortedList.length,
                  itemBuilder: (_, i) {
                    final v = sortedList[i];
                    final statusColor = v.status == 'Quá hạn' ? AppColors.error : v.status == 'Sắp tiêm' ? AppColors.warning : AppColors.success;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceDark : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44, height: 44,
                            decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.12), shape: BoxShape.circle),
                            child: Icon(Icons.vaccines_rounded, color: statusColor, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(v.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                Text('Tiêm: ${DateFormat('dd/MM/yyyy').format(v.date)}',
                                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                if (v.nextDate != null) ...[
                                  Text('Tiếp theo: ${DateFormat('dd/MM/yyyy').format(v.nextDate!)}',
                                      style: TextStyle(fontSize: 12, color: statusColor, fontWeight: FontWeight.w600)),
                                  if (v.status != 'Đã tiêm')
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Text(
                                        v.status == 'Quá hạn'
                                            ? 'Trễ ${DateTime.now().difference(v.nextDate!).inDays} ngày'
                                            : 'Còn ${v.nextDate!.difference(DateTime.now()).inDays} ngày',
                                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor),
                                      ),
                                    ),
                                ],
                                if (v.clinic != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text('📍 ${v.clinic}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                  ),
                              ],
                            ),
                          ),
                          Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
                                child: Text(v.status, style: TextStyle(color: statusColor, fontWeight: FontWeight.w700, fontSize: 11)),
                              ),
                              const SizedBox(height: 8),
                              GestureDetector(
                                onTap: () => ref.read(vaccineControllerProvider(widget.pet.petId).notifier).delete(v.vaccineId),
                                child: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
