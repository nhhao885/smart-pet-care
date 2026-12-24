/// Hằng số thú cưng: Loài, Giống, v.v.
/// Đây là danh sách chính thức theo spec của hệ thống
class PetConstants {
  PetConstants._();

  // ── Danh sách loài ────────────────────────────────────────────────────────
  static const List<String> species = ['Chó', 'Mèo'];

  // ── Giống chó ─────────────────────────────────────────────────────────────
  static const List<String> dogBreeds = [
    'Poodle',
    'Corgi',
    'Husky',
    'Golden Retriever',
    'Pug',
    'Chihuahua',
    'Shiba Inu',
    'Alaska',
    'Khác',
  ];

  // ── Giống mèo ─────────────────────────────────────────────────────────────
  static const List<String> catBreeds = [
    'Mèo Anh lông ngắn',
    'Scottish Fold',
    'Persian',
    'Bengal',
    'Munchkin',
    'Ragdoll',
    'Mèo Xiêm',
    'Mèo ta',
    'Khác',
  ];

  // ── Giới tính ─────────────────────────────────────────────────────────────
  static const List<String> genders = ['Đực', 'Cái'];

  // ── Màu lông phổ biến ─────────────────────────────────────────────────────
  static const List<String> commonColors = [
    'Vàng',
    'Trắng',
    'Đen',
    'Xám',
    'Nâu',
    'Vàng trắng',
    'Đen trắng',
    'Nâu trắng',
    'Tam thể',
    'Khác',
  ];

  /// Trả về danh sách giống theo loài
  static List<String> getBreedsForSpecies(String species) {
    if (species == 'Chó') return dogBreeds;
    if (species == 'Mèo') return catBreeds;
    return ['Khác'];
  }

  /// Emoji theo loài
  static String getSpeciesEmoji(String species) {
    switch (species) {
      case 'Chó':
        return '🐕';
      case 'Mèo':
        return '🐈';
      default:
        return '🐾';
    }
  }
}
