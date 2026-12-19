import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/services/plan_ideas.dart';
import 'package:tripso/shared/localization/app_locale.dart';

/// One day in a city, budget/free/top-3/mood/open-now ideas and city
/// comparison — all from real stored places, prices and hours.
class PlanIdeasScreen extends StatefulWidget {
  const PlanIdeasScreen({super.key});
  static const String routeName = 'PlanIdeasScreen';
  @override
  State<PlanIdeasScreen> createState() => _PlanIdeasScreenState();
}

class _PlanIdeasScreenState extends State<PlanIdeasScreen> {
  String _mode = 'One day';
  final _hours = TextEditingController(text: '6');
  final _budget = TextEditingController(text: '1000');
  String? _compareA;
  String? _compareB;

  static const _modes = [
    'One day',
    'Free',
    'Top 3',
    'Open now',
    'History',
    'Nature',
    'Food',
    'Adventure',
    'Photo',
  ];

  List<PlaceModel> _results(TripsoNotifier tripso) {
    final places = <String, PlaceModel>{};
    for (final p in [...tripso.place, ...tripso.popularPlace]) {
      places[p.pId] = p;
    }
    final all = places.values.toList();
    return switch (_mode) {
      'Free' => PlanIdeas.freePlaces(all),
      'Top 3' => PlanIdeas.topThree(all),
      'Open now' =>
        all.where((p) => PlanIdeas.isOpenNow(p, DateTime.now())).toList(),
      'History' ||
      'Nature' ||
      'Food' ||
      'Adventure' ||
      'Photo' => PlanIdeas.moodRoute(all, _mode),
      _ => PlanIdeas.oneDay(
        all,
        hours: double.tryParse(_hours.text) ?? 6,
        budget: double.tryParse(_budget.text) ?? 1000,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'أفكار خطة' : 'Plan ideas')),
      body: Consumer(
        builder: (context, ref, child) {
          ref.watch(tripsoProvider);
          final tripso = ref.watch(tripsoProvider.notifier);
          final results = _results(tripso);
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // One elegant scrollable row — never wraps.
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final mode in _modes)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          avatar: const Icon(Icons.explore_outlined, size: 18),
                          label: Text(switch (mode) {
                            'One day' => context.tr('mode_one_day'),
                            'Free' => context.tr('mode_free'),
                            'Top 3' => context.tr('mode_top3'),
                            'Open now' => context.tr('mode_open_now'),
                            'Photo' => context.tr('mode_photo'),
                            _ => context.tr('filter_$mode'),
                          }),
                          selected: _mode == mode,
                          onSelected: (_) => setState(() => _mode = mode),
                        ),
                      ),
                  ],
                ),
              ),
              if (_mode == 'One day') ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _hours,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: ar ? 'ساعات' : 'Hours',
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _budget,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: ar ? 'الميزانية' : 'Budget',
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              if (results.isEmpty)
                Text(
                  ar
                      ? 'مفيش نتائج من البيانات الحالية. افتح مدينة الأول عشان أماكنها تتحمل.'
                      : 'No results from loaded data yet. Open a city first so its places load.',
                ),
              for (final p in results)
                ListTile(
                  leading: const Icon(Icons.change_history_outlined),
                  title: Text(p.name),
                  // location may be a Maps URL — never show it raw.
                  subtitle: Text(
                    [
                      if (!p.location.trim().toLowerCase().startsWith('http'))
                        p.location,
                      p.tickets,
                      '★ ${p.rate}',
                    ].where((s) => s.trim().isNotEmpty).join(' · '),
                  ),
                ),
              const Divider(height: 40),
              Text(
                ar ? 'قارن مدينتين' : 'Compare two cities',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _cityPicker(
                      tripso,
                      _compareA,
                      (v) => setState(() => _compareA = v),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _cityPicker(
                      tripso,
                      _compareB,
                      (v) => setState(() => _compareB = v),
                    ),
                  ),
                ],
              ),
              if (_compareA != null && _compareB != null) ...[
                const SizedBox(height: 12),
                for (final name in [_compareA!, _compareB!])
                  Builder(
                    builder: (context) {
                      final city = tripso.city.firstWhere(
                        (c) => c.name == name,
                      );
                      final similar = PlanIdeas.similarCities(
                        city,
                        tripso.city,
                      );
                      return ListTile(
                        leading: const Icon(Icons.location_city_outlined),
                        title: Text('${city.name} — ${city.country}'),
                        subtitle: Text(
                          similar.isEmpty
                              ? city.history
                              : context.tr('similar_cities', {
                                  'cities': similar
                                      .map((c) => c.name)
                                      .join(', '),
                                }),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    },
                  ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _cityPicker(
    TripsoNotifier tripso,
    String? value,
    ValueChanged<String?> onChanged,
  ) {
    return DropdownButton<String>(
      isExpanded: true,
      value: value,
      hint: Text(context.tr('city_label')),
      items: [
        for (final c in tripso.city)
          DropdownMenuItem(value: c.name, child: Text(c.name)),
      ],
      onChanged: onChanged,
    );
  }
}
