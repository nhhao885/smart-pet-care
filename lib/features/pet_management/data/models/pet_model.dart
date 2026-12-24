import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/pet_entity.dart';

class PetModel extends PetEntity {
  const PetModel({
    required super.petId,
    required super.ownerId,
    required super.name,
    required super.species,
    required super.breed,
    required super.gender,
    required super.birthDate,
    required super.weight,
    required super.color,
    super.avatar,
    required super.createdAt,
    required super.updatedAt,
  });

  static DateTime _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return DateTime.now();
  }

  factory PetModel.fromJson(Map<String, dynamic> json) {
    final createdAt = _parseDateTime(json['createdAt']);
    return PetModel(
      petId: json['petId'] as String,
      ownerId: json['ownerId'] as String,
      name: json['name'] as String,
      species: json['species'] as String,
      breed: json['breed'] as String,
      gender: json['gender'] as String,
      birthDate: _parseDateTime(json['birthDate']),
      weight: (json['weight'] as num).toDouble(),
      color: json['color'] as String,
      avatar: json['avatar'] as String?,
      createdAt: createdAt,
      updatedAt: json['updatedAt'] != null
          ? _parseDateTime(json['updatedAt'])
          : createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'petId': petId,
      'ownerId': ownerId,
      'name': name,
      'species': species,
      'breed': breed,
      'gender': gender,
      'birthDate': Timestamp.fromDate(birthDate),
      'weight': weight,
      'color': color,
      'avatar': avatar,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  // Tiện ích để copy dữ liệu từ Entity sang Model
  factory PetModel.fromEntity(PetEntity entity) {
    return PetModel(
      petId: entity.petId,
      ownerId: entity.ownerId,
      name: entity.name,
      species: entity.species,
      breed: entity.breed,
      gender: entity.gender,
      birthDate: entity.birthDate,
      weight: entity.weight,
      color: entity.color,
      avatar: entity.avatar,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }
}
