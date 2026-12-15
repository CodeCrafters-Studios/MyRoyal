import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:MyRoyal/app/modules/home/domain/entities/menu.dart';
import 'package:MyRoyal/app/modules/home/presentation/controllers/home_controller.dart';
import 'package:MyRoyal/app/routes/app_pages.dart';
import 'package:MyRoyal/base/design/colors.dart';
import 'package:MyRoyal/base/design/styles.dart';
import 'package:MyRoyal/base/utils/dialog/app_dialog.dart';
import 'package:MyRoyal/base/utils/storage/app_storage.dart';
import 'package:MyRoyal/base/widgets/inkwell_tap.dart';
import 'package:MyRoyal/base/widgets/others/coming_soon.dart';

class HomeMenu extends GetView<HomeController> {
  HomeMenu({
    super.key,
    required this.menu,
    required this.appStorage,
  });

  final Menu menu;
  final AppStorage appStorage;

  /// Tile width in the "Semua Fitur" grid.
  static double get width => 76.w;

  /// How far the "Baru" badge rises above the tile.
  static double get badgeOverhang => 6.r;

  static const _tileColor = Color(0xFFF1F3F9);

  @override
  Widget build(BuildContext context) {
    return InkWellTap(
      onTap: () async {
        switch (menu.id) {
          case 1:
            Get.toNamed(Routes.DASHBOARD);
            break;
          case 2:
            if (controller.userData.value.data.canSubmissionLeave) {
              Get.toNamed(Routes.LEAVE_SUMMARY);
            } else {
              AppDialogImpl().showErrorDialog(
                title: 'Perhatian',
                description:
                    'Shift kerja belum terdaftar, harap hubungi bagian personalia.',
                textButton: 'Close',
              );
            }
            break;
          // case 'Tasks':
          //   Get.to(() => const ComingSoonScreen());
          //   // Get.toNamed(Routes.TASKS);
          //   break;
          case 3:
            Get.toNamed(Routes.CHECK_PASSWORD);
            break;
          // case 'Visit':
          //   Get.to(() => const ComingSoonScreen());
          //   // Get.toNamed(Routes.VISIT);
          //   break;
          case 4:
            Get.toNamed(Routes.WEBTEL);
            break;
          case 5:
            Get.toNamed(Routes.TRACKING_DOCUMENT);
            break;
          // case 'My Teams':
          //   Get.toNamed(Routes.MY_TEAMS);
          //   break;
          case 6:
            AppDialogImpl().showLiquidGlassDialog(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () => controller.getUserJDE(
                        'RAS', controller.userData.value.data.username),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          height: 54.h,
                          padding: REdgeInsets.all(4),
                          child: Center(
                            child: Image.asset('assets/icons/ic_ras_app.png'),
                          ),
                        ),
                        Text(
                          'RAS App',
                          textAlign: TextAlign.center,
                          style: TS.caption,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 30),
                  GestureDetector(
                    onTap: () => controller.getUserJDE(
                        'CAM', controller.userData.value.data.username),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          height: 54.h,
                          padding: REdgeInsets.all(4),
                          child: Center(
                            child: Image.asset('assets/icons/ic_cam_app.png'),
                          ),
                        ),
                        Text(
                          'CAM App',
                          textAlign: TextAlign.center,
                          style: TS.caption,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
            break;
          case 7:
            Get.toNamed(Routes.APPROVAL);
            break;
          case 8:
            Get.toNamed(Routes.OCR);
            break;
          case 9:
            Get.toNamed(Routes.BUSINESS_TRIP);
            break;
          default:
            Get.to(() => const ComingSoonScreen());
            break;
        }
      },
      // Top inset keeps the "Baru" badge (which sits 6px above the tile)
      // inside InkWellTap's clip; the grid subtracts it from the row gap.
      child: Padding(
        padding: EdgeInsets.only(top: badgeOverhang),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 60.r,
                  height: 60.r,
                  decoration: BoxDecoration(
                    color: _tileColor,
                    borderRadius: BorderRadius.circular(18.r),
                  ),
                  alignment: Alignment.center,
                  child: SvgPicture.asset(
                    'assets/icons/${menu.code}.svg',
                    width: 36.r,
                    height: 36.r,
                  ),
                ),
                if (menu.isNew)
                  Positioned(
                    top: -badgeOverhang,
                    right: -8.r,
                    child: Container(
                      padding:
                          REdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: red,
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Text(
                        'Baru',
                        style: TS.caption.copyWith(color: white),
                      ),
                    ),
                  ),
              ],
            ),
            8.verticalSpace,
            Text(
              menu.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TS.bodySmallMuted.copyWith(color: appTextColor),
            ),
          ],
        ),
      ),
    );
  }
}
