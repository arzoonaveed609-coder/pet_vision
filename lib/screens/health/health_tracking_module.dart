
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pet_vision/cloudinary_service.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

const Color _healthBg = Color(0xFFFAF9FE);

String _dateText(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// Public helper so other screens (pet profile) can sort records the same way.
DateTime medicalDateOf(Map<String, dynamic> data) => _HealthUi.dateOf(data);

class MedicalRecordService {
  MedicalRecordService._();
  static final MedicalRecordService instance = MedicalRecordService._();

  final FirebaseFirestore db = FirebaseFirestore.instance;

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getPets(
      String ownerId) async {
    final result = await db
        .collection('pets')
        .where('ownerId', isEqualTo: ownerId)
        .get();
    return result.docs;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchRecords(String ownerId) {
    return db
        .collection('medicalRecords')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots();
  }

  Future<String> addRecord({
    required String ownerId,
    required String petId,
    required String petName,
    required String petType,
    required String recordType,
    required String clinic,
    required DateTime date,
    required String cost,
    required String weight,
    required String notes,
    required String attachmentUrl,
  }) async {
    final ref = await db.collection('medicalRecords').add({
      'ownerId': ownerId,
      'petId': petId,
      'petName': petName,
      'petType': petType,
      'recordType': recordType,
      'clinic': clinic.trim(),
      'date': Timestamp.fromDate(DateTime(date.year, date.month, date.day)),
      'cost': double.tryParse(cost) ?? 0,
      'weight': double.tryParse(weight) ?? 0,
      'notes': notes.trim(),
      'attachmentUrl': attachmentUrl,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> updateRecord(
      String id, Map<String, dynamic> values) async {
    await db.collection('medicalRecords').doc(id).update({
      ...values,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> submitCorrection({
    required String ownerId,
    required String recordId,
    required String message,
  }) async {
    await db.collection('medicalRecordCorrections').add({
      'ownerId': ownerId,
      'recordId': recordId,
      'correctionMessage': message.trim(),
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

class _HealthUi {
  static InputDecoration input(String label, {IconData? icon}) =>
      InputDecoration(
        labelText: label,
        prefixIcon: icon == null ? null : Icon(icon, color: pvTeal),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0xFFE8E3F2)),
        ),
      );

  static Widget button(String label, VoidCallback? onTap,
      {bool outline = false}) =>
      SizedBox(
        width: double.infinity,
        height: 50,
        child: outline
            ? OutlinedButton(
          onPressed: onTap,
          child: Text(label),
        )
            : ElevatedButton(
          onPressed: onTap,
          child: Text(label),
        ),
      );

  static Widget page(String title, Widget body) => Builder(
    builder: (context) => Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme.copyWith(primary: pvTeal),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: pvTeal,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: pvTeal,
            side: const BorderSide(color: pvTeal),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
      child: Scaffold(
        backgroundColor: _healthBg,
        appBar: AppBar(title: Text(title), centerTitle: true),
        body: SafeArea(child: body),
      ),
    ),
  );

  static DateTime dateOf(Map<String, dynamic> data) {
    final value = data['date'];
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }

  static String money(dynamic value) {
    if (value == null || value.toString().isEmpty) {
      return 'Not provided';
    }
    if (value is num) {
      return 'Rs. ${value.toStringAsFixed(value % 1 == 0 ? 0 : 2)}';
    }
    return 'Rs. $value';
  }

  static Widget infoRow(
      IconData icon, String label, String value) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: pvTeal, size: 21),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          color: Colors.black54, fontSize: 12)),
                  const SizedBox(height: 2),
                  Text(value,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      );
}

// ======================================================
// SCREEN 1: HEALTH TRACKING DASHBOARD
// ======================================================

class HealthTrackingScreen extends StatelessWidget {
  final String ownerId;
  /// Optional: opened from a pet profile -> that pet is pre-selected everywhere.
  final String? petId;

  const HealthTrackingScreen({super.key, required this.ownerId, this.petId});

  @override
  Widget build(BuildContext context) =>
      _HealthUi.page(
        'Health Tracking',
        ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xFFE4F6F3),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Column(
                children: [
                  Icon(Icons.favorite,
                      color: Color(0xFF079B98), size: 72),
                  SizedBox(height: 10),
                  Text(
                    'Health Tracking',
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: pvInk),
                  ),
                  Text(
                    "Track your pet's health and manage medical history.",
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _HealthUi.button(
              '＋  Add Medical Record',
                  () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      AddMedicalRecordScreen(ownerId: ownerId, petId: petId),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _HealthUi.button(
              '◷  View Timeline',
                  () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      HealthTimelineScreen(ownerId: ownerId, petId: petId),
                ),
              ),
              outline: true,
            ),
            const SizedBox(height: 24),
            const Text(
              'Recent Medical Records',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: MedicalRecordService.instance
                  .watchRecords(ownerId),
              builder: (context, snap) {
                if (snap.hasError) {
                  return Text('Unable to load records: ${snap.error}');
                }
                if (!snap.hasData) {
                  return const Center(
                      child: CircularProgressIndicator());
                }

                final docs = snap.data!.docs
                    .where((d) => petId == null || d.data()['petId'] == petId)
                    .toList();
                docs.sort((a, b) =>
                    _HealthUi.dateOf(b.data()).compareTo(
                        _HealthUi.dateOf(a.data())));

                if (docs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(18),
                    child: Text('No medical records yet.'),
                  );
                }

                return Column(
                  children: docs.take(3).map((doc) {
                    final d = doc.data();
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: pvTealSoft,
                          child: Icon(Icons.medical_information,
                              color: pvTeal),
                        ),
                        title: Text(
                            '${d['recordType'] ?? 'Medical Record'}'),
                        subtitle: Text(
                          '${d['petName'] ?? 'Pet'} • ${_dateText(_HealthUi.dateOf(d))}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RecordDetailsScreen(
                              ownerId: ownerId,
                              recordId: doc.id,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      );
}

// ======================================================
// SCREEN 2: ADD MEDICAL RECORD
// ======================================================

class AddMedicalRecordScreen extends StatefulWidget {
  final String ownerId;
  final String? petId;

  const AddMedicalRecordScreen({super.key, required this.ownerId, this.petId});

  @override
  State<AddMedicalRecordScreen> createState() =>
      _AddMedicalRecordScreenState();
}

class _AddMedicalRecordScreenState
    extends State<AddMedicalRecordScreen> {
  final clinic = TextEditingController();
  final cost = TextEditingController();
  final weight = TextEditingController();
  final notes = TextEditingController();
  final picker = ImagePicker();

  List<QueryDocumentSnapshot<Map<String, dynamic>>> pets = [];
  String? petId;
  String recordType = 'Vaccination';
  DateTime date = DateTime.now();
  Uint8List? imageBytes;
  String fileName = '';
  bool loading = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    _loadPets();
  }

  Future<void> _loadPets() async {
    try {
      final result =
      await MedicalRecordService.instance.getPets(widget.ownerId);
      if (mounted) {
        setState(() {
          pets = result;
          loading = false;
          // Pre-select: the pet we were opened for, or the only pet there is.
          if (widget.petId != null && result.any((p) => p.id == widget.petId)) {
            petId = widget.petId;
          } else if (result.length == 1) {
            petId = result.first.id;
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    clinic.dispose();
    cost.dispose();
    weight.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> _chooseImage(ImageSource source) async {
    final file = await picker.pickImage(
        source: source, imageQuality: 85);
    if (file == null) return;

    final bytes = await file.readAsBytes();
    if (mounted) {
      setState(() {
        imageBytes = bytes;
        fileName = file.name;
      });
    }
  }

  Future<void> _save() async {
    if (petId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a pet.')),
      );
      return;
    }

    setState(() => saving = true);

    try {
      final pet = pets.firstWhere((p) => p.id == petId).data();

      var url = '';
      if (imageBytes != null) {
        url = await CloudinaryService.uploadImage(
            imageBytes!, fileName);
      }

      final id =
      await MedicalRecordService.instance.addRecord(
        ownerId: widget.ownerId,
        petId: petId!,
        petName: '${pet['name'] ?? 'Pet'}',
        petType: '${pet['type'] ?? ''}',
        recordType: recordType,
        clinic: clinic.text,
        date: date,
        cost: cost.text,
        weight: weight.text,
        notes: notes.text,
        attachmentUrl: url,
      );

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => RecordSavedScreen(
            ownerId: widget.ownerId,
            recordId: id,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      _HealthUi.page(
        'Add Medical Record',
        loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text('Select Pet',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: petId,
              decoration: _HealthUi.input(
                  'Choose pet', icon: Icons.pets),
              items: pets.map((p) {
                final d = p.data();
                return DropdownMenuItem(
                  value: p.id,
                  child: Text(
                      '${d['name'] ?? 'Pet'} (${d['type'] ?? 'Pet'})'),
                );
              }).toList(),
              onChanged: (v) => setState(() => petId = v),
            ),
            if (pets.isEmpty)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text(
                    'No pets found. Add a pet first.'),
              ),
            const SizedBox(height: 18),
            const Text('Record Type',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                'Vaccination',
                'Checkup',
                'Surgery',
                'Medication'
              ].map((v) {
                return ChoiceChip(
                  label: Text(v),
                  selected: recordType == v,
                  onSelected: (_) =>
                      setState(() => recordType = v),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: clinic,
              decoration: _HealthUi.input(
                  'Vet Clinic',
                  icon: Icons.local_hospital),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now()
                      .add(const Duration(days: 365)),
                );
                if (d != null) setState(() => date = d);
              },
              icon: const Icon(Icons.calendar_month),
              label: Text('Date: ${_dateText(date)}'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: cost,
              keyboardType:
              const TextInputType.numberWithOptions(
                  decimal: true),
              decoration: _HealthUi.input('Cost (Rs.)'),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () => showModalBottomSheet(
                context: context,
                builder: (_) => SafeArea(
                  child: Wrap(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.photo),
                        title: const Text('Choose from gallery'),
                        onTap: () {
                          Navigator.pop(context);
                          _chooseImage(ImageSource.gallery);
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.camera_alt),
                        title: const Text('Open camera'),
                        onTap: () {
                          Navigator.pop(context);
                          _chooseImage(ImageSource.camera);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              child: Container(
                height: 105,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: const Color(0xFFE8E3F2)),
                ),
                child: Center(
                  child: imageBytes == null
                      ? const Column(
                    mainAxisAlignment:
                    MainAxisAlignment.center,
                    children: [
                      Icon(Icons.camera_alt,
                          size: 30,
                          color: Colors.blueGrey),
                      Text(
                          'Tap to attach receipt / report'),
                    ],
                  )
                      : const Text('Attachment selected ✓'),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: weight,
              keyboardType:
              const TextInputType.numberWithOptions(
                  decimal: true),
              decoration: _HealthUi.input('Weight (kg)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notes,
              maxLines: 2,
              decoration: _HealthUi.input('Notes'),
            ),
            const SizedBox(height: 22),
            _HealthUi.button(
              saving ? 'Saving...' : 'Save Record',
              saving ? null : _save,
            ),
          ],
        ),
      );
}

// ======================================================
// SCREEN 3: HEALTH TIMELINE
// ======================================================

class HealthTimelineScreen extends StatefulWidget {
  final String ownerId;
  final String? petId;

  const HealthTimelineScreen({super.key, required this.ownerId, this.petId});

  @override
  State<HealthTimelineScreen> createState() => _HealthTimelineScreenState();
}

class _HealthTimelineScreenState extends State<HealthTimelineScreen> {
  String? selectedPet; // null = all pets
  List<QueryDocumentSnapshot<Map<String, dynamic>>> pets = [];

  @override
  void initState() {
    super.initState();
    selectedPet = widget.petId;
    MedicalRecordService.instance.getPets(widget.ownerId).then((r) {
      if (!mounted) return;
      setState(() {
        pets = r;
        if (selectedPet != null && !r.any((p) => p.id == selectedPet)) selectedPet = null;
      });
    }).catchError((_) {});
  }

  IconData _icon(String type) => type == 'Surgery'
      ? Icons.content_cut
      : type == 'Medication'
      ? Icons.medication
      : type == 'Checkup'
      ? Icons.medical_services
      : Icons.vaccines;

  @override
  Widget build(BuildContext context) => _HealthUi.page(
    'Health Timeline',
    Column(children: [
      if (pets.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: DropdownButtonFormField<String?>(
            value: selectedPet,
            decoration: _HealthUi.input('Pet', icon: Icons.pets),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('All pets')),
              ...pets.map((p) {
                final d = p.data();
                return DropdownMenuItem<String?>(
                    value: p.id,
                    child: Text('${d['name'] ?? 'Pet'}'
                        '${'${d['breed'] ?? ''}'.isEmpty ? '' : ' • ${d['breed']}'}'));
              }),
            ],
            onChanged: (v) => setState(() => selectedPet = v),
          ),
        ),
      Expanded(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: MedicalRecordService.instance.watchRecords(widget.ownerId),
          builder: (context, snap) {
            if (snap.hasError) {
              return Center(child: Text('Error: ${snap.error}'));
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final docs = snap.data!.docs
                .where((d) => selectedPet == null || d.data()['petId'] == selectedPet)
                .toList();
            docs.sort((a, b) => _HealthUi.dateOf(b.data()).compareTo(_HealthUi.dateOf(a.data())));

            if (docs.isEmpty) {
              return const Center(child: Text('No health records found.'));
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: docs.length,
              itemBuilder: (context, i) {
                final doc = docs[i];
                final d = doc.data();
                final type = '${d['recordType'] ?? 'Medical Record'}';
                final thumb = '${d['attachmentUrl'] ?? ''}';
                final last = i == docs.length - 1;
                return IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    SizedBox(
                      width: 46,
                      child: Column(children: [
                        CircleAvatar(
                          radius: 21,
                          backgroundColor: pvTealSoft,
                          child: Icon(_icon(type), color: pvTeal, size: 21),
                        ),
                        if (!last)
                          Expanded(child: Container(width: 2, color: pvTeal.withOpacity(.25))),
                      ]),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => RecordDetailsScreen(
                                  ownerId: widget.ownerId, recordId: doc.id),
                            ),
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFFE3EEEE)),
                            ),
                            child: Row(children: [
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(type, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                                  const SizedBox(height: 2),
                                  Text('${_dateText(_HealthUi.dateOf(d))}'
                                      '${selectedPet == null ? ' • ${d['petName'] ?? 'Pet'}' : ''}',
                                      style: const TextStyle(color: Colors.black54, fontSize: 13)),
                                  if ('${d['notes'] ?? ''}'.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 3),
                                      child: Text('${d['notes']}', maxLines: 2, overflow: TextOverflow.ellipsis),
                                    ),
                                ]),
                              ),
                              if (thumb.isNotEmpty) ...[
                                const SizedBox(width: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(thumb, width: 54, height: 54, fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const SizedBox(width: 54, height: 54)),
                                ),
                              ],
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ]),
                );
              },
            );
          },
        ),
      ),
    ]),
  );
}

// ======================================================
// SCREEN 4: UPLOAD ATTACHMENT
// ======================================================

class UploadAttachmentScreen extends StatefulWidget {
  final String ownerId;
  final String recordId;

  const UploadAttachmentScreen({
    super.key,
    required this.ownerId,
    required this.recordId,
  });

  @override
  State<UploadAttachmentScreen> createState() =>
      _UploadAttachmentScreenState();
}

class _UploadAttachmentScreenState
    extends State<UploadAttachmentScreen> {
  final picker = ImagePicker();
  Uint8List? bytes;
  String name = '';
  bool uploading = false;

  Future<void> choose(ImageSource source) async {
    final f = await picker.pickImage(
        source: source, imageQuality: 85);
    if (f == null) return;

    final b = await f.readAsBytes();
    if (mounted) {
      setState(() {
        bytes = b;
        name = f.name;
      });
    }
  }

  Future<void> upload() async {
    if (bytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose an image first.')),
      );
      return;
    }

    setState(() => uploading = true);

    try {
      final url =
      await CloudinaryService.uploadImage(bytes!, name);

      await MedicalRecordService.instance.updateRecord(
        widget.recordId,
        {'attachmentUrl': url},
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Attachment uploaded successfully.')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      _HealthUi.page(
        'Upload Attachment',
        Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.upload_file,
                  size: 110, color: Color(0xFF079B98)),
              const SizedBox(height: 18),
              const Text(
                'Upload Report or Prescription',
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const Text('Add a photo of your report or prescription.'),
              const SizedBox(height: 26),
              _HealthUi.button(
                '▣  Choose File',
                    () => choose(ImageSource.gallery),
              ),
              const SizedBox(height: 12),
              _HealthUi.button(
                '▣  Camera',
                    () => choose(ImageSource.camera),
                outline: true,
              ),
              if (bytes != null)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text('Selected: $name'),
                ),
              const SizedBox(height: 28),
              _HealthUi.button(
                uploading ? 'Uploading...' : 'Upload',
                uploading ? null : upload,
              ),
            ],
          ),
        ),
      );
}

// ======================================================
// SCREEN 5: RECORD SAVED
// ======================================================
// SCREEN 5: RECORD SAVED
// ======================================================

class RecordSavedScreen extends StatelessWidget {
  final String ownerId;
  final String recordId;
  final String? petId;

  const RecordSavedScreen({
    super.key,
    required this.ownerId,
    required this.recordId,
    this.petId,
  });

  @override
  Widget build(BuildContext context) =>
      _HealthUi.page(
        'Record Saved',
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 105,
              ),
              const SizedBox(height: 18),
              const Text(
                'Record Saved!',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Text(
                'Your medical record has been successfully saved.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              _HealthUi.button(
                'View Timeline',
                    () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => HealthTimelineScreen(
                      ownerId: ownerId,
                      petId: petId,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _HealthUi.button(
                'Add Another Record',
                    () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddMedicalRecordScreen(
                      ownerId: ownerId,
                      petId: petId,
                    ),
                  ),
                ),
                outline: true,
              ),
            ],
          ),
        ),
      );
}
// ======================================================
// SCREEN 6: RECORD DETAILS
// ======================================================

class RecordDetailsScreen extends StatelessWidget {
  final String ownerId;
  final String recordId;

  const RecordDetailsScreen({
    super.key,
    required this.ownerId,
    required this.recordId,
  });

  @override
  Widget build(BuildContext context) =>
      _HealthUi.page(
        'Record Details',
        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('medicalRecords')
              .doc(recordId)
              .snapshots(),
          builder: (context, snap) {
            if (snap.hasError) {
              return Center(child: Text('Error: ${snap.error}'));
            }
            if (!snap.hasData) {
              return const Center(
                  child: CircularProgressIndicator());
            }
            if (!snap.data!.exists) {
              return const Center(child: Text('Record not found.'));
            }

            final d = snap.data!.data()!;
            final url = '${d['attachmentUrl'] ?? ''}';

            return ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Card(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Icon(Icons.medical_information,
                            color: pvTeal, size: 46),
                        Text(
                          '${d['recordType'] ?? 'Medical Record'}',
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold),
                        ),
                        Text(_dateText(_HealthUi.dateOf(d))),
                        const Chip(
                          label: Text('Saved'),
                          backgroundColor: Color(0xFFDDF5E1),
                        ),
                      ],
                    ),
                  ),
                ),
                Card(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _HealthUi.infoRow(
                          Icons.pets,
                          'Pet',
                          '${d['petName'] ?? 'Pet'} (${d['petType'] ?? ''})',
                        ),
                        _HealthUi.infoRow(
                          Icons.local_hospital,
                          'Vet Clinic',
                          '${d['clinic'] ?? 'Not provided'}',
                        ),
                        _HealthUi.infoRow(
                          Icons.calendar_month,
                          'Date',
                          _dateText(_HealthUi.dateOf(d)),
                        ),
                        _HealthUi.infoRow(
                          Icons.payments,
                          'Cost',
                          _HealthUi.money(d['cost']),
                        ),
                        _HealthUi.infoRow(
                          Icons.monitor_weight,
                          'Weight',
                          '${d['weight'] ?? 'Not provided'} kg',
                        ),
                        _HealthUi.infoRow(
                          Icons.notes,
                          'Notes',
                          '${d['notes'] ?? 'No notes'}',
                        ),
                      ],
                    ),
                  ),
                ),
                if (url.isNotEmpty)
                  Card(
                    color: Colors.white,
                    child: Column(
                      children: [
                        const ListTile(
                            title: Text('Receipt / Report')),
                        Image.network(
                          url,
                          height: 190,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                          const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text(
                                'Attachment preview unavailable.'),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => UploadAttachmentScreen(
                                ownerId: ownerId,
                                recordId: recordId,
                              ),
                            ),
                          ),
                          child: const Text('Replace Attachment'),
                        ),
                      ],
                    ),
                  )
                else
                  _HealthUi.button(
                    'Upload Attachment',
                        () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => UploadAttachmentScreen(
                          ownerId: ownerId,
                          recordId: recordId,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                _HealthUi.button(
                  'Edit Record',
                      () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EditRecordScreen(
                        ownerId: ownerId,
                        recordId: recordId,
                        initialData: d,
                      ),
                    ),
                  ),
                  outline: true,
                ),
                const SizedBox(height: 10),
                _HealthUi.button(
                  'Submit Correction',
                      () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SubmitCorrectionScreen(
                        ownerId: ownerId,
                        recordId: recordId,
                      ),
                    ),
                  ),
                  outline: true,
                ),
              ],
            );
          },
        ),
      );
}

// ======================================================
// SCREEN 7: EDIT RECORD
// ======================================================

class EditRecordScreen extends StatefulWidget {
  final String ownerId;
  final String recordId;
  final Map<String, dynamic> initialData;

  const EditRecordScreen({
    super.key,
    required this.ownerId,
    required this.recordId,
    required this.initialData,
  });

  @override
  State<EditRecordScreen> createState() =>
      _EditRecordScreenState();
}

class _EditRecordScreenState extends State<EditRecordScreen> {
  late final TextEditingController clinic;
  late final TextEditingController cost;
  late final TextEditingController weight;
  late final TextEditingController notes;

  late DateTime date;
  late String type;
  bool saving = false;

  @override
  void initState() {
    super.initState();

    final d = widget.initialData;

    clinic = TextEditingController(text: '${d['clinic'] ?? ''}');
    cost = TextEditingController(text: '${d['cost'] ?? ''}');
    weight = TextEditingController(text: '${d['weight'] ?? ''}');
    notes = TextEditingController(text: '${d['notes'] ?? ''}');

    date = _HealthUi.dateOf(d);
    type = '${d['recordType'] ?? 'Vaccination'}';
  }

  @override
  void dispose() {
    clinic.dispose();
    cost.dispose();
    weight.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> save() async {
    setState(() => saving = true);

    try {
      await MedicalRecordService.instance.updateRecord(
        widget.recordId,
        {
          'clinic': clinic.text.trim(),
          'cost': double.tryParse(cost.text) ?? 0,
          'weight': double.tryParse(weight.text) ?? 0,
          'notes': notes.text.trim(),
          'recordType': type,
          'date': Timestamp.fromDate(
              DateTime(date.year, date.month, date.day)),
        },
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Record updated successfully.')),
      );

      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Update failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      _HealthUi.page(
        'Edit Record',
        ListView(
          padding: const EdgeInsets.all(18),
          children: [
            DropdownButtonFormField<String>(
              value: type,
              decoration: _HealthUi.input('Record Type'),
              items: [
                'Vaccination',
                'Checkup',
                'Surgery',
                'Medication'
              ].map((v) {
                return DropdownMenuItem(
                    value: v, child: Text(v));
              }).toList(),
              onChanged: (v) =>
                  setState(() => type = v ?? type),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: clinic,
              decoration: _HealthUi.input('Vet Clinic'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now()
                      .add(const Duration(days: 365)),
                );
                if (d != null) setState(() => date = d);
              },
              icon: const Icon(Icons.calendar_month),
              label: Text(_dateText(date)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: cost,
              keyboardType:
              const TextInputType.numberWithOptions(
                  decimal: true),
              decoration: _HealthUi.input('Cost (Rs.)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: weight,
              keyboardType:
              const TextInputType.numberWithOptions(
                  decimal: true),
              decoration: _HealthUi.input('Weight (kg)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notes,
              maxLines: 3,
              decoration: _HealthUi.input('Notes'),
            ),
            const SizedBox(height: 24),
            _HealthUi.button(
              saving ? 'Updating...' : 'Update Record',
              saving ? null : save,
            ),
          ],
        ),
      );
}

// ======================================================
// SCREEN 8: SUBMIT CORRECTION
// ======================================================

class SubmitCorrectionScreen extends StatefulWidget {
  final String ownerId;
  final String recordId;

  const SubmitCorrectionScreen({
    super.key,
    required this.ownerId,
    required this.recordId,
  });

  @override
  State<SubmitCorrectionScreen> createState() =>
      _SubmitCorrectionScreenState();
}

class _SubmitCorrectionScreenState
    extends State<SubmitCorrectionScreen> {
  final message = TextEditingController();
  bool submitting = false;

  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (message.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please describe the correction.')),
      );
      return;
    }

    setState(() => submitting = true);

    try {
      await MedicalRecordService.instance.submitCorrection(
        ownerId: widget.ownerId,
        recordId: widget.recordId,
        message: message.text,
      );

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const CorrectionSubmittedScreen(),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Request failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      _HealthUi.page(
        'Submit Correction',
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.info,
                  color: Colors.blue, size: 90),
              const SizedBox(height: 18),
              const Text(
                'Request a Record Correction',
                style: TextStyle(
                    fontSize: 21, fontWeight: FontWeight.bold),
              ),
              const Text(
                'Explain which information needs to be corrected.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              TextField(
                controller: message,
                maxLines: 5,
                decoration: _HealthUi.input(
                    'Correction details'),
              ),
              const SizedBox(height: 22),
              _HealthUi.button(
                submitting ? 'Submitting...' : 'Submit Correction',
                submitting ? null : submit,
              ),
            ],
          ),
        ),
      );
}

// CORRECTION SUBMITTED SUCCESS SCREEN

class CorrectionSubmittedScreen extends StatelessWidget {
  const CorrectionSubmittedScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      _HealthUi.page(
        'Submit Correction',
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.info,
                  color: Colors.blue, size: 95),
              const SizedBox(height: 18),
              const Text(
                'Correction Submitted!',
                style: TextStyle(
                    fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'Your correction request has been submitted and is awaiting review.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              _HealthUi.button(
                'OK',
                    () => Navigator.popUntil(
                    context, (route) => route.isFirst),
              ),
            ],
          ),
        ),
      );
}
