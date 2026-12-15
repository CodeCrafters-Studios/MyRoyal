import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:MyRoyal/app/modules/home/presentation/controllers/home_controller.dart';
import 'package:MyRoyal/app/modules/home/presentation/views/components/home_menu.dart';
import 'package:MyRoyal/app/modules/home/presentation/views/components/shimmer_text.dart';
import 'package:MyRoyal/base/design/styles.dart';
import 'package:shimmer/shimmer.dart';

/// "Semua Fitur": the feature tiles, four per row.
class HomeUserMenu extends GetView<HomeController> {
  const HomeUserMenu({super.key});

  static const _perRow = 4;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: REdgeInsets.fromLTRB(20, 28, 20, 0),
        child: Obx(
          () => controller.isLoading.value
              ? _buildLoading()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Semua Fitur', style: TS.titleSmall),
                    (16.r - HomeMenu.badgeOverhang).verticalSpace,
                    ..._buildRows(controller.mainMenu),
                  ],
                ),
        ),
      ),
    );
  }

  List<Widget> _buildRows(List<HomeMenu> menus) {
    final rows = <Widget>[];
    for (var i = 0; i < menus.length; i += _perRow) {
      final chunk = menus.skip(i).take(_perRow).toList();
      rows.add(
        Padding(
          padding:
              EdgeInsets.only(top: i == 0 ? 0 : 20.h - HomeMenu.badgeOverhang),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var j = 0; j < _perRow; j++)
                SizedBox(
                  width: HomeMenu.width,
                  child: j < chunk.length ? chunk[j] : null,
                ),
            ],
          ),
        ),
      );
    }
    return rows;
  }

  Widget _buildLoading() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade200,
      highlightColor: Colors.grey.shade50,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerText(width: 90.w),
          16.verticalSpace,
          for (var r = 0; r < 2; r++)
            Padding(
              padding: EdgeInsets.only(bottom: 20.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(
                  _perRow,
                  (_) => Container(
                    width: 60.r,
                    height: 60.r,
                    margin: EdgeInsets.symmetric(horizontal: 8.w),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18.r),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
