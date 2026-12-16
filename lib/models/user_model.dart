class UserModel {
  final String uid, email, fullName, role, verificationStatus;
  final String? qualification, experience, businessName;
  const UserModel({required this.uid, required this.email, required this.fullName,
    required this.role, this.verificationStatus = 'pending',
    this.qualification, this.experience, this.businessName});

  bool get isApproved => verificationStatus == 'approved';

  factory UserModel.fromMap(String id, Map<String, dynamic> m) => UserModel(
      uid: id, email: m['email'] ?? '', fullName: m['fullName'] ?? '',
      role: m['role'] ?? 'pet_owner', verificationStatus: m['verificationStatus'] ?? 'pending',
      qualification: m['qualification'], experience: m['experience'], businessName: m['businessName']);

  Map<String, dynamic> toMap() => {
    'uid': uid, 'email': email, 'fullName': fullName, 'role': role,
    'verificationStatus': verificationStatus,
    if (qualification != null) 'qualification': qualification,
    if (experience != null) 'experience': experience,
    if (businessName != null) 'businessName': businessName,
  };
}
