class PetEntity {
  final String petId;
  final String ownerId;
  final String name;
  final String species; // Chó hoặc Mèo
  final String breed; // Giống (Poodle, Corgi, Mèo Anh...)
  final String gender;
  final DateTime birthDate;
  final double weight;
  final String color;
  final String? avatar;
  final DateTime createdAt;
  final DateTime updatedAt;

  const PetEntity({
    required this.petId,
    required this.ownerId,
    required this.name,
    required this.species,
    required this.breed,
    required this.gender,
    required this.birthDate,
    required this.weight,
    required this.color,
    this.avatar,
    required this.createdAt,
    required this.updatedAt,
  });
}
