class PetModel {
  final String id, ownerId, name, type, imageUrl;
  const PetModel({required this.id, required this.ownerId, required this.name,
    required this.type, this.imageUrl = ''});

  factory PetModel.fromMap(String id, Map<String, dynamic> m) => PetModel(
      id: id, ownerId: m['ownerId'] ?? '', name: m['name'] ?? '',
      type: m['type'] ?? '', imageUrl: m['imageUrl'] ?? '');

  Map<String, dynamic> toMap() =>
      {'ownerId': ownerId, 'name': name, 'type': type, 'imageUrl': imageUrl};
}
