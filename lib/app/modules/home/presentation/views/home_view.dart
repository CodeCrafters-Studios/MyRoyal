import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:get/get.dart';
import 'package:MyRoyal/app/modules/bottomnavbar/presentation/views/components/custom_bottomnavbar.dart';
import 'package:MyRoyal/app/modules/home/presentation/views/components/home_slide.dart';
import 'package:MyRoyal/app/modules/home/presentation/views/components/home_user_menu.dart';
import 'package:MyRoyal/app/modules/home/presentation/views/components/home_user_status.dart';
import 'package:MyRoyal/app/routes/app_pages.dart';
import 'package:MyRoyal/base/design/colors.dart';
import 'package:MyRoyal/base/design/styles.dart';
import 'package:MyRoyal/base/festive/festive_config.dart';
import 'package:MyRoyal/base/festive/festive_event_service.dart';
import 'package:MyRoyal/base/festive/widgets/festive_header_background.dart';
import 'package:shimmer/shimmer.dart';
import '../controllers/home_controller.dart';

/// Beranda (Figma "00 · Beranda — Revamp (minimalis)").
class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: white,
        body: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: RefreshIndicator(
                backgroundColor: white,
                color: secondary,
                onRefresh: controller.onRefresh,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    const HomeUserStatus(),
                    const HomeUserMenu(),
                    HomeSlide(controller: controller),
                    // Room for the tab bar that floats over this page.
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: CustomButtomBar.height + bottomInset,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final topPadding = MediaQuery.of(context).viewPadding.top;
    final content = Padding(
      padding: EdgeInsets.fromLTRB(20.w, topPadding + 4.h, 20.w, 10.h),
      child: Row(
        children: [
          Expanded(child: _buildGreeting()),
          12.horizontalSpace,
          _buildNotifications(),
          10.horizontalSpace,
          _buildAvatar(),
        ],
      ),
    );
    // Obx needs an observable to read, so only wrap when the service exists.
    if (!Get.isRegistered<FestiveEventService>()) {
      return FestiveHeaderBackground(child: content);
    }
    return Obx(
      () => FestiveHeaderBackground(theme: _festiveTheme, child: content),
    );
  }

  /// Today's holiday theme, or `null` for the normal look.
  FestiveTheme? get _festiveTheme => Get.isRegistered<FestiveEventService>()
      ? Get.find<FestiveEventService>().activeEvent.value?.theme
      : null;

  static String _greeting(DateTime now) {
    final h = now.hour;
    if (h < 11) return 'Selamat pagi,';
    if (h < 15) return 'Selamat siang,';
    if (h < 18) return 'Selamat sore,';
    return 'Selamat malam,';
  }

  Widget _buildGreeting() {
    return Obx(() {
      if (controller.isLoading.value) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _shimmerBar(90.w, 12.h),
            6.verticalSpace,
            _shimmerBar(150.w, 20.h),
            6.verticalSpace,
            _shimmerBar(110.w, 12.h),
          ],
        );
      }
      final data = controller.userData.value.data;
      final meta = [data.employeeNumber, data.position, data.department]
          .where((s) => s.isNotEmpty)
          .join(' · ');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          20.verticalSpace,
          Text(
            _greeting(DateTime.now()),
            style: TS.bodySmallMuted.copyWith(color: white),
          ),
          2.verticalSpace,
          Text(
            data.fullName,
            style: TS.titleMedium.copyWith(color: white),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (meta.isNotEmpty) ...[
            2.verticalSpace,
            Text(
              meta,
              style: TS.bodySmallMuted.copyWith(color: white),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      );
    });
  }

  Widget _shimmerBar(double width, double height) {
    return Shimmer.fromColors(
      baseColor: Colors.white24,
      highlightColor: Colors.white38,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white24,
          borderRadius: BorderRadius.circular(6.r),
        ),
      ),
    );
  }

  /// 40px circle with a gold hairline, used by the bell and the avatar.
  Widget _goldRing({required Widget child, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40.r,
        height: 40.r,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: secondary, width: 1.5),
        ),
        alignment: Alignment.center,
        child: child,
      ),
    );
  }

  Widget _buildNotifications() {
    return Obx(() {
      final hasUnread = !controller.isLoading.value &&
          controller.userData.value.data.countNotification != 0;
      return _goldRing(
        onTap: () => Get.toNamed(Routes.NOTIFICATIONS),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            SvgPicture.asset(
              'assets/icons/ic_notifications.svg',
              width: 20.r,
              height: 20.r,
              colorFilter: const ColorFilter.mode(bgColor, BlendMode.srcIn),
            ),
            if (hasUnread)
              Positioned(
                top: -1.r,
                right: -1.r,
                child: Container(
                  width: 8.r,
                  height: 8.r,
                  decoration: BoxDecoration(
                    color: _festiveTheme?.accentColor ?? red,
                    shape: BoxShape.circle,
                    border: Border.all(color: white, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }

  Widget _buildAvatar() {
    return _goldRing(
      onTap: () => Get.toNamed(Routes.PROFILE),
      child: ClipOval(
        child: Image.asset(
          'assets/images/img_logo.png',
          width: 38.r,
          height: 38.r,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
