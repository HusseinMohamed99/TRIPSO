import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/localization/app_locale.dart';

/// Shimmer skeleton rows for list screens while content loads.
class AtlasSkeletonList extends StatelessWidget {
  const AtlasSkeletonList({super.key, this.rows = 4});
  final int rows;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      label: context.tr('loading_label'),
      child: Shimmer.fromColors(
        enabled: !MediaQuery.disableAnimationsOf(context),
        baseColor: dark ? TripColors.deepInk : TripColors.paperCream,
        highlightColor: dark ? TripColors.inkCard : TripColors.paperWhite,
        child: ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: rows,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, _) => Row(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: TripColors.paperWhite,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(height: 16, color: TripColors.paperWhite),
                    const SizedBox(height: 8),
                    Container(
                      height: 12,
                      width: 140,
                      color: TripColors.paperWhite,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
