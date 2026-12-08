import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tripso/mobile/screens/sights/sight_details_screen.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/widget/place_card.dart';

class PopularSightsScreen extends StatelessWidget {
  const PopularSightsScreen({super.key});
  static const String routeName = 'PopularSightsScreen';
  @override
  Widget build(BuildContext context) {
    final screenArgs = ModalRoute.of(context)!.settings.arguments as ScreenArgs;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Popular sights'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
          onPressed: () async {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
          },
        ),
      ),
      body: PopularSightsWidget(
        cityModel: screenArgs.cityModel,
        placeModel: screenArgs.placeModel,
      ),
    );
  }
}

class PopularSightsWidget extends StatelessWidget {
  const PopularSightsWidget({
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
        places: cubit.popularPlace,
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
