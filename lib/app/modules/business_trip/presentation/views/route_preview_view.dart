import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/controllers/trip_request_controller.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_format.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_widgets.dart';
import 'package:MyRoyal/base/design/colors.dart';
import 'package:MyRoyal/base/design/styles.dart';

/// 03 · Rute & Estimasi (driven trips only)
class RoutePreviewView extends GetView<TripRequestController> {
  const RoutePreviewView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final e = c.estimate.value!;
    final hours = e.durationMinutes ~/ 60;
    final minutes = e.durationMinutes % 60;
    final pct = ((e.limitFactor - 1) * 100).round();
    return BtScaffold(
      title: 'Rute & Estimasi',
      bottom: Obx(() => BtBottomBar(children: [
            if (c.submitError.value != null)
              BtBanner(kind: BtBannerKind.error, title: 'Pengajuan gagal', text: c.submitError.value!),
            BtButton(
              text: 'Ajukan ke Atasan',
              loading: c.isSubmitting.value,
              onPressed: c.submit,
            ),
          ])),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 330.h,
            child: const BtMap(seed: 7),
          ),
          ListView(
            padding: REdgeInsets.only(top: 300),
            children: [
              Container(
                decoration: BoxDecoration(
                  color: white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
                  boxShadow: Shadows.up,
                ),
                padding: REdgeInsets.fromLTRB(20, 10, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36.w,
                        height: 4.h,
                        decoration: BoxDecoration(color: borderSubtle, borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                    SizedBox(height: 14.h),
                    Text(c.destinationSummary, style: TS.titleMedium),
                    SizedBox(height: 4.h),
                    Text(
                      'Pulang-pergi · ${c.destinations.length} tujuan · ${c.vehicle.value.fullLabel} · '
                      '${BtFormat.range(c.destinations.first.dateFrom, c.destinations.last.dateTo)}',
                      style: TS.bodySmallMuted,
                    ),
                    const BtDivider(vertical: 14),
                    BtKeyValue('Rute pulang-pergi', '${BtFormat.km0(e.routeKm)} km'),
                    BtKeyValue('Perjalanan lokal', '+ ${BtFormat.km0(e.localKm)} km'),
                    BtKeyValue('Waktu tempuh', '± $hours j $minutes m'),
                    BtKeyValue('Total estimasi', '${BtFormat.km0(e.estimateKm)} km', bold: true),
                    BtKeyValue('Batas wajar rute (+$pct%)', '${BtFormat.km0(e.limitKm)} km'),
                    SizedBox(height: 12.h),
                    Container(
                      padding: REdgeInsets.all(16),
                      decoration: BoxDecoration(color: btMutedBg, borderRadius: BorderRadius.circular(12.r)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text('Uang muka diminta', style: TS.titleSmall)),
                              Text(BtFormat.money(c.advanceTotal), style: TS.titleMedium),
                            ],
                          ),
                          SizedBox(height: 6.h),
                          Text(
                            'BBM diganti sesuai struk. Bila jarak GPS melebihi ${BtFormat.km0(e.limitKm)} km, '
                            'Anda perlu menulis alasannya di laporan.',
                            style: TS.bodySmallMuted.copyWith(height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
