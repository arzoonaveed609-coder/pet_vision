import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pet_vision/providers/pet_profile.dart';
import 'package:pet_vision/screens/pet/pet_widgets.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

/// "Profile Updated!" and "Pet Deleted!" result pages share one layout.
class PetActionResultScreen extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title, message, buttonLabel;
  final String petImageUrl;
  final bool backToHome;

  const PetActionResultScreen._({
    required this.icon, required this.color, required this.title, required this.message,
    required this.buttonLabel, required this.petImageUrl, required this.backToHome,
  });

  factory PetActionResultScreen.updated({String petImageUrl = ''}) => PetActionResultScreen._(
      icon: Icons.check_circle, color: pvGreen, title: 'Profile Updated!',
      message: 'Your pet profile has been successfully updated.',
      buttonLabel: 'OK', petImageUrl: petImageUrl, backToHome: false);

  factory PetActionResultScreen.deleted({required String petName}) => PetActionResultScreen._(
      icon: Icons.delete_forever, color: const Color(0xFF5B3FC4), title: 'Pet Deleted!',
      message: '$petName has been successfully removed from your account.',
      buttonLabel: 'OK', petImageUrl: '', backToHome: true);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(26),
        child: Column(children: [
          const Spacer(),
          CircleAvatar(radius: 62, backgroundColor: color.withOpacity(.14), child: Icon(icon, size: 74, color: color)),
          const SizedBox(height: 24),
          Text(title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: pvInk)),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: Colors.black54)),
          if (petImageUrl.isNotEmpty) ...[
            const SizedBox(height: 22),
            PetCircleAvatar(url: petImageUrl, radius: 44),
          ],
          const Spacer(),
          SizedBox(
            width: double.infinity, height: 52,
            child: ElevatedButton(
              onPressed: () => backToHome
                  ? Navigator.of(context).popUntil((r) => r.isFirst)
                  : Navigator.pop(context),
              child: Text(buttonLabel, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
        ]),
      ),
    ),
  );
}

class DeletePetScreen extends StatefulWidget {
  final String petId, petName, imageUrl;
  const DeletePetScreen({super.key, required this.petId, required this.petName, required this.imageUrl});
  @override
  State<DeletePetScreen> createState() => _DeletePetScreenState();
}

class _DeletePetScreenState extends State<DeletePetScreen> {
  bool deleting = false;

  Future<void> _delete() async {
    setState(() => deleting = true);
    try {
      await context.read<PetProvider>().deletePet(widget.petId);
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => PetActionResultScreen.deleted(petName: widget.petName)));
    } catch (e) {
      if (mounted) {
        setState(() => deleting = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Delete Pet'), centerTitle: true),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(26),
        child: Column(children: [
          const Spacer(),
          PetCircleAvatar(url: widget.imageUrl, radius: 80),
          const SizedBox(height: 26),
          Text('Are you sure you want to delete ${widget.petName}?',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: pvInk)),
          const SizedBox(height: 10),
          const Text('This action cannot be undone. Medical and vaccination records of this pet will be removed too.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
          const Spacer(),
          Row(children: [
            Expanded(
              child: SizedBox(height: 52, child: OutlinedButton(
                onPressed: deleting ? null : () => Navigator.pop(context),
                child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w700)),
              )),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: SizedBox(height: 52, child: ElevatedButton(
                onPressed: deleting ? null : _delete,
                style: ElevatedButton.styleFrom(backgroundColor: pvRed),
                child: deleting
                    ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                    : const Text('Delete', style: TextStyle(fontWeight: FontWeight.w700)),
              )),
            ),
          ]),
        ]),
      ),
    ),
  );
}
