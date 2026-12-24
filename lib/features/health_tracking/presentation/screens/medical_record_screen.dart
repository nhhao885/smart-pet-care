import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../pet_management/domain/entities/pet_entity.dart';
import '../../data/models/health_models.dart';
import '../providers/health_provider.dart';

/// Màn hình hồ sơ khám bệnh
class MedicalRecordScreen extends ConsumerStatefulWidget {
  final PetEntity pet;
  const MedicalRecordScreen({super.key, required this.pet});

  @override
  ConsumerState<MedicalRecordScreen> createState() => _MedicalRecordScreenState();
}

class _MedicalRecordScreenState extends ConsumerState<MedicalRecordScreen> {

  void _showAddSheet() {
    final formKey = GlobalKey<FormState>();
    final diagCtrl = TextEditingController();
    final treatCtrl = TextEditingController();
    final medCtrl = TextEditingController();
    final clinicCtrl = TextEditingController();
    final vetCtrl = TextEditingController();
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
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Thêm hồ sơ khám', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                        IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () async {
                        final d = await showDatePicker(context: ctx, initialDate: selectedDate, firstDate: DateTime(2020), lastDate: DateTime.now());
                        if (d != null) setBS(() => selectedDate = d);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12)),
                        child: Row(children: [
                          const Icon(Icons.calendar_today_rounded, color: AppColors.primary, size: 18),
                          const SizedBox(width: 10),
                          Text(DateFormat('dd/MM/yyyy').format(selectedDate)),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _field(diagCtrl, 'Chẩn đoán *', Icons.medical_information_rounded, required: true),
                    const SizedBox(height: 10),
                    _field(treatCtrl, 'Phương pháp điều trị *', Icons.healing_rounded, required: true),
                    const SizedBox(height: 10),
                    _field(medCtrl, 'Thuốc sử dụng', Icons.medication_rounded),
                    const SizedBox(height: 10),
                    _field(clinicCtrl, 'Phòng khám / Bệnh viện', Icons.local_hospital_rounded),
                    const SizedBox(height: 10),
                    _field(vetCtrl, 'Bác sĩ thú y', Icons.person_rounded),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.save_rounded, size: 18),
                        label: const Text('Lưu hồ sơ', style: TextStyle(fontWeight: FontWeight.w700)),
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          Navigator.pop(ctx);
                          final record = MedicalRecordModel(
                            recordId: '', petId: widget.pet.petId,
                            date: selectedDate,
                            diagnosis: diagCtrl.text.trim(),
                            treatment: treatCtrl.text.trim(),
                            medicine: medCtrl.text.trim(),
                            clinic: clinicCtrl.text.trim().isEmpty ? null : clinicCtrl.text.trim(),
                            vet: vetCtrl.text.trim().isEmpty ? null : vetCtrl.text.trim(),
                          );
                          final ok = await ref.read(medicalRecordControllerProvider(widget.pet.petId).notifier).add(record);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(ok ? '✅ Đã lưu hồ sơ khám' : '❌ Lỗi'),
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
        ),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String label, IconData icon, {bool required = false}) {
    return TextFormField(
      controller: ctrl,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon, size: 20)),
      validator: required ? (v) => (v?.trim().isEmpty == true) ? 'Vui lòng nhập $label' : null : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final records = ref.watch(medicalRecordControllerProvider(widget.pet.petId));

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Hồ sơ khám — ${widget.pet.name}',
            style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddSheet,
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Thêm hồ sơ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: records.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Center(child: Text('Lỗi: $e')),
        data: (list) {
          if (list.isEmpty) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.local_hospital_rounded, size: 64, color: AppColors.primary.withValues(alpha: 0.4)),
                const SizedBox(height: 16),
                const Text('Chưa có hồ sơ khám bệnh',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
              ]),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final rec = list[i];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)],
                ),
                child: Column(
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.local_hospital_rounded, color: AppColors.primary, size: 20),
                          const SizedBox(width: 10),
                          Expanded(child: Text(DateFormat('dd/MM/yyyy').format(rec.date),
                              style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary))),
                          if (rec.clinic != null)
                            Text(rec.clinic!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: () => ref.read(medicalRecordControllerProvider(widget.pet.petId).notifier).delete(rec.recordId),
                            child: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                          ),
                        ],
                      ),
                    ),
                    // Body
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          _infoRow('Chẩn đoán', rec.diagnosis, Icons.medical_information_rounded),
                          _infoRow('Điều trị', rec.treatment, Icons.healing_rounded),
                          if (rec.medicine.isNotEmpty) _infoRow('Thuốc', rec.medicine, Icons.medication_rounded),
                          if (rec.vet != null) _infoRow('Bác sĩ', rec.vet!, Icons.person_rounded),
                        ],
                      ),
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

  Widget _infoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 8),
          SizedBox(width: 80, child: Text('$label:', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
        ],
      ),
    );
  }
}
