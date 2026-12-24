import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class QrPetViewerScreen extends StatelessWidget {
  final String petId;
  final String name;
  final String breed;
  final String age;
  final int healthScore;
  final String ownerContact;

  const QrPetViewerScreen({
    super.key,
    required this.petId,
    required this.name,
    required this.breed,
    required this.age,
    required this.healthScore,
    required this.ownerContact,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    Color scoreColor = AppColors.success;
    if (healthScore < 50) {
      scoreColor = AppColors.error;
    } else if (healthScore < 80) {
      scoreColor = AppColors.warning;
    }

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: const Text('Hồ sơ quét QR', style: TextStyle(fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Container(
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
              mainAxisSize: MainAxisSize.min,
              children: [
                // Avatar giả lập hình thú cưng
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.primaryGradient,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: const Center(
                    child: Text('🐾', style: TextStyle(fontSize: 48)),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Tên Pet
                Text(
                  name,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                ),
                Text(
                  breed,
                  style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                
                const Divider(),
                const SizedBox(height: 12),
                
                // Chi tiết thông tin
                _buildInfoRow('Tuổi', age),
                const SizedBox(height: 10),
                
                // Điểm sức khỏe
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Điểm sức khỏe', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: scoreColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$healthScore/100',
                        style: TextStyle(fontWeight: FontWeight.bold, color: scoreColor, fontSize: 13),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                
                _buildInfoRow('ID Thú cưng', '${petId.substring(0, petId.length > 8 ? 8 : petId.length)}...'),
                const SizedBox(height: 10),
                _buildInfoRow('Liên hệ chủ sở hữu', ownerContact),
                
                const SizedBox(height: 24),
                const Text(
                  'Thông tin này được chia sẻ thông qua mã QR lý lịch cá nhân.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary, fontStyle: FontStyle.italic),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }
}
