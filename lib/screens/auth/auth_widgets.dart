import 'package:flutter/material.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

/// Shared look for the auth screens (lavender background, paw decorations).
class AuthScaffold extends StatelessWidget {
  final Widget child;
  final bool showBack;
  const AuthScaffold({super.key, required this.child, this.showBack = false});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFEFEAFB),
    body: Stack(children: [
      Positioned(top: 50, right: 24, child: Icon(Icons.pets, size: 34, color: pvPurple.withOpacity(.18))),
      Positioned(top: 140, left: 14, child: Icon(Icons.pets, size: 26, color: pvPurple.withOpacity(.14))),
      Positioned(bottom: 40, right: 20, child: Icon(Icons.pets, size: 40, color: pvPurple.withOpacity(.14))),
      Positioned(bottom: 120, left: 20, child: Icon(Icons.pets, size: 28, color: pvPurple.withOpacity(.12))),
      SafeArea(
        child: Column(children: [
          if (showBack)
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: pvInk),
                onPressed: () => Navigator.maybePop(context),
              ),
            ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: child),
              ),
            ),
          ),
        ]),
      ),
    ]),
  );
}

class AuthLogo extends StatelessWidget {
  final double size;
  const AuthLogo({super.key, this.size = 84});
  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: pvPurple.withOpacity(.18), blurRadius: 18, offset: const Offset(0, 6))]),
    child: Icon(Icons.pets, color: pvPurple, size: size * .55),
  );
}

InputDecoration authInput(String hint, IconData icon, {Widget? suffix}) => InputDecoration(
  hintText: hint,
  prefixIcon: Icon(icon, color: pvInk),
  suffixIcon: suffix,
  filled: true,
  fillColor: Colors.white,
  contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFDCD5EE))),
  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFDCD5EE))),
  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: pvPurple, width: 1.6)),
);

class AuthButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  const AuthButton({super.key, required this.label, required this.onPressed, this.busy = false});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity, height: 52,
    child: ElevatedButton(
      onPressed: busy ? null : onPressed,
      style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF5B3FC4), foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26))),
      child: busy
          ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
          : Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
    ),
  );
}

void authSnack(BuildContext context, String text) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
