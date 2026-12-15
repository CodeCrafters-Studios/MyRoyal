import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/controllers/active_drive_controller.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_format.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_widgets.dart';
import 'package:MyRoyal/base/design/colors.dart';
import 'package:MyRoyal/base/design/styles.dart';

/// 05 · Active drive: full-screen map, navy panel, hold to end.
class ActiveDriveView extends GetView<ActiveDriveController> {
  const ActiveDriveView({super.key});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).viewPadding.top;
    final bottom = MediaQuery.of(context).viewPadding.bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: primary,
        body: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Obx(() {
                      // Move the marker a little as distance grows (dummy).
                      final share = 0.55 + (controller.km.value / 40).clamp(0, 0.4);
                      return BtMap(driven: share, showCurrent: true, showPlanned: true, seed: 11);
                    }),
                  ),
                  Positioned(
                    top: top + 12.h,
                    left: 16.w,
                    right: 16.w,
                    child: Row(
                      children: [
                        Material(
                          color: white,
                          shape: const CircleBorder(),
                          elevation: 2,
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: Get.back,
                            child: SizedBox(
                              width: 40.w,
                              height: 40.w,
                              child: Icon(Icons.arrow_back_ios_new_rounded, size: 16.w, color: primary),
                            ),
                          ),
                        ),
                        const Spacer(),
                        Obx(() => Container(
                              padding: REdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: white,
                                borderRadius: BorderRadius.circular(20.r),
                                boxShadow: Shadows.small,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 8.w,
                                    height: 8.w,
                                    decoration: BoxDecoration(
                                      color: controller.gpsGood ? green : btWarnIcon,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  SizedBox(width: 6.w),
                                  Text(
                                    '${controller.gpsGood ? 'GPS baik' : 'GPS lemah'} · ±${controller.accuracyM.value} m',
                                    style: TS.labelMedium,
                                  ),
                                ],
                              ),
                            )),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: primary,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
              ),
              padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 16.h + bottom),
              child: Obx(() {
                final c = controller;
                final left = c.kmLeft;
                final sub = TS.bodySmallMuted.copyWith(color: white.withOpacity(0.6));
                Widget stat(String v, String l) => Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(v, style: TS.titleSmall.copyWith(color: white)),
                          SizedBox(height: 2.h),
                          Text(l, style: sub),
                        ],
                      ),
                    );
                Widget divider() => Container(
                      width: 1,
                      height: 34.h,
                      margin: REdgeInsets.symmetric(horizontal: 12),
                      color: white.withOpacity(0.15),
                    );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PERJALANAN ${c.driveNumber} · ${c.legTitle}',
                      style: TS.caption.copyWith(color: secondary, letterSpacing: 0.6),
                    ),
                    SizedBox(height: 12.h),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(BtFormat.km1(c.km.value), style: TS.headlineSmall.copyWith(color: white)),
                        SizedBox(width: 6.w),
                        Padding(
                          padding: REdgeInsets.only(bottom: 6),
                          child: Text('km', style: TS.bodyLarge.copyWith(color: white)),
                        ),
                        const Spacer(),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(BtFormat.clock(c.elapsed.value), style: TS.headlineSmall.copyWith(color: white)),
                            Text('durasi', style: sub),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: 16.h),
                    Row(
                      children: [
                        stat('${c.stops.value}', 'berhenti'),
                        divider(),
                        stat('${c.avgSpeed.round()} km/j', 'rata-rata'),
                        divider(),
                        stat(left == null ? '—' : '${BtFormat.km0(left)} km', 'sisa batas'),
                      ],
                    ),
                    SizedBox(height: 16.h),
                    Text(
                      'Pelacakan tetap berjalan saat layar terkunci. Jangan tutup MyRoyal dari daftar aplikasi terbaru.',
                      style: sub.copyWith(color: white.withOpacity(0.75), height: 1.5),
                    ),
                    SizedBox(height: 16.h),
                    c.isEnding.value
                        ? SizedBox(
                            height: 52.h,
                            child: const Center(child: CircularProgressIndicator(color: white)),
                          )
                        : BtHoldButton(text: 'Tahan untuk Mengakhiri', onConfirmed: c.end),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
