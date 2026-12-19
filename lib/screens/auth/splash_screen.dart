import 'package:flutter/material.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xFFEFEAFB), Color(0xFFFAF9FE)]),
      ),
      child: SafeArea(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Spacer(flex: 2),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: .6, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.elasticOut,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: Container(
              width: 120, height: 120,
              decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: pvPurple.withOpacity(.25), blurRadius: 28, offset: const Offset(0, 10))]),
              child: const Icon(Icons.pets, size: 64, color: Color(0xFF5B3FC4)),
            ),
          ),
          const SizedBox(height: 22),
          const Text('PetVision',
              style: TextStyle(fontSize: 38, fontWeight: FontWeight.w900, color: Color(0xFF5B3FC4))),
          const SizedBox(height: 6),
          const Text('Smart Care. Healthy Paws.', style: TextStyle(fontSize: 16, color: pvInk)),
          const Spacer(flex: 2),
          const SizedBox(width: 120, child: LinearProgressIndicator(color: pvPurple, backgroundColor: Color(0xFFDCD5EE), minHeight: 4)),
          const SizedBox(height: 40),
        ]),
      ),
    ),
  );
}
