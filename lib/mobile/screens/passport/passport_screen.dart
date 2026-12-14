import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/services/passport_store.dart';

/// Digital passport: stamps for visited cities, countries/cities
/// counter, want-to-go list, memories, shareable city card text.
class PassportScreen extends StatefulWidget {
  const PassportScreen({super.key});
  static const String routeName = 'PassportScreen';
  @override
  State<PassportScreen> createState() => _PassportScreenState();
}

class _PassportScreenState extends State<PassportScreen> {
  final _memory = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'جواز سفري' : 'My passport')),
      body: BlocBuilder<TripsoCubit, TripsoStates>(
        builder: (context, state) {
          final cubit = TripsoCubit.get(context);
          final visited = PassportStore.visitedCities;
          final countries = cubit.city
              .where((c) => visited.contains(c.name))
              .map((c) => c.country)
              .toSet();
          final totalCountries = cubit.city
              .map((c) => c.country)
              .toSet()
              .length;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                ar
                    ? 'زرت ${visited.length} من ${cubit.city.length} مدينة، و${countries.length} من $totalCountries دولة'
                    : 'Visited ${visited.length} of ${cubit.city.length} cities, ${countries.length} of $totalCountries countries',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              // Stamps: one scrollable row, never wraps.
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final city in cubit.city)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 10),
                        child: InkWell(
                          onTap: () async {
                            await PassportStore.toggleVisitedCity(city.name);
                            setState(() {});
                          },
                          child: Container(
                            width: 110,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                width: 2,
                                color: visited.contains(city.name)
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).dividerColor,
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  visited.contains(city.name)
                                      ? Icons.verified_outlined
                                      : Icons.location_city_outlined,
                                ),
                                Text(
                                  city.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                ),
                                Text(
                                  visited.contains(city.name)
                                      ? (ar ? 'زرتها ✓' : 'Visited ✓')
                                      : (ar ? 'علّمها' : 'Mark'),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                ar ? 'نفسي أروح' : 'Want to go',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final city in cubit.city.take(20))
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: FilterChip(
                          avatar: const Icon(Icons.flag_outlined, size: 18),
                          label: Text(city.name),
                          selected: PassportStore.wantToGo.contains(city.name),
                          onSelected: (_) async {
                            await PassportStore.toggleWantToGo(city.name);
                            setState(() {});
                          },
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                ar ? 'ذكرياتي' : 'My memories',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final m in PassportStore.memories)
                ListTile(
                  leading: const Icon(Icons.auto_stories_outlined),
                  title: Text(m),
                ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _memory,
                      decoration: InputDecoration(
                        hintText: ar ? 'اكتب ذكرى...' : 'Write a memory...',
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    tooltip: 'Add memory',
                    onPressed: () async {
                      if (_memory.text.trim().isEmpty) return;
                      await PassportStore.addMemory(_memory.text.trim());
                      _memory.clear();
                      setState(() {});
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: visited.isEmpty
                    ? null
                    : () => Share.share(
                        'My TRIPSO passport: visited ${visited.join(', ')} '
                        '(${visited.length}/${cubit.city.length} cities, '
                        '${countries.length}/$totalCountries countries) ✈️',
                      ),
                icon: const Icon(Icons.share_outlined),
                label: Text(ar ? 'شارك بطاقتي' : 'Share my card'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
