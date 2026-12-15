import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:MyRoyal/base/utils/dialog/app_dialog.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/repositories/business_trip_repository.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_format.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_widgets.dart';
import 'package:MyRoyal/base/design/colors.dart';
import 'package:MyRoyal/base/design/styles.dart';

/// 08 · Catat Kunjungan
class VisitFormView extends StatefulWidget {
  const VisitFormView({super.key});

  @override
  State<VisitFormView> createState() => _VisitFormViewState();
}

class _VisitFormViewState extends State<VisitFormView> {
  final repository = Get.find<BusinessTripRepository>();
  final Trip trip = Get.arguments as Trip;
  final placeCtrl = TextEditingController();
  final resultCtrl = TextEditingController();
  final now = DateTime.now();
  String kind = 'Customer';
  bool saving = false;

  // Dummy: reverse-geocoded current location.
  static const _currentAddress = 'Jl. Rungkut Industri III No. 18, Surabaya';

  @override
  void dispose() {
    placeCtrl.dispose();
    resultCtrl.dispose();
    super.dispose();
  }

  bool get valid => placeCtrl.text.trim().isNotEmpty && resultCtrl.text.trim().isNotEmpty;

  Future<void> _save() async {
    setState(() => saving = true);
    await repository.addVisit(
      trip.id,
      Visit(
        id: 'V-${now.millisecondsSinceEpoch}',
        at: now,
        place: placeCtrl.text.trim(),
        kind: kind,
        result: resultCtrl.text.trim(),
      ),
    );
    Get.back();
    AppDialogImpl().showSuccessTitledSnackBar(
      title: 'Kunjungan tersimpan',
      description: placeCtrl.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BtScaffold(
      title: 'Catat Kunjungan',
      bottom: BtBottomBar(children: [
        BtButton(text: 'Simpan Kunjungan', loading: saving, onPressed: valid ? _save : null),
      ]),
      body: ListView(
        padding: REdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Row(
            children: [
              Icon(Icons.schedule_rounded, size: 16.w, color: greyText),
              SizedBox(width: 6.w),
              Text(
                '${BtFormat.dayDate(now)} ${now.year} · ${BtFormat.time(now)}'
                '${trip.drives.isNotEmpty ? ' · Perjalanan ${trip.drives.length}' : ''}',
                style: TS.bodySmall.copyWith(color: greyText),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          BtCard(
            child: Row(
              children: [
                Icon(Icons.location_on_rounded, color: red, size: 22.w),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Lokasi saat ini', style: TS.labelLarge),
                      SizedBox(height: 3.h),
                      Text('$_currentAddress · ±8 m', style: TS.bodySmallMuted),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 20.h),
          const BtFieldLabel('Customer / pameran / kota'),
          BtTextField(
            controller: placeCtrl,
            hint: 'Cari atau ketik nama',
            prefixIcon: Icons.search_rounded,
            onChanged: (_) => setState(() {}),
          ),
          SizedBox(height: 20.h),
          const BtFieldLabel('Jenis kunjungan'),
          BtChoiceChips<String>(
            values: const ['Customer', 'Pameran', 'Lainnya'],
            selected: kind,
            label: (s) => s,
            onSelected: (s) => setState(() => kind = s),
          ),
          SizedBox(height: 20.h),
          const BtFieldLabel('Hasil kunjungan'),
          BtTextField(
            controller: resultCtrl,
            hint: 'Contoh: Presentasi proposal, klien minta revisi harga.',
            maxLines: 4,
            onChanged: (_) => setState(() {}),
          ),
          SizedBox(height: 14.h),
          Text(
            'Kunjungan ini masuk ke Laporan Kunjungan di laporan biaya.',
            style: TS.bodySmallMuted.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }
}
