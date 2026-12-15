import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/controllers/business_trip_dashboard_controller.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_format.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_widgets.dart';
import 'package:MyRoyal/base/design/colors.dart';
import 'package:MyRoyal/base/design/styles.dart';
import 'package:shimmer/shimmer.dart';

/// 01 · Dashboard / 01b · Dashboard kosong
class BusinessTripDashboardView extends GetView<BusinessTripDashboardController> {
  const BusinessTripDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return BtScaffold(
      title: 'Perjalanan Dinas',
      bottom: BtBottomBar(children: [
        BtButton(
          text: 'Ajukan Perjalanan Dinas',
          icon: Icons.add_rounded,
          onPressed: controller.createTrip,
        ),
      ]),
      body: Obx(() {
        if (controller.isLoading.value && controller.summary.value == null) {
          return const _Loading();
        }
        if (controller.error.value != null) {
          return BtError(message: controller.error.value!, onRetry: controller.load);
        }
        return RefreshIndicator(
          color: primary,
          onRefresh: controller.load,
          child: ListView(
            padding: REdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              _ActiveTripCard(trip: controller.activeTrip.value, onTap: controller.openTrip),
              SizedBox(height: 20.h),
              _MonthPicker(controller: controller),
              SizedBox(height: 8.h),
              _Totals(summary: controller.summary.value!),
              BtSectionTitle(
                'Riwayat',
                trailing: controller.trips.length > 4
                    ? BtLink(
                        controller.showAll.value ? 'Lebih sedikit' : 'Lihat semua',
                        onTap: controller.showAll.toggle,
                      )
                    : null,
              ),
              if (controller.trips.isEmpty)
                const BtEmpty(
                  title: 'Belum ada riwayat bulan ini',
                  message: 'Ajukan perjalanan dinas. Setelah disetujui atasan, perjalanan muncul di sini beserta statusnya.',
                )
              else
                BtCard(
                  padding: REdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Column(
                    children: [
                      for (var i = 0; i < controller.visibleTrips.length; i++) ...[
                        if (i > 0) const Divider(height: 1, color: borderSubtle),
                        _HistoryRow(
                          trip: controller.visibleTrips[i],
                          onTap: () => controller.openTrip(controller.visibleTrips[i]),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

class _ActiveTripCard extends StatelessWidget {
  const _ActiveTripCard({required this.trip, required this.onTap});
  final Trip? trip;
  final ValueChanged<Trip> onTap;

  @override
  Widget build(BuildContext context) {
    final t = trip;
    if (t == null) {
      return BtCard(
        child: Row(
          children: [
            Container(
              width: 44.w,
              height: 44.w,
              decoration: BoxDecoration(color: btMutedBg, borderRadius: BorderRadius.circular(12.r)),
              child: Icon(Icons.directions_car_rounded, color: primary2, size: 22.w),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tidak ada perjalanan berjalan', style: TS.titleSmall),
                  SizedBox(height: 4.h),
                  Text(
                    'Perjalanan yang sudah disetujui dimulai dari halaman detailnya.',
                    style: TS.bodySmallMuted,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final last = t.drives.isNotEmpty ? t.drives.last : null;
    return BtCard(
      padding: EdgeInsets.zero,
      onTap: () => onTap(t),
      child: SizedBox(
        height: 104.h,
        child: Row(
          children: [
            SizedBox(
              width: 96.w,
              child: ClipRRect(
                borderRadius: BorderRadius.horizontal(left: Radius.circular(14.r)),
                child: const BtMap(driven: 0.7, seed: 3),
              ),
            ),
            Expanded(
              child: Padding(
                padding: REdgeInsets.fromLTRB(14, 12, 8, 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BtStatus(t.status),
                    SizedBox(height: 6.h),
                    Text(
                      t.destinations.length > 1
                          ? '${t.origin.city} → ${t.destinations.first.place.city}'
                          : t.routeTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TS.titleSmall,
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      last == null
                          ? 'Belum ada perjalanan'
                          : 'Perjalanan ${t.drives.length} · ${BtFormat.km1(last.distanceKm)} km · ${BtFormat.duration(last.duration)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TS.bodySmallMuted,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: REdgeInsets.only(right: 12),
              child: Icon(Icons.chevron_right_rounded, color: darkGrey, size: 22.w),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthPicker extends StatelessWidget {
  const _MonthPicker({required this.controller});
  final BusinessTripDashboardController controller;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final now = DateTime(2026, 12);
        final months = List.generate(6, (i) => DateTime(now.year, now.month - i));
        final picked = await showBtSheet<DateTime>(
          context,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pilih bulan', style: TS.titleMedium),
              SizedBox(height: 8.h),
              for (final m in months)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(BtFormat.month(m), style: TS.bodyMedium),
                  trailing: m == controller.month.value
                      ? const Icon(Icons.check_rounded, color: primary)
                      : null,
                  onTap: () => Navigator.pop(context, m),
                ),
            ],
          ),
        );
        if (picked != null) controller.changeMonth(picked);
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(BtFormat.month(controller.month.value), style: TS.labelLarge.copyWith(color: greyText)),
          Icon(Icons.keyboard_arrow_down_rounded, size: 18.w, color: greyText),
        ],
      ),
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.summary});
  final TripSummary summary;

  @override
  Widget build(BuildContext context) {
    final sub = TS.bodySmallMuted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(BtFormat.km0(summary.distanceKm), style: TS.headlineSmall),
            SizedBox(width: 8.w),
            Text('km dari ${summary.tripCount} perjalanan', style: TS.bodyMedium.copyWith(color: greyText)),
          ],
        ),
        SizedBox(height: 16.h),
        IntrinsicHeight(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(BtFormat.money(summary.claimedAmount), style: TS.titleSmall),
                    SizedBox(height: 2.h),
                    Text('sudah diklaim', style: sub),
                  ],
                ),
              ),
              const VerticalDivider(color: borderSubtle, width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${summary.waitingCount} pengajuan', style: TS.titleSmall),
                    SizedBox(height: 2.h),
                    Text('menunggu persetujuan', style: sub),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.trip, required this.onTap});
  final Trip trip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final km = trip.drivenKm > 0
        ? '${BtFormat.km1(trip.drivenKm)} km'
        : trip.estimate != null
            ? 'est. ${BtFormat.km0(trip.estimate!.routeKm)} km'
            : trip.transportLabel;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: REdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 40.w,
              child: Column(
                children: [
                  Text('${trip.dateFrom.day}'.padLeft(2, '0'), style: TS.titleMedium),
                  Text(BtFormat.monthShort(trip.dateFrom), style: TS.caption.copyWith(color: darkGrey)),
                ],
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(trip.routeTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TS.titleSmall),
                  SizedBox(height: 3.h),
                  Text(
                    trip.isTracked ? '${trip.transportLabel} · $km' : trip.transportLabel,
                    style: TS.bodySmallMuted,
                  ),
                ],
              ),
            ),
            BtStatus(trip.status),
          ],
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    Widget box(double h) => Container(
          height: h,
          margin: REdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(color: white, borderRadius: BorderRadius.circular(14.r)),
        );
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: ListView(
        padding: REdgeInsets.all(16),
        physics: const NeverScrollableScrollPhysics(),
        children: [box(104.h), box(70.h), box(60.h), box(260.h)],
      ),
    );
  }
}
