import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:tripso/mobile/screens/plans/top_plans.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/best_plan_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';

class TopPlanItem extends StatelessWidget {
  const TopPlanItem({
    super.key,
    required this.bestPLanModel,
    required this.cityModel,
    required this.placeModel,
  });

  final CityModel cityModel;
  final PlaceModel placeModel;
  final BestPLanModel bestPLanModel;

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        ref.watch(tripsoProvider);
        return InkWell(
          borderRadius: BorderRadius.circular(20).r,
          onTap: () async {
            ref.read(tripsoProvider.notifier).getAllBestPlan(cityModel.cId);
            navigateTo(
              context,
              routeName: TopPlansScreen.routeName,
              arguments: ScreenArgs(
                cityModel: cityModel,
                placeModel: placeModel,
                bestPLanModel: bestPLanModel,
              ),
            );
            if (kDebugMode) {
              print(bestPLanModel.pId);
            }
          },
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: SizedBox(
              width: 220.w,
              child: TicketCard(
                route: MonoData(cityModel.cId),
                title: Text(bestPLanModel.name),
                subtitle: Text(bestPLanModel.country),
              ),
            ),
          ),
        );
      },
    );
  }
}
