import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pet_vision/models/pet_model.dart';
import 'package:pet_vision/providers/pet_profile.dart';
import 'package:pet_vision/screens/pet/pet_widgets.dart';
import 'package:pet_vision/screens/pet/pet_results_screen.dart';
import 'package:pet_vision/screens/vaccination/vaccination_screens.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

class EditPetScreen extends StatefulWidget {
  final PetModel pet;
  const EditPetScreen({super.key, required this.pet});
  @override
  State<EditPetScreen> createState() => _EditPetScreenState();
}

class _EditPetScreenState extends State<EditPetScreen> {
  late final name = TextEditingController(text: widget.pet.name);
  late final age = TextEditingController(text: widget.pet.age);
  late final breed = TextEditingController(text: widget.pet.breed);
  late final weight = TextEditingController(text: widget.pet.weight);
  late final about = TextEditingController(text: widget.pet.about);
  late String type = widget.pet.type;
  late String gender = widget.pet.gender;
  PickedPhoto? newPhoto;
  bool saving = false;

  @override
  void dispose() {
    for (final c in [name, age, breed, weight, about]) { c.dispose(); }
    super.dispose();
  }

  void _msg(String t) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _pick() async {
    try {
      final p = await pickPetPhoto(context);
      if (p != null && mounted) setState(() => newPhoto = p);
    } catch (e) {
      _msg('Image selection error: $e');
    }
  }

  Future<void> _save() async {
    final err = validatePetForm(name: name.text, type: type, age: age.text, weight: weight.text);
    if (err != null) return _msg(err);
    setState(() => saving = true);
    try {
      await context.read<PetProvider>().updatePet(
        widget.pet.id,
        {
          'name': name.text.trim(),
          'type': type,
          'age': age.text.trim(),
          'breed': breed.text.trim(),
          'weight': weight.text.trim(),
          'gender': gender,
          'about': about.text.trim(),
        },
        imageBytes: newPhoto?.bytes,
        fileName: newPhoto?.name,
      );
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => PetActionResultScreen.updated(petImageUrl: widget.pet.imageUrl)));
    } catch (e) {
      _msg('Update failed: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Edit Pet Profile'), centerTitle: true),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      Center(
        child: GestureDetector(
          onTap: saving ? null : _pick,
          child: Stack(children: [
            newPhoto != null
                ? Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: pvPurple.withOpacity(.45), width: 3)),
                child: CircleAvatar(radius: 62, backgroundImage: MemoryImage(newPhoto!.bytes)))
                : PetCircleAvatar(url: widget.pet.imageUrl, radius: 62),
            const Positioned(right: 2, bottom: 2,
                child: CircleAvatar(radius: 18, backgroundColor: pvPurple,
                    child: Icon(Icons.photo_camera, size: 18, color: Colors.white))),
          ]),
        ),
      ),
      const SizedBox(height: 18),
      PetFormFields(
        name: name, age: age, breed: breed, weight: weight, about: about,
        type: type, gender: gender,
        onType: (v) => setState(() => type = v),
        onGender: (v) => setState(() => gender = v),
      ),
      const SizedBox(height: 12),
      Card(
        elevation: 0, color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFDCD5EE))),
        child: ListTile(
          leading: const Icon(Icons.vaccines_outlined, color: pvPurple),
          title: const Text('Vaccination'),
          subtitle: const Text('Managed in the vaccination schedule'),
          trailing: VaccinationStatusText(petId: widget.pet.id),
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => VaccinationScheduleScreen(petId: widget.pet.id))),
        ),
      ),
      const SizedBox(height: 18),
      SizedBox(
        height: 52,
        child: ElevatedButton(
          onPressed: saving ? null : _save,
          child: saving
              ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
              : const Text('Update Profile', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      ),
    ]),
  );
}
