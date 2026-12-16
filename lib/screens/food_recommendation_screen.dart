import 'package:provider/provider.dart';
import 'package:pet_vision/providers/ai_analysis_provider.dart';
import 'food_plan_result_screen.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pet_vision/services/ai_analysis_service.dart';

class FoodRecommendationScreen extends StatefulWidget {
  const FoodRecommendationScreen({super.key});

  @override
  State<FoodRecommendationScreen> createState() =>
      _FoodRecommendationScreenState();
}

class _FoodRecommendationScreenState
    extends State<FoodRecommendationScreen> {
  static const purple = Color(0xFF7652C8);
  static const lavender = Color(0xFFF0EBFA);
  static const ink = Color(0xFF29243A);

  final breedController = TextEditingController();
  final ageController = TextEditingController();
  final weightController = TextEditingController();
  final allergyController = TextEditingController();
  final notesController = TextEditingController();

  String? selectedPetId;
  String? selectedPetName;
  String species = 'Dog';
  String activity = 'Moderate';
  String gender = 'Not specified';
  String ageUnit = 'Years';

  final List<String> conditions = [];
  final List<String> availableConditions = [
    'Healthy / No known issue',
    'Overweight',
    'Underweight',
    'Skin Allergy',
    'Digestive Problems',
    'Kidney Problems',
    'Diabetes',
    'Other',
  ];

  bool loading = false;
  Map<String, dynamic>? foodPlan;
  String? errorMessage;

  bool get busy => loading;

  @override
  void dispose() {
    breedController.dispose();
    ageController.dispose();
    weightController.dispose();
    allergyController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> generatePlan() async {
    FocusScope.of(context).unfocus();

    if (selectedPetId == null || selectedPetName == null) {
      showMessage('Please select your pet.');
      return;
    }

    if (breedController.text.trim().isEmpty) {
      showMessage('Please enter your pet breed.');
      return;
    }

    final age = parsePositiveNumber(ageController.text);
    final weight = parsePositiveNumber(weightController.text);

    if (age == null) {
      showMessage('Please enter a valid age.');
      return;
    }

    if (weight == null) {
      showMessage('Please enter a valid weight in KG.');
      return;
    }

    if (conditions.isEmpty) {
      showMessage('Please select a health condition.');
      return;
    }

    setState(() {
      loading = true;
      errorMessage = null;
    });

    try {
      final result = await context.read<AIAnalysisProvider>().generateFoodPlan(
        petId: selectedPetId!,
        petName: selectedPetName!,
        species: species,
        breed: breedController.text.trim(),
        age: age,
        ageUnit: ageUnit,
        weight: weight,
        gender: gender,
        activityLevel: activity,
        healthConditions: conditions,
        allergies: allergyController.text.trim(),
        additionalNotes: notesController.text.trim(),
      );

      if (!mounted) return;

      if (result.isEmpty) {
        throw Exception('No food recommendation received.');
      }

      setState(() {
        loading = false;
      });

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => FoodPlanResultScreen(
            petId: selectedPetId!,
            petName: selectedPetName!,
            species: species,
            breed: breedController.text.trim(),
            age: age,
            ageUnit: ageUnit,
            weight: weight,
            gender: gender,
            activity: activity,
            conditions: List<String>.from(conditions),
            allergies: allergyController.text.trim(),
            additionalNotes: notesController.text.trim(),
            foodPlan: result,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        errorMessage = e.toString().replaceFirst('Exception: ', '');
      });

      showMessage(errorMessage!);
    }
  }

  Future<void> savePlan() async {
    if (foodPlan == null || selectedPetId == null) return;

    final age = parsePositiveNumber(ageController.text);
    final weight = parsePositiveNumber(weightController.text);

    if (age == null || weight == null) {
      showMessage('Please check Age and Weight again.');
      return;
    }

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Please login first.');
      }

      await FirebaseFirestore.instance.collection('foodPlans').add({
        'ownerId': user.uid,
        'petId': selectedPetId,
        'petName': selectedPetName,
        'species': species,
        'breed': breedController.text.trim(),
        'age': age,
        'ageUnit': ageUnit,
        'weight': weight,
        'gender': gender,
        'activityLevel': activity,
        'healthConditions': conditions,
        'allergies': allergyController.text.trim(),
        'foodPlan': foodPlan,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      showMessage('Food plan saved successfully!');
    } catch (e) {
      if (mounted) {
        showMessage('Unable to save plan: $e');
      }
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: purple,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget heading(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 22),
      child: Row(
        children: [
          Icon(icon, color: purple),
          const SizedBox(width: 9),
          Text(
            text,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget field(
      String label,
      TextEditingController controller, {
        String? hint,
        TextInputType keyboard = TextInputType.text,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  Widget dropdown(
      String label,
      String value,
      List<String> options,
      ValueChanged<String?> onChanged,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: DropdownButtonFormField<String>(
        value: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        items: options.map((item) {
          return DropdownMenuItem(
            value: item,
            child: Text(item),
          );
        }).toList(),
        onChanged: busy ? null : onChanged,
      ),
    );
  }
  double? parsePositiveNumber(String value) {
    final normalized = value.trim().replaceAll(',', '.');

    if (!RegExp(r'^(?:\d+(?:\.\d*)?|\.\d+)$')
        .hasMatch(normalized)) {
      return null;
    }

    final number = double.tryParse(normalized);

    if (number == null ||
        !number.isFinite ||
        number <= 0) {
      return null;
    }

    return number;
  }
  List<String> asList(dynamic value) {
    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }
    if (value is String && value.trim().isNotEmpty) {
      return [value];
    }
    return [];
  }

  Widget resultSection(String title, dynamic value, IconData icon) {
    final items = asList(value);

    if (items.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(16),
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
              Icon(icon, color: purple),
              const SizedBox(width: 9),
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
          const SizedBox(height: 12),
          ...items.map((item) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.circle, size: 7, color: purple),
                const SizedBox(width: 9),
                Expanded(child: Text(item)),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget scheduleSection() {
    final schedule = foodPlan?['feedingSchedule'];

    if (schedule is! List || schedule.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(16),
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
              fontSize: 17,
              color: ink,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          ...schedule.map((meal) {
            if (meal is! Map) return const SizedBox.shrink();

            return Padding(
              padding: const EdgeInsets.only(bottom: 15),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    backgroundColor: lavender,
                    child: Icon(Icons.restaurant, color: purple),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          meal['time']?.toString() ?? 'Meal time',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(meal['food']?.toString() ?? ''),
                        Text(
                          'Quantity: ${meal['quantity'] ?? 'Not specified'}',
                          style: const TextStyle(color: purple),
                        ),
                        if (meal['notes'] != null)
                          Text(
                            meal['notes'].toString(),
                            style: const TextStyle(color: Colors.black54),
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

  Widget reportCard() {
    if (foodPlan == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        heading('AI Nutrition Report', Icons.auto_awesome),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF7652C8), Color(0xFF9A7BE0)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Personalized Food Plan',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 8),
              Text(
                foodPlan!['summary']?.toString() ??
                    'Your personalized nutrition report is ready.',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  height: 1.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Estimated daily calories: ${foodPlan!['dailyCalories'] ?? 'Not specified'}',
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        scheduleSection(),
        const SizedBox(height: 14),
        resultSection(
          'Recommended Foods',
          foodPlan!['recommendedFoods'],
          Icons.restaurant_menu,
        ),
        resultSection(
          'Foods to Avoid',
          foodPlan!['foodsToAvoid'],
          Icons.block_outlined,
        ),
        resultSection(
          'Feeding Guidance',
          foodPlan!['feedingGuidance'],
          Icons.schedule,
        ),
        resultSection(
          'Hydration Guidance',
          foodPlan!['hydration'],
          Icons.water_drop_outlined,
        ),
        resultSection(
          'Veterinary Advice',
          foodPlan!['vetAdvice'],
          Icons.medical_services_outlined,
        ),
        resultSection(
          'Important Limitations',
          foodPlan!['limitations'],
          Icons.info_outline,
        ),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: savePlan,
            icon: const Icon(Icons.bookmark_outline),
            label: const Text('Save Food Plan'),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'This AI-generated plan is general nutritional guidance, not a veterinary prescription. Confirm calorie targets and special diets with a veterinarian, especially for pets with medical conditions.',
          style: TextStyle(
            color: Colors.black54,
            fontSize: 12,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please login first.')),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FE),
      appBar: AppBar(
        title: const Text(
          'AI Food Recommendation',
          style: TextStyle(fontWeight: FontWeight.bold, color: ink),
        ),
        backgroundColor: const Color(0xFFFAF9FE),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('pets')
            .where('ownerId', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Unable to load pets.'));
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: purple),
            );
          }

          final pets = snapshot.data!.docs;

          if (pets.isEmpty) {
            return const Center(
              child: Text('Please add a pet profile first.'),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(19),
                  decoration: BoxDecoration(
                    color: lavender,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.restaurant, color: purple, size: 34),
                      SizedBox(height: 10),
                      Text(
                        'Smart Pet Nutrition Planner',
                        style: TextStyle(
                          color: ink,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Get personalized food recommendations and a daily feeding schedule for your pet.',
                        style: TextStyle(color: Colors.black54, height: 1.5),
                      ),
                    ],
                  ),
                ),

                heading('Select Your Pet', Icons.pets),
                DropdownButtonFormField<String>(
                  value: pets.any((p) => p.id == selectedPetId)
                      ? selectedPetId
                      : null,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Choose pet',
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: pets.map((pet) {
                    return DropdownMenuItem(
                      value: pet.id,
                      child: Text(pet.data()['name']?.toString() ?? 'Pet'),
                    );
                  }).toList(),
                  onChanged: busy
                      ? null
                      : (id) {
                    if (id == null) return;
                    final pet = pets.firstWhere((p) => p.id == id);
                    final data = pet.data();
                    final type =
                        data['type']?.toString().toLowerCase() ?? 'dog';

                    setState(() {
                      selectedPetId = id;
                      selectedPetName =
                          data['name']?.toString() ?? 'Pet';
                      species = type.contains('cat')
                          ? 'Cat'
                          : type.contains('dog')
                          ? 'Dog'
                          : 'Other';
                      foodPlan = null;
                      errorMessage = null;
                    });
                  },
                ),

                heading('Pet Details', Icons.badge_outlined),
                dropdown('Species', species,
                    ['Dog', 'Cat', 'Rabbit', 'Bird', 'Other'],
                        (v) => setState(() => species = v!)),
                field('Breed', breedController, hint: 'e.g. Golden Retriever'),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: field(
                        'Age',
                        ageController,
                        keyboard: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: dropdown(
                        'Unit',
                        ageUnit,
                        ['Years', 'Months'],
                            (v) => setState(() => ageUnit = v!),
                      ),
                    ),
                  ],
                ),
                field(
                  'Weight (kg)',
                  weightController,
                  hint: 'e.g. 12.5',
                  keyboard: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
                dropdown('Gender', gender,
                    ['Not specified', 'Male', 'Female'],
                        (v) => setState(() => gender = v!)),
                dropdown('Activity Level', activity,
                    ['Low', 'Moderate', 'High'],
                        (v) => setState(() => activity = v!)),

                heading('Health Conditions', Icons.health_and_safety),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Wrap(
                    spacing: 7,
                    runSpacing: 5,
                    children: availableConditions.map((condition) {
                      final selected = conditions.contains(condition);
                      return FilterChip(
                        label: Text(condition),
                        selected: selected,
                        selectedColor: lavender,
                        checkmarkColor: purple,
                        onSelected: busy
                            ? null
                            : (value) {
                          setState(() {
                            if (value) {
                              conditions.add(condition);
                            } else {
                              conditions.remove(condition);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),

                heading('Additional Information', Icons.info_outline),
                field(
                  'Food Allergies',
                  allergyController,
                  hint: 'e.g. Chicken, dairy, wheat or none',
                ),
                field(
                  'Other Health Details',
                  notesController,
                  hint: 'Enter any additional information',
                ),

                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: busy ? null : generatePlan,
                    icon: const Icon(Icons.auto_awesome),
                    label: Text(
                      busy ? 'Generating Food Plan...' : 'Generate AI Food Plan',
                    ),
                  ),
                ),

                if (busy) ...[
                  const SizedBox(height: 18),
                  const Center(
                    child: CircularProgressIndicator(color: purple),
                  ),
                  const SizedBox(height: 8),
                  const Center(
                    child: Text('AI is preparing your pet nutrition plan...'),
                  ),
                ],

                if (errorMessage != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    errorMessage!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ],


              ],
            ),
          );
        },
      ),
    );
  }
}
