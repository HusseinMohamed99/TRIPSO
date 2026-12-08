import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tripso/mobile/screens/sights/sight_details_screen.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/widget/place_card.dart';
import 'package:tripso/shared/components/speak.dart';

class SightsScreen extends StatelessWidget {
  const SightsScreen({super.key});
  static const String routeName = 'SightsScreen';
  @override
  Widget build(BuildContext context) {
    final screenArgs = ModalRoute.of(context)!.settings.arguments as ScreenArgs;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sights'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
          onPressed: () async {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
            await flutterTts.pause();
          },
        ),
      ),
      body: SightsWidget(
        cityModel: screenArgs.cityModel,
        placeModel: screenArgs.placeModel,
      ),
    );
  }
}

class SightsWidget extends StatelessWidget {
  const SightsWidget({
    super.key,
    required this.cityModel,
    required this.placeModel,
  });
  final CityModel cityModel;
  final PlaceModel placeModel;
  @override
  Widget build(BuildContext context) => BlocBuilder<TripsoCubit, TripsoStates>(
    builder: (context, state) {
      final cubit = TripsoCubit.get(context);
      return PlaceJournalList(
        places: cubit.place,
        cityName: cityModel.name,
        onTap: (place) => Navigator.pushNamed(
          context,
          SightDetailsScreen.routeName,
          arguments: ScreenArgs(
            placeModel: place,
            cityModel: cubit.cityModel!,
            bestPLanModel: cubit.bestPLanModel!,
          ),
        ),
      );
    },
  );
}
