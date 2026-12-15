import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:MyRoyal/app/modules/bottomnavbar/presentation/controllers/bottomnavbar_controller.dart';
import 'package:MyRoyal/app/modules/home/presentation/controllers/home_controller.dart';
import 'package:MyRoyal/base/design/colors.dart';
import 'package:MyRoyal/base/design/styles.dart';
import 'package:shimmer/shimmer.dart';

/// "Kehadiran" card on Home: last check-in and check-out on a navy card
/// with white waves (Figma "00 · Beranda — Revamp (minimalis)").
class HomeUserStatus extends GetView<HomeController> {
  const HomeUserStatus({super.key});

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: REdgeInsets.fromLTRB(20, 20, 20, 0),
        child: Obx(
          () => controller.isLoading.value ? _buildLoading() : _buildCard(),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade200,
      highlightColor: Colors.grey.shade50,
      child: Container(
        height: 141.h,
        decoration: BoxDecoration(
          color: white,
          borderRadius: BorderRadius.circular(20.r),
        ),
      ),
    );
  }

  Widget _buildCard() {
    final data = controller.userData.value.data;
    final radius = BorderRadius.circular(20.r);

    return Material(
      color: primary,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _openAttendanceTab,
        child: Stack(
          children: [
            Positioned.fill(
              child: SvgPicture.asset(
                'assets/images/img_attendance_wave.svg',
                fit: BoxFit.fill,
              ),
            ),
            Padding(
              padding: REdgeInsets.fromLTRB(20, 18, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Kehadiran',
                          style: TS.labelMedium.copyWith(color: white),
                        ),
                      ),
                      8.horizontalSpace,
                      Text(
                        DateFormat('EEEE, d MMM y', 'id_ID')
                            .format(DateTime.now()),
                        style: TS.bodySmallMuted
                            .copyWith(color: white.withOpacity(0.6)),
                      ),
                    ],
                  ),
                  18.verticalSpace,
                  IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(
                          child: _TimeColumn(
                            label: 'Check-in terakhir',
                            dotColor: green,
                            time: data.absentStartTime,
                            day: data.absentStartDay,
                          ),
                        ),
                        Padding(
                          padding: REdgeInsets.symmetric(
                              horizontal: 20, vertical: 6),
                          child: Container(width: 1, color: white),
                        ),
                        Expanded(
                          child: _TimeColumn(
                            label: 'Check-out terakhir',
                            dotColor: red,
                            time: data.absentEndTime,
                            day: data.absentEndDay,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openAttendanceTab() {
    if (Get.isRegistered<BottomnavbarController>()) {
      Get.find<BottomnavbarController>()
          .selectMenu(BottomnavbarController.attendanceTab);
    }
  }
}

class _TimeColumn extends StatelessWidget {
  const _TimeColumn({
    required this.label,
    required this.dotColor,
    required this.time,
    required this.day,
  });

  final String label;
  final Color dotColor;
  final String time;
  final String day;

  static final _hhmm = RegExp(r'^\d{1,2}:\d{2}');

  /// "07:58:12" -> "07.58". Empty values and the API's "-:-:-" placeholder
  /// (no attendance yet) -> "--.--".
  String get _shortTime {
    final m = _hhmm.firstMatch(time);
    return m == null ? '--.--' : m.group(0)!.replaceAll(':', '.');
  }

  /// The API sends "##-##-##" when there is no attendance yet.
  String get _day => day.isEmpty || day.contains('#') ? '-' : day;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              width: 6.r,
              height: 6.r,
              decoration:
                  BoxDecoration(color: dotColor, shape: BoxShape.circle),
            ),
            6.horizontalSpace,
            Flexible(
              child: Text(
                label,
                style:
                    TS.bodySmallMuted.copyWith(color: white.withOpacity(0.7)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        4.verticalSpace,
        Text(_shortTime, style: TS.headlineSmall.copyWith(color: white)),
        4.verticalSpace,
        Text(
          _day,
          style: TS.bodySmallMuted.copyWith(color: white.withOpacity(0.6)),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
