import 'package:cloud_firestore/cloud_firestore.dart';

class AppointmentModel {
  final String id, ownerId, veterinarianId, veterinarianName, petId, petName, reason, status;
  final DateTime? date;
  const AppointmentModel({required this.id, required this.ownerId,
    required this.veterinarianId, required this.veterinarianName, required this.petId,
    required this.petName, required this.reason, this.status = 'pending', this.date});

  factory AppointmentModel.fromMap(String id, Map<String, dynamic> m) => AppointmentModel(
      id: id, ownerId: m['ownerId'] ?? '', veterinarianId: m['veterinarianId'] ?? '',
      veterinarianName: m['veterinarianName'] ?? '', petId: m['petId'] ?? '',
      petName: m['petName'] ?? '', reason: m['reason'] ?? '',
      status: m['status'] ?? 'pending', date: (m['appointmentDate'] as Timestamp?)?.toDate());

  Map<String, dynamic> toMap() => {
    'ownerId': ownerId, 'veterinarianId': veterinarianId,
    'veterinarianName': veterinarianName, 'petId': petId, 'petName': petName,
    'reason': reason, 'status': status,
    if (date != null) 'appointmentDate': Timestamp.fromDate(date!),
  };
}
