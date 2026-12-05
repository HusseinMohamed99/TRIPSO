import 'dart:async';

import 'package:flutter/material.dart';
import 'package:tripso/mobile/screens/home/home_screen.dart';
import 'package:tripso/mobile/screens/on_boarding/pref_screen.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/size_config.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/styles/asset_path.dart';
import 'package:tripso/shared/styles/theme.dart';

class SplashScreen extends StatelessWidget {
  static const String routeName = 'splash_screen';

  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: ThemeApp.secondaryColor,
      body: SplashScreenBody(),
    );
  }
}

class SplashScreenBody extends StatefulWidget {
  const SplashScreenBody({super.key});

  @override
  State<SplashScreenBody> createState() => _SplashScreenBodyState();
}

class _SplashScreenBodyState extends State<SplashScreenBody> {
  Timer? _userTimer;
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _userTimer = Timer(const Duration(seconds: 3), () {
      uId = CacheHelper.getData(key: 'uId');
    });
    // Same 2s delay the old splash package used, then go to the
    // home cities screen when signed in or after completing the intro.
    _navigationTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      navigateAndFinish(
        context,
        routeName: uId != null || CacheHelper.getData(key: 'Pref') == true
            ? CitiesScreen.routeName
            : PrefScreen.routeName,
      );
    });
  }

  @override
  void dispose() {
    _userTimer?.cancel();
    _navigationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SizeConfig().init(context);
    return Container(
      alignment: Alignment.center,
      constraints: const BoxConstraints.expand(),
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage(AssetPath.splashImage),
          fit: BoxFit.cover,
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        //appBar: primaryAppBar(),
        body: Center(
          child: Image.asset(AssetPath.logoImage, width: 200, height: 200),
        ),
      ),
    );
  }
}
