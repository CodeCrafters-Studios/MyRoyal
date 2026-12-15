import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/controllers/trip_detail_controller.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_format.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_widgets.dart';
import 'package:MyRoyal/base/design/colors.dart';
import 'package:MyRoyal/base/design/styles.dart';

/// 04 · Trip detail
class TripDetailView extends GetView<TripDetailController> {
  const TripDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const BtScaffold(
          title: 'Perjalanan Dinas',
          body: Center(child: CircularProgressIndicator(color: primary)),
        );
      }
      final t = controller.t;
      return BtScaffold(
        title: t.routeTitle,
        bottom: _actions(context, t),
        body: RefreshIndicator(
          color: primary,
          onRefresh: controller.load,
          child: ListView(
            padding: REdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              if (t.status == TripStatus.rejected) ...[
                BtBanner(
                  kind: BtBannerKind.error,
                  title: 'Pengajuan ditolak',
                  text: t.rejectNote ?? 'Ditolak atasan.',
                ),
                SizedBox(height: 12.h),
              ],
              if (t.status == TripStatus.cancelled) ...[
                const BtBanner(
                    title: 'Perjalanan dibatalkan',
                    text: 'Pengajuan ini tidak berlaku lagi.'),
                SizedBox(height: 12.h),
              ],
              _HeaderCard(trip: t, onLetter: controller.openLetter),
              if (t.status.index >= TripStatus.approved.index &&
                  t.status != TripStatus.rejected &&
                  t.status != TripStatus.cancelled) ...[
                BtSectionTitle('Perjalanan'),
                _DriveTimeline(trip: t),
                BtSectionTitle(
                  'Kunjungan',
                  trailing: Text('${t.visits.length} dicatat',
                      style: TS.bodySmall.copyWith(color: greyText)),
                ),
                if (t.visits.isEmpty)
                  const BtEmpty(
                    icon: Icons.flag_rounded,
                    title: 'Belum ada kunjungan',
                    message:
                        'Catat customer, pameran, atau kota yang Anda kunjungi. Masuk ke Laporan Kunjungan.',
                  )
                else
                  _VisitList(visits: t.visits),
              ] else ...[
                BtSectionTitle('Rincian pengajuan'),
                _RequestInfo(trip: t),
              ],
            ],
          ),
        ),
      );
    });
  }

  Widget _actions(BuildContext context, Trip t) {
    final c = controller;
    final busy = c.isBusy.value;
    switch (t.status) {
      case TripStatus.submitted:
      case TripStatus.draft:
        // N6 · Mulai sebelum disetujui
        return BtBottomBar(children: [
          const BtButton(text: 'Mulai Perjalanan', onPressed: null),
          Text(
            'Perjalanan bisa dimulai setelah disetujui atasan.',
            style: TS.bodySmall.copyWith(color: greyText),
          ),
          _TextAction('Batalkan Pengajuan',
              onTap: () => _confirmCancel(context, t)),
        ]);
      case TripStatus.approved:
      case TripStatus.inProgress:
        return BtBottomBar(children: [
          if (t.isTracked)
            BtButton(
              text: 'Mulai Perjalanan',
              loading: busy,
              onPressed: () => _start(context),
            ),
          BtButton(
            text: 'Catat Kunjungan',
            icon: Icons.flag_rounded,
            style: BtButtonStyle.gold,
            onPressed: c.addVisit,
          ),
          if (t.status == TripStatus.inProgress)
            _TextAction('Selesaikan Perjalanan Dinas',
                onTap: () => _confirmFinish(context, t))
          else
            _TextAction('Batalkan Perjalanan',
                onTap: () => _confirmCancel(context, t)),
        ]);
      case TripStatus.completed:
        return BtBottomBar(children: [
          BtButton(text: 'Lihat Ringkasan', onPressed: c.openSummary),
        ]);
      case TripStatus.reportSubmitted:
      case TripStatus.reportRejected:
      case TripStatus.reportApproved:
      case TripStatus.settled:
        return BtBottomBar(children: [
          BtButton(text: 'Lihat Laporan Biaya', onPressed: c.openReport),
        ]);
      case TripStatus.rejected:
        return BtBottomBar(children: [
          BtButton(
              text: 'Salin ke Pengajuan Baru',
              icon: Icons.copy_rounded,
              onPressed: c.copyToNewRequest),
        ]);
      case TripStatus.cancelled:
        return const SizedBox.shrink();
    }
  }

  Future<void> _start(BuildContext context) async {
    if (!await controller.isGpsOn()) {
      // E1 · GPS mati — akses diblokir
      if (!context.mounted) return;
      await showBtSheet<void>(
        context,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.location_off_rounded, color: red, size: 36.w),
            SizedBox(height: 12.h),
            Text('GPS belum aktif', style: TS.titleMedium),
            SizedBox(height: 6.h),
            Text(
              'Perjalanan dinas dengan kendaraan dinas dicatat lewat GPS. Aktifkan lokasi lalu coba lagi.',
              style: TS.bodySmall.copyWith(color: greyText, height: 1.5),
            ),
            SizedBox(height: 20.h),
            BtButton(
              text: 'Aktifkan GPS',
              onPressed: () {
                Navigator.pop(context);
                Geolocator.openLocationSettings();
              },
            ),
          ],
        ),
      );
      return;
    }
    controller.startDrive();
  }

  Future<void> _confirmFinish(BuildContext context, Trip t) async {
    final ok = await showBtSheet<bool>(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Selesaikan perjalanan dinas?', style: TS.titleMedium),
          SizedBox(height: 6.h),
          Text(
            'Setelah selesai, Anda tidak bisa memulai perjalanan baru untuk Surat Tugas ini. '
            'Lanjutkan dengan membuat laporan biaya.',
            style: TS.bodySmall.copyWith(color: greyText, height: 1.5),
          ),
          SizedBox(height: 20.h),
          BtButton(
              text: 'Selesaikan',
              onPressed: () => Navigator.pop(context, true)),
          SizedBox(height: 10.h),
          BtButton(
              text: 'Batal',
              style: BtButtonStyle.outline,
              onPressed: () => Navigator.pop(context, false)),
        ],
      ),
    );
    if (ok == true) controller.finish();
  }

  /// N5 · Batalkan perjalanan (with paid advance → must be returned).
  Future<void> _confirmCancel(BuildContext context, Trip t) async {
    final reason =
        await showBtSheet<String>(context, child: _CancelSheet(trip: t));
    if (reason != null) controller.cancel(reason);
  }
}

class _TextAction extends StatelessWidget {
  const _TextAction(this.text, {required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: REdgeInsets.symmetric(vertical: 4, horizontal: 12),
        child: Text(text, style: TS.labelMedium.copyWith(color: red)),
      ),
    );
  }
}

class _CancelSheet extends StatefulWidget {
  const _CancelSheet({required this.trip});
  final Trip trip;

  @override
  State<_CancelSheet> createState() => _CancelSheetState();
}

class _CancelSheetState extends State<_CancelSheet> {
  final ctrl = TextEditingController();

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.trip;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Batalkan perjalanan ini?', style: TS.titleMedium),
        SizedBox(height: 6.h),
        Text(
          'Atasan dan HR akan diberi tahu. Pembatalan tidak bisa diurungkan.',
          style: TS.bodySmall.copyWith(color: greyText, height: 1.5),
        ),
        if (t.advancePaid && t.advanceTotal > 0) ...[
          SizedBox(height: 14.h),
          BtBanner(
            kind: BtBannerKind.warn,
            title: 'Uang muka sudah dibayar',
            text:
                'Kembalikan ${BtFormat.money(t.advanceTotal)} ke HR. HR akan mencatat pengembaliannya.',
          ),
        ],
        SizedBox(height: 16.h),
        const BtFieldLabel('Alasan pembatalan', required: true),
        BtTextField(
          controller: ctrl,
          hint: 'Contoh: Jadwal klien diundur',
          maxLines: 3,
          onChanged: (_) => setState(() {}),
        ),
        SizedBox(height: 20.h),
        BtButton(
          text: 'Batalkan Perjalanan',
          style: BtButtonStyle.danger,
          onPressed: ctrl.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, ctrl.text.trim()),
        ),
        SizedBox(height: 10.h),
        BtButton(
            text: 'Kembali',
            style: BtButtonStyle.outline,
            onPressed: () => Navigator.pop(context)),
      ],
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.trip, required this.onLetter});
  final Trip trip;
  final VoidCallback onLetter;

  @override
  Widget build(BuildContext context) {
    final t = trip;
    final meta = TS.bodySmall.copyWith(color: appTextColor);
    return BtCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('No. Surat Tugas', style: TS.bodySmallMuted),
                    SizedBox(height: 2.h),
                    Text(
                      t.letterNumber ?? 'Diberikan HR setelah disetujui',
                      style: t.letterNumber != null
                          ? TS.titleSmall
                          : TS.bodyMedium.copyWith(color: darkGrey),
                    ),
                  ],
                ),
              ),
              if (t.letterNumber != null)
                BtLink('Lihat PDF', onTap: onLetter)
              else
                BtStatus(t.status),
            ],
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              Icon(Icons.calendar_today_outlined, size: 16.w, color: greyText),
              SizedBox(width: 6.w),
              Text(BtFormat.range(t.dateFrom, t.dateTo), style: meta),
              SizedBox(width: 16.w),
              Icon(
                t.isTracked
                    ? Icons.directions_car_rounded
                    : Icons.train_rounded,
                size: 16.w,
                color: greyText,
              ),
              SizedBox(width: 6.w),
              Flexible(
                  child: Text(t.transportLabel,
                      style: meta, overflow: TextOverflow.ellipsis)),
            ],
          ),
          if (t.approvals.isNotEmpty) ...[
            const BtDivider(),
            for (final a in t.approvals) _ApprovalRow(step: a),
          ],
          if (t.isTracked &&
              t.estimate != null &&
              t.status.index >= TripStatus.approved.index &&
              t.status != TripStatus.rejected) ...[
            const BtDivider(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(BtFormat.km1(t.drivenKm), style: TS.headlineSmall),
                SizedBox(width: 6.w),
                Text(
                  'km dari batas wajar ${BtFormat.km0(t.estimate!.limitKm)} km',
                  style: TS.bodySmall.copyWith(color: greyText),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            BtLimitBar(
                value: t.drivenKm, limit: t.estimate!.limitKm, height: 6),
          ],
        ],
      ),
    );
  }
}

class _ApprovalRow extends StatelessWidget {
  const _ApprovalRow({required this.step});
  final ApprovalStep step;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color, String state) = switch (step.state) {
      ApprovalState.approved => (
          Icons.check_circle_rounded,
          green,
          'disetujui'
        ),
      ApprovalState.rejected => (Icons.cancel_rounded, red, 'ditolak'),
      ApprovalState.pending => (Icons.schedule_rounded, btWarnIcon, 'menunggu'),
    };
    final who = step.name == 'Diketahui' ? step.name : '${step.name} · $state';
    return Padding(
      padding: REdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18.w, color: color),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.role, style: TS.labelLarge),
                SizedBox(height: 2.h),
                Text(who, style: TS.bodySmallMuted),
              ],
            ),
          ),
          if (step.at != null)
            Text(BtFormat.dateTime(step.at!),
                style: TS.bodySmallMuted.copyWith(color: darkGrey)),
        ],
      ),
    );
  }
}

class _DriveTimeline extends StatelessWidget {
  const _DriveTimeline({required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (final d in trip.drives) {
      rows.add(_DayRow(
        date: d.startedAt,
        child: BtCard(
          padding: REdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(d.title, style: TS.titleSmall)),
                  Text('${BtFormat.km1(d.distanceKm)} km',
                      style: TS.titleSmall),
                ],
              ),
              SizedBox(height: 3.h),
              Text(
                '${BtFormat.time(d.startedAt)} – ${BtFormat.time(d.endedAt ?? d.startedAt)} · ${BtFormat.duration(d.duration)}'
                '${d.stops > 0 ? ' · ${d.stops} berhenti' : ''}',
                style: TS.bodySmallMuted,
              ),
            ],
          ),
        ),
      ));
    }
    final next = trip.nextLeg;
    if (next != null && trip.isTracked) {
      rows.add(_DayRow(
        date:
            trip.drives.isNotEmpty ? trip.drives.last.startedAt : trip.dateFrom,
        muted: true,
        child: Container(
          width: double.infinity,
          padding: REdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(color: borderSubtle, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                      child: Text(next,
                          style: TS.titleSmall.copyWith(color: darkGrey))),
                  Text('—', style: TS.titleSmall.copyWith(color: darkGrey)),
                ],
              ),
              SizedBox(height: 3.h),
              Text('Belum dimulai',
                  style: TS.bodySmallMuted.copyWith(color: darkGrey)),
            ],
          ),
        ),
      ));
    }
    if (rows.isEmpty) {
      return BtEmpty(
        icon: Icons.directions_car_rounded,
        title: trip.isTracked ? 'Belum ada perjalanan' : 'Tanpa pelacakan GPS',
        message: trip.isTracked
            ? 'Tekan Mulai Perjalanan saat berangkat. Rute dicatat GPS, juga saat layar terkunci.'
            : '${trip.transportLabel} tidak dilacak GPS. Catat kunjungan dan simpan struk untuk laporan biaya.',
      );
    }
    return Column(children: rows);
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({required this.date, required this.child, this.muted = false});
  final DateTime date;
  final Widget child;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final color = muted ? darkGrey : appTextColor;
    return Padding(
      padding: REdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 34.w,
            child: Column(
              children: [
                Text(BtFormat.weekdayShort(date),
                    style: TS.caption.copyWith(color: darkGrey)),
                Text('${date.day}',
                    style: TS.titleMedium.copyWith(color: color)),
              ],
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _VisitList extends StatelessWidget {
  const _VisitList({required this.visits});
  final List<Visit> visits;

  @override
  Widget build(BuildContext context) {
    return BtCard(
      padding: REdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          for (var i = 0; i < visits.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: borderSubtle),
            Padding(
              padding: REdgeInsets.symmetric(vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.flag_rounded, size: 18.w, color: primary2),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                                child: Text(visits[i].place,
                                    style: TS.titleSmall)),
                            Text(
                              '${BtFormat.dayDate(visits[i].at).split(',').first} ${visits[i].at.day} · ${BtFormat.time(visits[i].at)}',
                              style:
                                  TS.bodySmallMuted.copyWith(color: darkGrey),
                            ),
                          ],
                        ),
                        SizedBox(height: 4.h),
                        Text(visits[i].result, style: TS.bodySmallMuted),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RequestInfo extends StatelessWidget {
  const _RequestInfo({required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final t = trip;
    return BtCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BtKeyValue('Jenis perjalanan', t.tripType.label),
          BtKeyValue('Tugas', t.task),
          for (var i = 0; i < t.destinations.length; i++)
            BtKeyValue(
              'Tujuan ${i + 1}',
              t.destinations[i].place.city,
              sub:
                  '${t.destinations[i].place.label} · ${BtFormat.rangeShort(t.destinations[i].dateFrom, t.destinations[i].dateTo)}',
            ),
          if (t.estimate != null)
            BtKeyValue(
              'Estimasi · batas wajar',
              '${BtFormat.km0(t.estimate!.estimateKm)} · ${BtFormat.km0(t.estimate!.limitKm)} km',
            ),
          if (t.advanceTotal > 0) ...[
            const BtDivider(),
            BtKeyValue('Uang muka', BtFormat.money(t.advanceTotal), bold: true),
          ],
        ],
      ),
    );
  }
}
