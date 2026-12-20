
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:pet_vision/providers/pet_profile.dart';
import 'package:pet_vision/screens/pet/pet_widgets.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

class AddPetScreen extends StatefulWidget {
  final User user;

  const AddPetScreen({
    super.key,
    required this.user,
  });

  @override
  State<AddPetScreen> createState() => _AddPetScreenState();
}

class _AddPetScreenState extends State<AddPetScreen> {
  final name = TextEditingController();
  final age = TextEditingController();
  final breed = TextEditingController();
  final weight = TextEditingController();
  final about = TextEditingController();

  String type = 'Dog';
  String gender = 'Male';

  PickedPhoto? photo;

  bool saving = false;
  bool picking = false;

  @override
  void dispose() {
    name.dispose();
    age.dispose();
    breed.dispose();
    weight.dispose();
    about.dispose();

    super.dispose();
  }

  void _msg(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _pick() async {
    if (saving || picking) return;

    setState(() => picking = true);

    try {
      final selectedPhoto = await pickPetPhoto(context);

      if (selectedPhoto != null && mounted) {
        setState(() => photo = selectedPhoto);
      }
    } catch (e) {
      _msg('Image selection error: $e');
    } finally {
      if (mounted) {
        setState(() => picking = false);
      }
    }
  }

  Future<void> _save() async {
    if (saving || picking) return;

    // Validate pet name.
    final petName = name.text.trim();

    if (petName.isEmpty) {
      return _msg('Please enter your pet name.');
    }

    // Validate age as a whole number.
    final ageValue = int.tryParse(age.text.trim());

    if (ageValue == null || ageValue < 0) {
      return _msg('Age must be a valid number.');
    }

    // Validate weight as a decimal number.
    final weightValue = double.tryParse(weight.text.trim());

    if (weightValue == null ||
        !weightValue.isFinite ||
        weightValue <= 0) {
      return _msg('Please enter a valid pet weight.');
    }

    // Validate remaining form fields.
    final err = validatePetForm(
      name: petName,
      type: type,
      age: age.text.trim(),
      weight: weight.text.trim(),
    );

    if (err != null) {
      return _msg(err);
    }

    // Validate pet photo.
    if (photo == null) {
      return _msg('Please upload your pet photo.');
    }

    setState(() => saving = true);

    try {
      await context.read<PetProvider>().addPet(
        ownerId: widget.user.uid,
        name: petName,
        type: type,

        // Send a normalized numeric string.
        age: ageValue.toString(),

        gender: gender,
        breed: breed.text.trim(),

        // Send a normalized numeric string.
        weight: weightValue.toString(),

        about: about.text.trim(),
        imageBytes: photo!.bytes,
        fileName: photo!.name,
      );

      if (!mounted) return;

      _msg('Pet saved successfully!');

      Navigator.pop(context);
    } catch (e) {
      _msg('Pet save error: $e');
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add New Pet'),
        centerTitle: true,
      ),

      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [

          // Pet image upload.
          InkWell(
            onTap: saving || picking ? null : _pick,
            borderRadius: BorderRadius.circular(20),

            child: Container(
              height: 170,

              decoration: BoxDecoration(
                color: pvLavender.withOpacity(.6),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: pvPurple.withOpacity(.4),
                  width: 1.6,
                ),
              ),

              child: picking
                  ? const Center(
                child: CircularProgressIndicator(
                  color: pvPurple,
                ),
              )

                  : photo == null
                  ? const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.photo_camera_outlined,
                    size: 44,
                    color: pvPurple,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Upload Pet Photo',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '(or choose from gallery)',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              )

                  : ClipRRect(
                borderRadius: BorderRadius.circular(19),

                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.memory(
                      photo!.bytes,
                      fit: BoxFit.cover,
                    ),

                    const Positioned(
                      right: 10,
                      bottom: 10,
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: pvPurple,
                        child: Icon(
                          Icons.edit,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Pet form fields.
          PetFormFields(
            name: name,
            age: age,
            breed: breed,
            weight: weight,
            about: about,

            type: type,
            gender: gender,

            onType: (value) {
              setState(() => type = value);
            },

            onGender: (value) {
              setState(() => gender = value);
            },
          ),

          const SizedBox(height: 22),

          // Save button.
          SizedBox(
            height: 52,

            child: ElevatedButton(
              onPressed: saving || picking ? null : _save,

              child: saving
                  ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )

                  : const Text(
                'Save Pet',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
