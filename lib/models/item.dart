import 'package:cloud_firestore/cloud_firestore.dart';

class WeddingItem {
  final String id;
  final String name;
  final String category;
  final String ownerRole; // 'groom' or 'bride'
  final bool bought;
  final String? boughtByName;
  final DateTime? boughtAt;

  WeddingItem({
    required this.id,
    required this.name,
    required this.category,
    required this.ownerRole,
    this.bought = false,
    this.boughtByName,
    this.boughtAt,
  });

  factory WeddingItem.fromMap(String id, Map<String, dynamic> map) {
    return WeddingItem(
      id: id,
      name: map['name'] ?? '',
      category: map['category'] ?? '',
      ownerRole: map['ownerRole'] ?? 'groom',
      bought: map['bought'] ?? false,
      boughtByName: map['boughtByName'],
      boughtAt: map['boughtAt'] != null
          ? (map['boughtAt'] as Timestamp).toDate()
          : null,
    );
  }
}
