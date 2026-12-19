class PetModel {
  final String id, ownerId, name, type, imageUrl;
  final String breed, age, weight, gender, about;
  const PetModel({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.type,
    this.imageUrl = '',
    this.breed = '',
    this.age = '',
    this.weight = '',
    this.gender = '',
    this.about = '',
  });

  factory PetModel.fromMap(String id, Map<String, dynamic> m) => PetModel(
    id: id,
    ownerId: '${m['ownerId'] ?? ''}',
    name: '${m['name'] ?? ''}',
    type: '${m['type'] ?? ''}',
    imageUrl: '${m['imageUrl'] ?? ''}',
    breed: '${m['breed'] ?? ''}',
    age: '${m['age'] ?? ''}',
    weight: '${m['weight'] ?? ''}',
    gender: '${m['gender'] ?? ''}',
    about: '${m['about'] ?? ''}',
  );

  Map<String, dynamic> toMap() => {
    'ownerId': ownerId,
    'name': name,
    'type': type,
    'imageUrl': imageUrl,
    'breed': breed,
    'age': age,
    'weight': weight,
    'gender': gender,
    'about': about,
  };

  bool get isMale => gender.toLowerCase() == 'male';

  /// "2 Years" / "1 Year" / "" when age is not set.
  String get ageText {
    if (age.trim().isEmpty) return '';
    return '$age ${age.trim() == '1' ? 'Year' : 'Years'}';
  }
}
