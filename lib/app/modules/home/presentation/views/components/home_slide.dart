import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:MyRoyal/app/modules/home/presentation/controllers/home_controller.dart';
import 'package:MyRoyal/app/modules/home/presentation/views/components/shimmer_text.dart';
import 'package:MyRoyal/base/design/colors.dart';
import 'package:MyRoyal/base/design/styles.dart';
import 'package:shimmer/shimmer.dart';

/// "Promosi": banner carousel with pager dots.
class HomeSlide extends StatelessWidget {
  const HomeSlide({super.key, required this.controller});
  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: REdgeInsets.fromLTRB(20, 28, 20, 28),
        child: Obx(
          () => controller.isLoading.value ? _loading() : _buildPromo(),
        ),
      ),
    );
  }

  Widget _loading() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade200,
      highlightColor: Colors.grey.shade50,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerText(width: 90.w),
          14.verticalSpace,
          ShimmerText(width: double.infinity, height: 150.h),
        ],
      ),
    );
  }

  Widget _buildPromo() {
    final slides = controller.homeSlider;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Promosi', style: TS.titleSmall),
        14.verticalSpace,
        if (slides.isEmpty)
          _buildEmptyBanner()
        else ...[
          CarouselSlider.builder(
            itemCount: slides.length,
            itemBuilder: (context, index, realIndex) => ClipRRect(
              borderRadius: BorderRadius.circular(16.r),
              child: CachedNetworkImage(
                imageUrl: slides[index].img,
                width: double.infinity,
                height: 150.h,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(color: grey),
                errorWidget: (_, __, ___) => Container(color: grey),
              ),
            ),
            options: CarouselOptions(
              autoPlay: slides.length > 1,
              viewportFraction: 1,
              enableInfiniteScroll: slides.length > 1,
              height: 150.h,
              onPageChanged: (index, _) => controller.indexSlider(index),
            ),
          ),
          if (slides.length > 1) ...[
            14.verticalSpace,
            _buildPager(slides.length),
          ],
        ],
      ],
    );
  }

  Widget _buildPager(int count) {
    return Obx(
      () => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(count, (i) {
          final active = controller.indexSlider.value == i;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: EdgeInsets.symmetric(horizontal: 3.w),
            width: active ? 16.w : 6.w,
            height: 6.w,
            decoration: BoxDecoration(
              color: active ? primary : grey,
              borderRadius: BorderRadius.circular(3.w),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildEmptyBanner() {
    return Container(
      height: 150.h,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F3F9),
        borderRadius: BorderRadius.circular(16.r),
      ),
      alignment: Alignment.center,
      child: Text('Belum ada promo', style: TS.bodySmallMuted),
    );
  }
}
