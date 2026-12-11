
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FoodPlanResultScreen extends StatefulWidget {
  final String petId;
  final String petName;
  final String species;
  final String breed;
  final double age;
  final String ageUnit;
  final double weight;
  final String gender;
  final String activity;
  final List<String> conditions;
  final String allergies;
  final String additionalNotes;
  final Map<String, dynamic> foodPlan;

  const FoodPlanResultScreen({
    super.key,
    required this.petId,
    required this.petName,
    required this.species,
    required this.breed,
    required this.age,
    required this.ageUnit,
    required this.weight,
    required this.gender,
    required this.activity,
    required this.conditions,
    required this.allergies,
    required this.additionalNotes,
    required this.foodPlan,
  });

  @override
  State<FoodPlanResultScreen> createState() =>
      _FoodPlanResultScreenState();
}

class _FoodPlanResultScreenState
    extends State<FoodPlanResultScreen> {

  static const purple = Color(0xFF7652C8);
  static const lavender = Color(0xFFF0EBFA);
  static const ink = Color(0xFF29243A);

  bool saving = false;

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: purple,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  List<String> asList(dynamic value) {
    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }

    if (value is String && value.trim().isNotEmpty) {
      return [value];
    }

    if (value is Map) {
      return value.entries
          .map((e) => '${e.key}: ${e.value}')
          .toList();
    }

    return [];
  }

  Future<void> savePlan() async {
    if (saving) return;

    setState(() => saving = true);

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Please login first.');
      }

      await FirebaseFirestore.instance
          .collection('foodPlans')
          .add({
        'ownerId': user.uid,
        'petId': widget.petId,
        'petName': widget.petName,
        'species': widget.species,
        'breed': widget.breed,
        'age': widget.age,
        'ageUnit': widget.ageUnit,
        'weight': widget.weight,
        'gender': widget.gender,
        'activityLevel': widget.activity,
        'healthConditions': widget.conditions,
        'allergies': widget.allergies,
        'additionalNotes': widget.additionalNotes,
        'foodPlan': widget.foodPlan,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      showMessage('Food plan saved successfully!');
    } catch (e) {
      if (mounted) {
        showMessage('Unable to save plan: $e');
      }
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  Widget heading(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13, top: 22),
      child: Row(
        children: [
          Icon(icon, color: purple, size: 23),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: ink,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget resultSection(
      String title,
      dynamic value,
      IconData icon,
      ) {
    final items = asList(value);

    if (items.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: lavender),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: purple, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: ink,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...items.map(
                (item) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.circle,
                    size: 7,
                    color: purple,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item,
                      style: const TextStyle(
                        height: 1.5,
                        color: ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget scheduleSection() {
    final schedule = widget.foodPlan['feedingSchedule'];

    if (schedule is! List || schedule.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: lavender),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Daily Feeding Timetable',
            style: TextStyle(
              color: ink,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 17),
          ...schedule.map((meal) {
            if (meal is! Map) {
              return const SizedBox.shrink();
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 17),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    backgroundColor: lavender,
                    child: Icon(
                      Icons.restaurant,
                      color: purple,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          meal['time']?.toString() ?? 'Meal time',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          meal['food']?.toString() ?? '',
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Quantity: ${meal['quantity'] ?? 'Not specified'}',
                          style: const TextStyle(
                            color: purple,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (meal['notes'] != null)
                          Text(
                            meal['notes'].toString(),
                            style: const TextStyle(
                              color: Colors.black54,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.foodPlan;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FE),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF9FE),
        elevation: 0,
        title: const Text(
          'AI Nutrition Report',
          style: TextStyle(
            color: ink,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(19),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF7652C8),
                    Color(0xFF9A7BE0),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.auto_awesome,
                    color: Colors.white,
                    size: 32,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Personalized Food Plan',
                    style: TextStyle(
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    plan['summary']?.toString() ??
                        'Your nutrition report is ready.',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      height: 1.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    'Pet: ${widget.petName}',
                    style: const TextStyle(
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Species: ${widget.species}',
                    style: const TextStyle(
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Breed: ${widget.breed}',
                    style: const TextStyle(
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Age: ${widget.age} ${widget.ageUnit}',
                    style: const TextStyle(
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Weight: ${widget.weight} kg',
                    style: const TextStyle(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Divider(color: Colors.white38),
                  Text(
                    'Estimated Daily Calories: '
                        '${plan['dailyCalories'] ?? 'Not specified'}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            heading(
              'Daily Feeding Schedule',
              Icons.schedule,
            ),
            scheduleSection(),

            heading(
              'Nutrition Recommendations',
              Icons.restaurant_menu,
            ),
            resultSection(
              'Recommended Foods',
              plan['recommendedFoods'],
              Icons.restaurant,
            ),

            resultSection(
              'Foods to Avoid',
              plan['foodsToAvoid'],
              Icons.block_outlined,
            ),

            heading(
              'Feeding & Health Guidance',
              Icons.health_and_safety,
            ),
            resultSection(
              'Feeding Guidance',
              plan['feedingGuidance'],
              Icons.restaurant_menu,
            ),

            resultSection(
              'Hydration Guidance',
              plan['hydration'],
              Icons.water_drop_outlined,
            ),

            resultSection(
              'Veterinary Advice',
              plan['vetAdvice'],
              Icons.medical_services_outlined,
            ),

            resultSection(
              'Important Limitations',
              plan['limitations'],
              Icons.info_outline,
            ),

            const SizedBox(height: 15),

            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: saving ? null : savePlan,
                icon: saving
                    ? const SizedBox(
                  height: 19,
                  width: 19,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
                    : const Icon(Icons.bookmark_outline),
                label: Text(
                  saving ? 'Saving...' : 'Save Food Plan',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: purple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 15),

            const Text(
              'This AI-generated plan provides general '
                  'nutritional guidance and is not a veterinary '
                  'prescription. Consult a veterinarian before '
                  'making dietary changes, especially for pets '
                  'with medical conditions.',
              style: TextStyle(
                color: Colors.black54,
                fontSize: 12,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }
}
