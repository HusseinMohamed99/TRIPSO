import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:tripso/mobile/screens/sights/sight_details_screen.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/best_plan_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/place_card.dart';

List<Icon> icon5Star({Color? color}) {
  return [
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
  ];
}

List<Icon> icon4halfStar({Color? color}) {
  return [
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(
      Icons.star_half_outlined,
      color: color ?? TripColors.brass,
      size: 20.sp,
    ),
    Icon(Icons.star_border, color: color ?? TripColors.slate, size: 20.sp),
  ];
}

List<Icon> icon4Star({Color? color}) {
  return [
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(Icons.star_border, color: color ?? TripColors.slate, size: 20.sp),
    Icon(Icons.star_border, color: color ?? TripColors.slate, size: 20.sp),
  ];
}

List<Icon> icon3halfStar({Color? color}) {
  return [
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(
      Icons.star_half_outlined,
      color: color ?? TripColors.brass,
      size: 20.sp,
    ),
    Icon(Icons.star_border, color: color ?? TripColors.slate, size: 20.sp),
    Icon(Icons.star_border, color: color ?? TripColors.slate, size: 20.sp),
  ];
}

List<Icon> icon3Star({Color? color}) {
  return [
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(Icons.star_border, color: color ?? TripColors.slate, size: 20.sp),
    Icon(Icons.star_border, color: color ?? TripColors.slate, size: 20.sp),
  ];
}

List<Icon> icon2halfStar({Color? color}) {
  return [
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(
      Icons.star_half_outlined,
      color: color ?? TripColors.brass,
      size: 20.sp,
    ),
    Icon(Icons.star_border, color: color ?? TripColors.slate, size: 20.sp),
    Icon(Icons.star_border, color: color ?? TripColors.slate, size: 20.sp),
  ];
}

List<Icon> icon2Star({Color? color}) {
  return [
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(Icons.star_border, color: color ?? TripColors.slate, size: 20.sp),
    Icon(Icons.star_border, color: color ?? TripColors.slate, size: 20.sp),
    Icon(Icons.star_border, color: color ?? TripColors.slate, size: 20.sp),
  ];
}

List<Icon> icon1halfStar({Color? color}) {
  return [
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(
      Icons.star_half_outlined,
      color: color ?? TripColors.brass,
      size: 20.sp,
    ),
    Icon(Icons.star_border, color: color ?? TripColors.slate, size: 20.sp),
    Icon(Icons.star_border, color: color ?? TripColors.slate, size: 20.sp),
    Icon(Icons.star_border, color: color ?? TripColors.slate, size: 20.sp),
  ];
}

List<Icon> iconStar({Color? color}) {
  return [
    Icon(Icons.star, color: color ?? TripColors.brass, size: 20.sp),
    Icon(Icons.star_border, color: color ?? TripColors.slate, size: 20.sp),
    Icon(Icons.star_border, color: color ?? TripColors.slate, size: 20.sp),
    Icon(Icons.star_border, color: color ?? TripColors.slate, size: 20.sp),
    Icon(Icons.star_border, color: color ?? TripColors.slate, size: 20.sp),
  ];
}

class GridItemSights extends StatelessWidget {
  const GridItemSights(
    this.cityModel,
    this.bestPLanModel, {
    super.key,
    required this.placeModel,
  });

  final PlaceModel placeModel;
  final CityModel cityModel;

  final BestPLanModel bestPLanModel;

  @override
  Widget build(BuildContext context) {
    return PlaceCardRow(
      place: placeModel,
      cityName: cityModel.name,
      onTap: () {
        navigateTo(
          context,
          routeName: SightDetailsScreen.routeName,
          arguments: ScreenArgs(
            placeModel: placeModel,
            cityModel: cityModel,
            bestPLanModel: bestPLanModel,
          ),
        );
        if (kDebugMode) {
          print(placeModel.pId);
        }
      },
    );
  }
}
