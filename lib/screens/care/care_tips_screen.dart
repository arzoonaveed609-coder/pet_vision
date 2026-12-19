import 'package:flutter/material.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

class _Tip {
  final String title, body, pet, category;
  final IconData icon;
  const _Tip(this.title, this.body, this.pet, this.category, this.icon);
}

const _tips = <_Tip>[
  _Tip('Fresh water, always', 'Keep a clean bowl of fresh water available all day and wash it daily.', 'All', 'Nutrition', Icons.water_drop_outlined),
  _Tip('Measured meals', 'Feed measured portions on a schedule. Obesity shortens a pet’s life and strains joints.', 'All', 'Nutrition', Icons.restaurant_outlined),
  _Tip('Foods to avoid', 'Chocolate, grapes, raisins, onions, garlic and xylitol are toxic to dogs and cats.', 'All', 'Nutrition', Icons.no_food_outlined),
  _Tip('Daily walks', 'Most dogs need 30–60 minutes of exercise a day, split into two or more walks.', 'Dog', 'Exercise', Icons.directions_walk),
  _Tip('Mental games', 'Puzzle feeders and short training sessions keep dogs calm and reduce destructive habits.', 'Dog', 'Exercise', Icons.extension_outlined),
  _Tip('Play every day', 'Use wand toys for 10–15 minutes of play, twice a day, to keep indoor cats active.', 'Cat', 'Exercise', Icons.sports_esports_outlined),
  _Tip('Brush regularly', 'Brush short coats weekly and long coats every day to prevent mats and hairballs.', 'All', 'Grooming', Icons.brush_outlined),
  _Tip('Nail trimming', 'Trim nails every 3–4 weeks. Long nails can bend and hurt the paw.', 'All', 'Grooming', Icons.content_cut),
  _Tip('Dental care', 'Brush teeth 2–3 times a week with pet toothpaste. Never use human toothpaste.', 'All', 'Grooming', Icons.clean_hands_outlined),
  _Tip('Bathing dogs', 'Bathe dogs every 4–8 weeks with a dog shampoo. Over-bathing dries the skin.', 'Dog', 'Grooming', Icons.bathtub_outlined),
  _Tip('Clean litter box', 'Scoop daily and fully change litter weekly. A dirty box is a top reason cats stop using it.', 'Cat', 'Health', Icons.cleaning_services_outlined),
  _Tip('Vaccinate on time', 'Keep core vaccines up to date and record every dose in the vaccination schedule.', 'All', 'Health', Icons.vaccines_outlined),
  _Tip('Parasite control', 'Give flea, tick and worm prevention on schedule, even for indoor pets.', 'All', 'Health', Icons.bug_report_outlined),
  _Tip('Yearly check-up', 'Book a vet check-up at least once a year (twice for seniors) and log it as a medical record.', 'All', 'Health', Icons.medical_services_outlined),
  _Tip('Know the warning signs', 'Loss of appetite, vomiting, lethargy or limping for more than a day needs a vet visit.', 'All', 'Health', Icons.warning_amber_outlined),
  _Tip('Heat safety', 'Never leave a pet in a parked car and avoid walks in the hottest hours of the day.', 'All', 'Health', Icons.wb_sunny_outlined),
];

class CareTipsScreen extends StatefulWidget {
  const CareTipsScreen({super.key});
  @override
  State<CareTipsScreen> createState() => _CareTipsScreenState();
}

class _CareTipsScreenState extends State<CareTipsScreen> {
  static const filters = ['All', 'Dog', 'Cat', 'Nutrition', 'Exercise', 'Grooming', 'Health'];
  String filter = 'All';
  String query = '';

  @override
  Widget build(BuildContext context) {
    final q = query.trim().toLowerCase();
    final list = _tips.where((t) {
      final byFilter = filter == 'All' ||
          t.category == filter ||
          t.pet == filter ||
          (filter == 'Dog' && t.pet == 'All') ||
          (filter == 'Cat' && t.pet == 'All');
      final byQuery = q.isEmpty || t.title.toLowerCase().contains(q) || t.body.toLowerCase().contains(q);
      return byFilter && byQuery;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Care Tips'), centerTitle: true),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => query = v),
            decoration: const InputDecoration(hintText: 'Search tips', prefixIcon: Icon(Icons.search)),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: filters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ChoiceChip(
              label: Text(filters[i]),
              selected: filter == filters[i],
              selectedColor: pvPurple,
              labelStyle: TextStyle(color: filter == filters[i] ? Colors.white : pvInk),
              showCheckmark: false,
              onSelected: (_) => setState(() => filter = filters[i]),
            ),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const Center(child: Text('No tips match your search.'))
              : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final t = list[i];
              return Card(
                color: Colors.white, elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFECE8F4))),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    CircleAvatar(backgroundColor: pvLavender, child: Icon(t.icon, color: pvPurple)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(t.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        const SizedBox(height: 4),
                        Text(t.body, style: const TextStyle(height: 1.35)),
                        const SizedBox(height: 6),
                        Text('${t.category} • ${t.pet == 'All' ? 'All pets' : t.pet}',
                            style: const TextStyle(color: pvPurple, fontSize: 12, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ]),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}
