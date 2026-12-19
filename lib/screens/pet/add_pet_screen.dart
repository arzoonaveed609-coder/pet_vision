import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pet_vision/providers/pet_profile.dart';
import 'package:pet_vision/screens/pet/pet_widgets.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

class AddPetScreen extends StatefulWidget {
  final User user;
  const AddPetScreen({super.key, required this.user});
  @override
  State<AddPetScreen> createState() => _AddPetScreenState();
}

class _AddPetScreenState extends State<AddPetScreen> {
  final name = TextEditingController(), age = TextEditingController(),
      breed = TextEditingController(), weight = TextEditingController(),
      about = TextEditingController();
  String type = 'Dog', gender = 'Male';
  PickedPhoto? photo;
  bool saving = false, picking = false;

  @override
  void dispose() {
    for (final c in [name, age, breed, weight, about]) { c.dispose(); }
    super.dispose();
  }

  void _msg(String t) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _pick() async {
    setState(() => picking = true);
    try {
      final p = await pickPetPhoto(context);
      if (p != null && mounted) setState(() => photo = p);
    } catch (e) {
      _msg('Image selection error: $e');
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> _save() async {
    final err = validatePetForm(name: name.text, type: type, age: age.text, weight: weight.text);
    if (err != null) return _msg(err);
    if (photo == null) return _msg('Please upload your pet photo.');
    setState(() => saving = true);
    try {
      await context.read<PetProvider>().addPet(
        ownerId: widget.user.uid,
        name: name.text, type: type, age: age.text, gender: gender,
        breed: breed.text, weight: weight.text, about: about.text,
        imageBytes: photo!.bytes, fileName: photo!.name,
      );
      if (!mounted) return;
      _msg('Pet saved successfully!');
      Navigator.pop(context);
    } catch (e) {
      _msg('Pet save error: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Add New Pet'), centerTitle: true),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      InkWell(
        onTap: saving || picking ? null : _pick,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          height: 170,
          decoration: BoxDecoration(
            color: pvLavender.withOpacity(.6),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: pvPurple.withOpacity(.4), width: 1.6),
          ),
          child: picking
              ? const Center(child: CircularProgressIndicator(color: pvPurple))
              : photo == null
              ? Column(mainAxisAlignment: MainAxisAlignment.center, children: const [
            Icon(Icons.photo_camera_outlined, size: 44, color: pvPurple),
            SizedBox(height: 8),
            Text('Upload Pet Photo', style: TextStyle(fontWeight: FontWeight.w700)),
            Text('(or choose from gallery)', style: TextStyle(fontSize: 12)),
          ])
              : ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: Stack(fit: StackFit.expand, children: [
              Image.memory(photo!.bytes, fit: BoxFit.cover),
              const Positioned(right: 10, bottom: 10,
                  child: CircleAvatar(radius: 16, backgroundColor: pvPurple,
                      child: Icon(Icons.edit, size: 16, color: Colors.white))),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 18),
      PetFormFields(
        name: name, age: age, breed: breed, weight: weight, about: about,
        type: type, gender: gender,
        onType: (v) => setState(() => type = v),
        onGender: (v) => setState(() => gender = v),
      ),
      const SizedBox(height: 22),
      SizedBox(
        height: 52,
        child: ElevatedButton(
          onPressed: saving || picking ? null : _save,
          child: saving
              ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
              : const Text('Save Pet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      ),
    ]),
  );
}
