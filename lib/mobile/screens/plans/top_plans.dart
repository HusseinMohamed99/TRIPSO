import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/mobile/screens/plans/best_plan_details.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/best_plan_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';

class TopPlansScreen extends StatelessWidget {
  const TopPlansScreen({super.key});
  static const String routeName = 'TopPlansScreen';

  @override
  Widget build(BuildContext context) {
    ScreenArgs screenArgs =
        ModalRoute.of(context)!.settings.arguments as ScreenArgs;
    return BlocConsumer<TripsoCubit, TripsoStates>(
      listener: (context, state) {},
      builder: (context, state) {
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            elevation: 0,
            title: Text(
              screenArgs.bestPLanModel.name,
              style: GoogleFonts.dmSerifDisplay(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 22.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            centerTitle: true,
          ),
          body: ListOfPlace(
            bestPLanModel: screenArgs.bestPLanModel,
            placeModel: screenArgs.placeModel,
            cityModel: screenArgs.cityModel,
          ),
        );
      },
    );
  }
}

class ListOfPlace extends StatelessWidget {
  const ListOfPlace({
    super.key,
    required this.bestPLanModel,
    required this.placeModel,
    required this.cityModel,
  });

  final BestPLanModel bestPLanModel;
  final PlaceModel placeModel;
  final CityModel cityModel;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TripsoCubit, TripsoStates>(
      listener: (context, state) {},
      builder: (context, state) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          height: double.infinity,
          width: double.infinity,
          child: SingleChildScrollView(
            child: Column(
              children: bestPLanModel.days!.map((place) {
                List<String> text = place.split(", ");
                return Column(
                  children: [
                    for (var i = 0; i < text.length; i++)
                      Padding(
                        padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
                        child: TicketCard(
                          route: MonoData(cityModel.cId),
                          title: Text(text[i].trim()),
                          subtitle: Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton(
                              onPressed: () {
                                TripsoCubit.get(
                                  context,
                                ).getDataPlaceForBestPlan(
                                  cityModel.cId,
                                  text[i].trim(),
                                );
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (BuildContext context) {
                                      return BestPlanDetailsScreen(
                                        pId: text[i],
                                        cId: cityModel.cId,
                                      );
                                    },
                                  ),
                                );
                              },
                              child: const Text('Details'),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }
}
