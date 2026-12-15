import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/controllers/trip_summary_controller.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_format.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_widgets.dart';
import 'package:MyRoyal/base/design/colors.dart';
import 'package:MyRoyal/base/design/styles.dart';

/// 06 · Ringkasan Perjalanan (G1, N8)
class TripSummaryView extends GetView<TripSummaryController> {
  const TripSummaryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const BtScaffold(
          title: 'Ringkasan Perjalanan',
          body: Center(child: CircularProgressIndicator(color: primary)),
        );
      }
      final c = controller;
      final t = c.t;
      return BtScaffold(
        title: 'Ringkasan Perjalanan',
        bottom: BtBottomBar(children: [
          if (c.reasonMissing.value)
            const BtBanner(
              kind: BtBannerKind.error,
              text: 'Laporan biaya belum bisa dibuat. Tulis alasan rute melebihi batas wajar dulu.',
            ),
          BtButton(
            text: 'Buat Laporan Biaya',
            onPressed: () {
              if (!c.createReport()) _editReason(context);
            },
          ),
        ]),
        body: ListView(
          padding: EdgeInsets.only(bottom: 24.h),
          children: [
            if (t.isTracked) const BtMap(height: 190, showPlanned: true, seed: 5),
            Padding(
              padding: REdgeInsets.fromLTRB(16, 18, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.routeTitle, style: TS.titleLarge),
                  SizedBox(height: 4.h),
                  Text(
                    '${BtFormat.range(t.dateFrom, t.dateTo)} · ${t.transportLabel}'
                    '${t.isTracked ? ' · ${t.drives.length} perjalanan' : ''} · ${t.visits.length} kunjungan',
                    style: TS.bodySmallMuted,
                  ),
                  if (t.isTracked) ...[
                    SizedBox(height: 16.h),
                    _Figures(trip: t),
                    SizedBox(height: 16.h),
                    _LimitCard(controller: c, onEdit: () => _editReason(context)),
                    for (final f in t.flags.where((f) => f.severity != FlagSeverity.ok)) ...[
                      SizedBox(height: 12.h),
                      BtBanner(kind: BtBannerKind.warn, text: f.message),
                    ],
                    SizedBox(height: 16.h),
                    BtCard(
                      padding: REdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Column(
                        children: [
                          for (var i = 0; i < t.drives.length; i++) ...[
                            if (i > 0) const Divider(height: 1, color: borderSubtle),
                            BtKeyValue(
                              '${BtFormat.dayDate(t.drives[i].startedAt).split(',').first} ${t.drives[i].startedAt.day} · ${t.drives[i].title}',
                              '${BtFormat.km1(t.drives[i].distanceKm)} km',
                              padding: REdgeInsets.symmetric(vertical: 12),
                              onTap: () {},
                            ),
                          ],
                        ],
                      ),
                    ),
                  ] else ...[
                    SizedBox(height: 16.h),
                    BtBanner(
                      text: '${t.transportLabel} tidak dilacak GPS, jadi tidak ada pemeriksaan jarak dan BBM. '
                          'Lanjutkan dengan laporan biaya beserta struknya.',
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Future<void> _editReason(BuildContext context) async {
    final reason = await showBtSheet<String>(
      context,
      child: _ReasonSheet(
        initial: controller.t.routeReason,
        overKm: controller.overKm,
        showError: controller.reasonMissing.value,
      ),
    );
    if (reason != null) controller.saveReason(reason);
  }
}

class _Figures extends StatelessWidget {
  const _Figures({required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final sub = TS.bodySmallMuted;
    Widget fig(String v, String unit, String label) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(TextSpan(children: [
                TextSpan(text: v, style: TS.titleLarge),
                if (unit.isNotEmpty) TextSpan(text: ' $unit', style: TS.bodySmall.copyWith(color: greyText)),
              ])),
              SizedBox(height: 2.h),
              Text(label, style: sub),
            ],
          ),
        );
    final h = trip.driveMinutes ~/ 60;
    final m = trip.driveMinutes % 60;
    return IntrinsicHeight(
      child: Row(
        children: [
          fig(BtFormat.km0(trip.drivenKm), 'km', 'Jarak GPS'),
          const VerticalDivider(color: borderSubtle, width: 20),
          fig('$h j $m m', '', 'Waktu berkendara'),
          const VerticalDivider(color: borderSubtle, width: 20),
          fig('${trip.stopCount}', '', 'Berhenti'),
        ],
      ),
    );
  }
}

class _LimitCard extends StatelessWidget {
  const _LimitCard({required this.controller, required this.onEdit});
  final TripSummaryController controller;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final t = controller.t;
    final e = t.estimate!;
    final over = controller.overKm;
    final legend = TS.bodySmallMuted;
    Widget dot(Color c) => Container(width: 8.w, height: 8.w, color: c);
    return BtCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Jarak vs batas wajar', style: TS.titleSmall)),
              if (over > 0)
                Row(children: [
                  Container(width: 6.w, height: 6.w, decoration: const BoxDecoration(color: urgentColor, shape: BoxShape.circle)),
                  SizedBox(width: 6.w),
                  Text('Lewat ${BtFormat.km0(over)} km', style: TS.labelMedium.copyWith(color: urgentColor)),
                ])
              else
                Text('Dalam batas', style: TS.labelMedium.copyWith(color: green)),
            ],
          ),
          SizedBox(height: 14.h),
          BtLimitBar(value: t.drivenKm, limit: e.limitKm, estimate: e.estimateKm),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 14.w,
            runSpacing: 6.h,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 2, height: 10.h, color: primary),
                SizedBox(width: 6.w),
                Text('Estimasi ${BtFormat.km0(e.estimateKm)}', style: legend),
              ]),
              Row(mainAxisSize: MainAxisSize.min, children: [
                dot(primary2),
                SizedBox(width: 6.w),
                Text('Batas ${BtFormat.km0(e.limitKm)}', style: legend),
              ]),
              if (over > 0)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  dot(urgentColor),
                  SizedBox(width: 6.w),
                  Text('Lewat ${BtFormat.km0(over)}', style: legend),
                ]),
            ],
          ),
          if (over > 0) ...[
            const BtDivider(vertical: 14),
            Row(
              children: [
                Expanded(child: Text('Alasan', style: TS.labelLarge)),
                BtLink((t.routeReason ?? '').isEmpty ? 'Tambah alasan' : 'Ubah', onTap: onEdit),
              ],
            ),
            SizedBox(height: 4.h),
            if ((t.routeReason ?? '').isEmpty)
              Text(
                'Wajib diisi sebelum membuat laporan biaya.',
                style: TS.bodySmall.copyWith(color: controller.reasonMissing.value ? red : greyText),
              )
            else
              Text(
                '“${t.routeReason}”',
                style: TS.bodySmall.copyWith(color: neutral70, height: 1.5),
              ),
          ],
        ],
      ),
    );
  }
}

class _ReasonSheet extends StatefulWidget {
  const _ReasonSheet({this.initial, required this.overKm, required this.showError});
  final String? initial;
  final double overKm;
  final bool showError;

  @override
  State<_ReasonSheet> createState() => _ReasonSheetState();
}

class _ReasonSheetState extends State<_ReasonSheet> {
  late final ctrl = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final empty = ctrl.text.trim().isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Alasan melebihi batas wajar', style: TS.titleMedium),
        SizedBox(height: 6.h),
        Text(
          'Jarak GPS lewat ${BtFormat.km0(widget.overKm)} km dari batas. Alasan ini dibaca atasan saat meninjau laporan.',
          style: TS.bodySmall.copyWith(color: greyText, height: 1.5),
        ),
        SizedBox(height: 16.h),
        BtTextField(
          controller: ctrl,
          hint: 'Contoh: Tol Cipali ditutup di km 140, putar lewat Subang.',
          maxLines: 4,
          errorText: widget.showError && empty ? 'Alasan wajib diisi.' : null,
          onChanged: (_) => setState(() {}),
        ),
        SizedBox(height: 20.h),
        BtButton(
          text: 'Simpan Alasan',
          onPressed: empty ? null : () => Navigator.pop(context, ctrl.text.trim()),
        ),
      ],
    );
  }
}
