import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pet_vision/models/vaccination_model.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

const petTypes = ['Dog', 'Cat', 'Bird', 'Rabbit', 'Hamster', 'Fish', 'Other'];
const petGenders = ['Male', 'Female'];

/// Dropdown items = standard list + the current value if it is something custom,
/// so an older pet saved with free text never crashes the dropdown.
List<String> withCurrent(List<String> base, String current) =>
    current.isEmpty || base.contains(current) ? base : [...base, current];

class PickedPhoto {
  final Uint8List bytes;
  final String name;
  const PickedPhoto(this.bytes, this.name);
}

/// Bottom sheet (camera / gallery) -> compress to <= ~1 MB -> bytes.
Future<PickedPhoto?> pickPetPhoto(BuildContext context) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (_) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: 8),
        ListTile(
          leading: const Icon(Icons.photo_camera_outlined, color: pvPurple),
          title: const Text('Take a photo'),
          onTap: () => Navigator.pop(context, ImageSource.camera),
        ),
        ListTile(
          leading: const Icon(Icons.photo_library_outlined, color: pvPurple),
          title: const Text('Choose from gallery'),
          onTap: () => Navigator.pop(context, ImageSource.gallery),
        ),
      ]),
    ),
  );
  if (source == null) return null;
  final file = await ImagePicker().pickImage(source: source);
  if (file == null) return null;
  final raw = await file.readAsBytes();
  Uint8List ready = raw;
  if (!kIsWeb) {
    for (final c in const [
      {'w': 1600, 'q': 75}, {'w': 1280, 'q': 65}, {'w': 1024, 'q': 50},
    ]) {
      ready = await FlutterImageCompress.compressWithList(raw,
          minWidth: c['w']!, minHeight: c['w']!, quality: c['q']!,
          format: CompressFormat.jpeg, keepExif: false);
      if (ready.length <= 1024 * 1024) break;
    }
    if (ready.isEmpty) throw Exception('Image compression failed.');
  }
  return PickedPhoto(ready, 'pet_${DateTime.now().millisecondsSinceEpoch}.jpg');
}

/// Derives "Up to Date / Due Soon / Overdue / No Records" from the pet's vaccinations.
String vaccinationStatusOf(List<VaccinationRecord> list) {
  if (list.isEmpty) return 'No Records';
  if (list.any((v) => v.dueSoon)) return 'Due Soon';
  final done = list.where((v) => !v.isUpcoming).toList();
  if (done.isEmpty) return 'Upcoming';
  done.sort((a, b) => b.date.compareTo(a.date));
  return DateTime.now().difference(done.first.date).inDays <= 365 ? 'Up to Date' : 'Overdue';
}

class VaccinationStatusText extends StatelessWidget {
  final String petId;
  const VaccinationStatusText({super.key, required this.petId});

  @override
  Widget build(BuildContext context) => StreamBuilder<List<VaccinationRecord>>(
    stream: VaccinationService.watch(petId),
    builder: (context, snap) {
      if (!snap.hasData) return const Text('…');
      final s = vaccinationStatusOf(snap.data!);
      final ok = s == 'Up to Date';
      final color = ok ? pvGreen : (s == 'Overdue' ? pvRed : (s == 'Due Soon' ? pvOrange : Colors.black54));
      return Row(mainAxisSize: MainAxisSize.min, children: [
        Text(s, style: TextStyle(fontWeight: FontWeight.w700, color: color)),
        const SizedBox(width: 6),
        Icon(ok ? Icons.check_circle : Icons.info_outline, size: 18, color: color),
      ]);
    },
  );
}

class PetCircleAvatar extends StatelessWidget {
  final String url;
  final double radius;
  const PetCircleAvatar({super.key, required this.url, this.radius = 70});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: pvPurple.withOpacity(.45), width: 3)),
    child: CircleAvatar(
      radius: radius,
      backgroundColor: pvLavender,
      backgroundImage: url.isNotEmpty ? NetworkImage(url) : null,
      child: url.isEmpty ? Icon(Icons.pets, color: pvPurple, size: radius * .8) : null,
    ),
  );
}

/// Shared "Pet Name / Type / Age / Breed / Gender / Weight / About" form fields
/// used by Add Pet and Edit Pet so both screens behave identically.
class PetFormFields extends StatelessWidget {
  final TextEditingController name, age, breed, weight, about;
  final String type, gender;
  final ValueChanged<String> onType, onGender;
  const PetFormFields({
    super.key,
    required this.name, required this.age, required this.breed,
    required this.weight, required this.about,
    required this.type, required this.gender,
    required this.onType, required this.onGender,
  });

  InputDecoration _d(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: pvPurple),
    filled: true, fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFDCD5EE))),
  );

  @override
  Widget build(BuildContext context) => Column(children: [
    TextField(controller: name, textCapitalization: TextCapitalization.words, decoration: _d('Pet Name', Icons.pets)),
    const SizedBox(height: 12),
    DropdownButtonFormField<String>(
      value: type.isEmpty ? null : type,
      decoration: _d('Pet Type', Icons.category_outlined),
      items: withCurrent(petTypes, type).map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
      onChanged: (v) { if (v != null) onType(v); },
    ),
    const SizedBox(height: 12),
    Row(children: [
      Expanded(child: TextField(controller: age, keyboardType: TextInputType.number, decoration: _d('Age (years)', Icons.cake_outlined))),
      const SizedBox(width: 12),
      Expanded(child: TextField(controller: weight, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: _d('Weight (kg)', Icons.monitor_weight_outlined))),
    ]),
    const SizedBox(height: 12),
    TextField(controller: breed, textCapitalization: TextCapitalization.words, decoration: _d('Breed', Icons.workspace_premium_outlined)),
    const SizedBox(height: 12),
    DropdownButtonFormField<String>(
      value: gender.isEmpty ? null : gender,
      decoration: _d('Gender', Icons.wc_outlined),
      items: withCurrent(petGenders, gender).map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
      onChanged: (v) { if (v != null) onGender(v); },
    ),
    const SizedBox(height: 12),
    TextField(controller: about, maxLines: 3, textCapitalization: TextCapitalization.sentences, decoration: _d('About Pet (optional)', Icons.notes_outlined)),
  ]);
}

/// Returns an error message or null if the pet form is valid.
String? validatePetForm({required String name, required String type, required String age, required String weight}) {
  if (name.trim().isEmpty) return 'Please enter the pet name.';
  if (type.trim().isEmpty) return 'Please choose the pet type.';
  if (age.trim().isNotEmpty && (double.tryParse(age.trim()) == null || double.parse(age.trim()) < 0)) {
    return 'Age must be a valid number.';
  }
  if (weight.trim().isNotEmpty && (double.tryParse(weight.trim()) == null || double.parse(weight.trim()) <= 0)) {
    return 'Weight must be a valid number.';
  }
  return null;
}
