import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';

import 'package:get/get.dart';
import 'package:MyRoyal/app/modules/approval/presentation/views/components/all_approval_request_view.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/controllers/trip_approval_controller.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/views/trip_approval_view.dart';
import 'package:MyRoyal/base/design/styles.dart';
import 'package:MyRoyal/base/design/colors.dart';
import 'package:MyRoyal/base/widgets/appbar_spacer.dart';
import 'package:MyRoyal/base/widgets/padding.dart';
import 'package:MyRoyal/base/widgets/page_base.dart';
import 'package:MyRoyal/base/widgets/textfield/input_primary.dart';

import '../controllers/approval_controller.dart';

class ApprovalView extends GetView<ApprovalController> {
  const ApprovalView({super.key});
  @override
  Widget build(BuildContext context) {
    return PageBase(
      title: 'Persetujuan',
      showBackground: false,
      child: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            AppbarSpacer(),
            _buildTabBar(),
            Expanded(
              child: TabBarView(
                children: [
                  // Cuti & Izin: unchanged leave approval list.
                  SingleChildScrollView(
                    physics: NeverScrollableScrollPhysics(),
                    child: Column(
                      children: [
                        SizedBox(height: 16.h),
                        _buildSearch(),
                        AllApprovalRequestView(controller: controller),
                      ],
                    ),
                  ),
                  const TripApprovalTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    final trips = Get.find<TripApprovalController>();
    return Container(
      color: white,
      child: TabBar(
        labelColor: primary,
        unselectedLabelColor: greyText,
        labelStyle: TS.labelLarge,
        unselectedLabelStyle: TS.bodyMedium,
        indicatorColor: secondary,
        indicatorWeight: 3,
        indicator: const UnderlineTabIndicator(
          borderSide: BorderSide(color: secondary, width: 3),
        ),
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: borderSubtle,
        tabs: [
          const Tab(text: 'Cuti & Izin'),
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Perjalanan Dinas'),
                Obx(() => trips.count == 0
                    ? const SizedBox.shrink()
                    : Container(
                        margin: EdgeInsets.only(left: 6.w),
                        padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.h),
                        decoration: BoxDecoration(
                          color: primary,
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Text(
                          '${trips.count}',
                          style: TS.caption.copyWith(color: white),
                        ),
                      )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return Obx(
      () => EPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: InputPrimary(
          controller: controller.search,
          label: '',
          hint: 'Cari',
          onChanged: controller.onChanged,
          color: white,
          outlineColor: primary,
          prefixIcon: _buildPrefixIcon(),
          suffixIcon: _buildSuffixIcon(),
        ),
      ),
    );
  }

  Widget _buildPrefixIcon() {
    return EPadding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: SvgPicture.asset(
        'assets/icons/ic_search.svg',
        width: 20.w,
        height: 20.w,
      ),
    );
  }

  Widget? _buildSuffixIcon() {
    final valueListener = controller.valueListener.value;
    return valueListener.isNotEmpty
        ? IconButton(
            onPressed: controller.clear,
            icon: const Icon(Icons.clear),
          )
        : null;
  }
}
