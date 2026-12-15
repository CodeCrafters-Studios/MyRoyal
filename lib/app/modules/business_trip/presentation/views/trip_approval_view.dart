import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/controllers/trip_approval_controller.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_format.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_widgets.dart';
import 'package:MyRoyal/app/routes/app_pages.dart';
import 'package:MyRoyal/base/design/colors.dart';
import 'package:MyRoyal/base/design/styles.dart';
import 'package:signature/signature.dart';

/// 07 · "Perjalanan Dinas" tab inside Persetujuan.
class TripApprovalTab extends GetView<TripApprovalController> {
  const TripApprovalTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final c = controller;
      return RefreshIndicator(
        color: primary,
        onRefresh: c.load,
        child: ListView(
          padding: REdgeInsets.fromLTRB(16, 16, 16, 120),
          children: [
            Row(
              children: [
                _Pill(
                  text: 'Pengajuan · ${c.trips.length}',
                  selected: c.kind.value == ApprovalKind.trip,
                  onTap: () => c.kind.value = ApprovalKind.trip,
                ),
                SizedBox(width: 8.w),
                _Pill(
                  text: 'Laporan · ${c.reports.length}',
                  selected: c.kind.value == ApprovalKind.report,
                  onTap: () => c.kind.value = ApprovalKind.report,
                ),
              ],
            ),
            SizedBox(height: 16.h),
            if (c.isLoading.value && c.count == 0)
              Padding(
                padding: REdgeInsets.only(top: 80),
                child: const Center(child: CircularProgressIndicator(color: primary)),
              )
            else if (c.items.isEmpty)
              BtEmpty(
                icon: Icons.task_alt_rounded,
                title: c.kind.value == ApprovalKind.trip ? 'Tidak ada pengajuan' : 'Tidak ada laporan',
                message: 'Semua sudah ditinjau. Pengajuan baru dari tim Anda muncul di sini.',
              )
            else
              for (final item in c.items) ...[
                item.kind == ApprovalKind.trip
                    ? _TripRequestCard(item: item, controller: c)
                    : _ReportCard(item: item),
                SizedBox(height: 16.h),
              ],
          ],
        ),
      );
    });
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.selected, required this.onTap});
  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20.r),
      child: Container(
        padding: REdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? primary : white,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: selected ? primary : borderSubtle),
        ),
        child: Text(text, style: TS.labelMedium.copyWith(color: selected ? white : greyText)),
      ),
    );
  }
}

class _CardHeader extends StatelessWidget {
  const _CardHeader({required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final e = trip.employee;
    return Row(
      children: [
        BtAvatar(e.initials, size: 36),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(e.name, style: TS.titleSmall),
              Text('${e.position} · ${e.businessUnit}', style: TS.bodySmallMuted),
            ],
          ),
        ),
        BtStatus(trip.status),
      ],
    );
  }
}

String _routeWithPlace(Trip t) {
  final last = t.destinations.last.place;
  final cities = t.destinations.map((d) => d.place.city).toList();
  if (cities.length == 1) return 'Kantor → ${last.label}, ${last.city}';
  return 'Kantor → ${cities.join(' → ')}';
}

class _TripRequestCard extends StatelessWidget {
  const _TripRequestCard({required this.item, required this.controller});
  final TripApprovalItem item;
  final TripApprovalController controller;

  @override
  Widget build(BuildContext context) {
    final t = item.trip;
    final sub = TS.bodySmallMuted;
    return BtCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeader(trip: t),
          SizedBox(height: 14.h),
          Text(_routeWithPlace(t), style: TS.titleSmall),
          SizedBox(height: 4.h),
          Text('${BtFormat.range(t.dateFrom, t.dateTo)} · ${t.transportLabel} · ${t.tripType.label}', style: sub),
          SizedBox(height: 12.h),
          Container(
            padding: REdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: btMutedBg, borderRadius: BorderRadius.circular(10.r)),
            child: Column(
              children: [
                _MiniRow('Tugas', t.task),
                if (t.estimate != null)
                  _MiniRow(
                    'Estimasi · batas wajar',
                    '${BtFormat.km0(t.estimate!.estimateKm)} km · ${BtFormat.km0(t.estimate!.limitKm)} km',
                  ),
                _MiniRow('Uang muka', BtFormat.money(t.advanceTotal)),
              ],
            ),
          ),
          SizedBox(height: 14.h),
          Row(
            children: [
              Expanded(
                child: BtButton(
                  text: 'Tolak',
                  style: BtButtonStyle.dangerOutline,
                  onPressed: () => showRejectSheet(context, item, controller),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: BtButton(
                  text: 'Setujui',
                  onPressed: () => showApproveSheet(context, item, controller),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniRow extends StatelessWidget {
  const _MiniRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: REdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TS.bodySmallMuted),
          SizedBox(width: 12.w),
          Expanded(child: Text(value, textAlign: TextAlign.end, style: TS.labelMedium)),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.item});
  final TripApprovalItem item;

  @override
  Widget build(BuildContext context) {
    final t = item.trip;
    final warns = t.flags.where((f) => f.severity == FlagSeverity.warn).length;
    return BtCard(
      onTap: () => Get.toNamed(Routes.BUSINESS_TRIP_REPORT_REVIEW, arguments: item),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeader(trip: t),
          SizedBox(height: 14.h),
          Text(t.routeTitle, style: TS.titleSmall),
          SizedBox(height: 4.h),
          Text(
            '${BtFormat.range(t.dateFrom, t.dateTo)} · ${t.transportLabel} · ${BtFormat.km0(t.drivenKm)} km GPS',
            style: TS.bodySmallMuted,
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              if (warns > 0) ...[
                Icon(Icons.warning_rounded, color: btWarnIcon, size: 16.w),
                SizedBox(width: 6.w),
                Text('$warns perlu perhatian', style: TS.labelMedium.copyWith(color: btWarn)),
              ] else ...[
                Icon(Icons.check_circle_rounded, color: green, size: 16.w),
                SizedBox(width: 6.w),
                Text('Pemeriksaan lolos', style: TS.labelMedium.copyWith(color: green)),
              ],
              const Spacer(),
              Text(BtFormat.money(t.expenseTotal), style: TS.titleSmall),
            ],
          ),
          SizedBox(height: 14.h),
          BtButton(
            text: 'Tinjau Laporan',
            style: BtButtonStyle.outline,
            onPressed: () => Get.toNamed(Routes.BUSINESS_TRIP_REPORT_REVIEW, arguments: item),
          ),
        ],
      ),
    );
  }
}

Widget _summaryBox(TripApprovalItem item) {
  final t = item.trip;
  return Container(
    padding: REdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(color: btMutedBg, borderRadius: BorderRadius.circular(10.r)),
    child: Column(
      children: [
        _MiniRow('Karyawan', '${t.employee.name} · ${t.employee.position}'),
        _MiniRow('Rute', _routeWithPlace(t)),
        _MiniRow('Tanggal', '${BtFormat.range(t.dateFrom, t.dateTo)} · ${t.transportLabel}'),
        if (item.kind == ApprovalKind.trip)
          _MiniRow('Uang muka', BtFormat.money(t.advanceTotal))
        else
          _MiniRow('Total biaya', BtFormat.money(t.expenseTotal)),
      ],
    ),
  );
}

/// 07a · Konfirmasi setujui (tanda tangan)
Future<void> showApproveSheet(BuildContext context, TripApprovalItem item, TripApprovalController c) async {
  final done = await showBtSheet<bool>(context, child: _ApproveSheet(item: item, controller: c));
  if (done == true && item.kind == ApprovalKind.report) Get.back();
}

/// 07b · Konfirmasi tolak
Future<void> showRejectSheet(BuildContext context, TripApprovalItem item, TripApprovalController c, {String? note}) async {
  final done = await showBtSheet<bool>(context, child: _RejectSheet(item: item, controller: c, initialNote: note));
  if (done == true && item.kind == ApprovalKind.report) Get.back();
}

class _ApproveSheet extends StatefulWidget {
  const _ApproveSheet({required this.item, required this.controller});
  final TripApprovalItem item;
  final TripApprovalController controller;

  @override
  State<_ApproveSheet> createState() => _ApproveSheetState();
}

class _ApproveSheetState extends State<_ApproveSheet> {
  final sig = SignatureController(penStrokeWidth: 2.5, penColor: primary, exportBackgroundColor: white);
  late Uint8List? saved = widget.controller.savedSignature.value;
  bool remember = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    sig.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    sig.dispose();
    super.dispose();
  }

  bool get hasSignature => saved != null || sig.isNotEmpty;

  Future<void> _approve() async {
    setState(() => saving = true);
    final bytes = saved ?? await sig.toPngBytes();
    await widget.controller.approve(widget.item, signature: bytes, remember: remember);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final isTrip = widget.item.kind == ApprovalKind.trip;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(isTrip ? 'Setujui pengajuan ini?' : 'Setujui laporan ini?', style: TS.titleMedium),
        SizedBox(height: 6.h),
        Text(
          isTrip
              ? 'Tanda tangan Anda dibubuhkan pada Surat Tugas (F-HGA-18) dan dikirim ke HRD & PGA.'
              : 'Tanda tangan Anda dibubuhkan pada Laporan Biaya (F-HRD-08) dan dikirim ke HRD untuk pembayaran.',
          style: TS.bodySmall.copyWith(color: greyText, height: 1.5),
        ),
        SizedBox(height: 14.h),
        _summaryBox(widget.item),
        SizedBox(height: 18.h),
        Row(
          children: [
            Expanded(child: Text('Tanda tangan', style: TS.labelLarge)),
            BtLink('Ulangi', onTap: () => setState(() {
                  saved = null;
                  sig.clear();
                })),
          ],
        ),
        SizedBox(height: 8.h),
        Container(
          height: 150.h,
          decoration: BoxDecoration(
            color: white,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: borderSubtle, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              if (saved != null)
                Center(child: Image.memory(saved!, fit: BoxFit.contain))
              else
                Signature(controller: sig, backgroundColor: white, height: 150.h),
              if (saved == null && sig.isEmpty)
                IgnorePointer(
                  child: Center(
                    child: Text('Tanda tangan di sini', style: TS.bodySmall.copyWith(color: appHintColor)),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 8.h,
                child: IgnorePointer(
                  child: Text(
                    'Rina Kartika · Department Head · ${BtFormat.date(DateTime.now())}',
                    textAlign: TextAlign.center,
                    style: TS.caption.copyWith(color: darkGrey),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 10.h),
        InkWell(
          onTap: () => setState(() => remember = !remember),
          child: Row(
            children: [
              Checkbox(
                value: remember,
                activeColor: primary,
                visualDensity: VisualDensity.compact,
                onChanged: (v) => setState(() => remember = v ?? true),
              ),
              Expanded(
                child: Text('Simpan tanda tangan untuk persetujuan berikutnya', style: TS.bodySmall),
              ),
            ],
          ),
        ),
        SizedBox(height: 14.h),
        Row(
          children: [
            Expanded(
              child: BtButton(text: 'Batal', style: BtButtonStyle.outline, onPressed: () => Navigator.pop(context)),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: BtButton(text: 'Setujui', loading: saving, onPressed: hasSignature ? _approve : null),
            ),
          ],
        ),
      ],
    );
  }
}

class _RejectSheet extends StatefulWidget {
  const _RejectSheet({required this.item, required this.controller, this.initialNote});
  final TripApprovalItem item;
  final TripApprovalController controller;
  final String? initialNote;

  @override
  State<_RejectSheet> createState() => _RejectSheetState();
}

class _RejectSheetState extends State<_RejectSheet> {
  late final ctrl = TextEditingController(text: widget.initialNote);
  bool saving = false;
  bool tried = false;

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTrip = widget.item.kind == ApprovalKind.trip;
    final empty = ctrl.text.trim().isEmpty;
    final first = widget.item.trip.employee.name.split(' ').first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(isTrip ? 'Tolak pengajuan ini?' : 'Kembalikan laporan ini?', style: TS.titleMedium),
        SizedBox(height: 6.h),
        Text(
          isTrip
              ? 'Pengajuan yang ditolak tidak bisa diajukan ulang. $first perlu membuat pengajuan baru.'
              : 'Laporan dikembalikan ke $first untuk diperbaiki lalu dikirim ulang.',
          style: TS.bodySmall.copyWith(color: greyText, height: 1.5),
        ),
        SizedBox(height: 14.h),
        _summaryBox(widget.item),
        SizedBox(height: 18.h),
        const BtFieldLabel('Alasan penolakan', required: true),
        BtTextField(
          controller: ctrl,
          maxLines: 4,
          maxLength: 300,
          hint: 'Jelaskan alasannya agar karyawan bisa memperbaiki',
          // N2 · Alasan penolakan kosong
          errorText: tried && empty ? 'Alasan wajib diisi sebelum menolak.' : null,
          onChanged: (_) => setState(() {}),
        ),
        SizedBox(height: 6.h),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            '${ctrl.text.length}/300 · dikirim ke karyawan',
            style: TS.caption.copyWith(color: darkGrey),
          ),
        ),
        SizedBox(height: 14.h),
        Row(
          children: [
            Expanded(
              child: BtButton(text: 'Batal', style: BtButtonStyle.outline, onPressed: () => Navigator.pop(context)),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: BtButton(
                text: isTrip ? 'Tolak Pengajuan' : 'Kembalikan',
                style: BtButtonStyle.danger,
                loading: saving,
                onPressed: empty
                    ? null
                    : () async {
                        setState(() => saving = true);
                        await widget.controller.reject(widget.item, ctrl.text.trim());
                        if (context.mounted) Navigator.pop(context, true);
                      },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 11 · Tinjau Laporan Biaya (approver: approve or reject only)
class ReportReviewView extends StatefulWidget {
  const ReportReviewView({super.key});

  @override
  State<ReportReviewView> createState() => _ReportReviewViewState();
}

class _ReportReviewViewState extends State<ReportReviewView> {
  final c = Get.find<TripApprovalController>();
  final item = Get.arguments as TripApprovalItem;
  final note = TextEditingController();
  bool noteError = false;

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  int _sum(Iterable<ExpenseCategory> cats) =>
      item.trip.expenses.where((e) => cats.contains(e.category)).fold(0, (s, e) => s + e.amount);

  @override
  Widget build(BuildContext context) {
    final t = item.trip;
    final e = t.employee;
    final fuel = t.expenses.where((x) => x.category == ExpenseCategory.fuel).toList();
    final fuelCount = t.expenses.where((x) => x.category == ExpenseCategory.fuel).length;
    return BtScaffold(
      title: 'Tinjau Laporan Biaya',
      bottom: BtBottomBar(children: [
        Row(
          children: [
            Expanded(
              child: BtButton(
                text: 'Tolak',
                style: BtButtonStyle.dangerOutline,
                onPressed: () {
                  if (note.text.trim().isEmpty) {
                    setState(() => noteError = true);
                  }
                  showRejectSheet(context, item, c, note: note.text.trim());
                },
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(child: BtButton(text: 'Setujui', onPressed: () => showApproveSheet(context, item, c))),
          ],
        ),
      ]),
      body: ListView(
        padding: REdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Row(
            children: [
              BtAvatar(e.initials, size: 40),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.name, style: TS.titleSmall),
                    Text(
                      '${e.position} · ${e.businessUnit} · ${t.letterNumber ?? ''}',
                      style: TS.bodySmallMuted,
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          Text(t.routeTitle, style: TS.titleMedium),
          SizedBox(height: 4.h),
          Text(
            '${BtFormat.range(t.dateFrom, t.dateTo)} · ${t.transportLabel} · ${BtFormat.km0(t.drivenKm)} km GPS',
            style: TS.bodySmallMuted,
          ),
          SizedBox(height: 16.h),
          BtCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Perlu perhatian', style: TS.titleSmall),
                SizedBox(height: 4.h),
                for (final f in t.flags)
                  BtCheckRow(
                    flag: f,
                    extra: f.code == 'ROUTE_OVER_LIMIT' && t.routeReason != null
                        ? Container(
                            margin: REdgeInsets.only(top: 6),
                            padding: REdgeInsets.only(left: 10),
                            decoration: const BoxDecoration(border: Border(left: BorderSide(color: borderSubtle, width: 2))),
                            child: Text('“${t.routeReason}”', style: TS.bodySmall.copyWith(height: 1.5)),
                          )
                        : null,
                  ),
              ],
            ),
          ),
          SizedBox(height: 16.h),
          BtCard(
            padding: REdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                BtKeyValue('Hotel', BtFormat.money(_sum([ExpenseCategory.lodging])), padding: REdgeInsets.symmetric(vertical: 12)),
                const Divider(height: 1, color: borderSubtle),
                BtKeyValue('Makan & uang saku', BtFormat.money(_sum([ExpenseCategory.meal, ExpenseCategory.pocket])),
                    padding: REdgeInsets.symmetric(vertical: 12)),
                const Divider(height: 1, color: borderSubtle),
                BtKeyValue(
                  'Bensin${fuelCount > 0 ? ' · ${fuel.length} struk' : ''}',
                  BtFormat.money(_sum([ExpenseCategory.fuel])),
                  padding: REdgeInsets.symmetric(vertical: 12),
                ),
                const Divider(height: 1, color: borderSubtle),
                BtKeyValue('Tol & parkir', BtFormat.money(_sum([ExpenseCategory.toll, ExpenseCategory.parking])),
                    padding: REdgeInsets.symmetric(vertical: 12)),
                const Divider(height: 1, color: borderSubtle),
                BtKeyValue(
                  'Total · uang muka ${BtFormat.money(t.advanceTotal)}',
                  BtFormat.money(t.expenseTotal),
                  bold: true,
                  padding: REdgeInsets.symmetric(vertical: 12),
                ),
              ],
            ),
          ),
          SizedBox(height: 14.h),
          BtLink('Lihat struk & Laporan Kunjungan', icon: Icons.chevron_right_rounded, onTap: () {}),
          SizedBox(height: 14.h),
          const BtFieldLabel('Catatan'),
          BtTextField(
            controller: note,
            maxLines: 3,
            hint: 'Wajib diisi bila laporan ditolak',
            errorText: noteError && note.text.trim().isEmpty ? 'Tulis catatan sebelum menolak.' : null,
            onChanged: (_) => setState(() => noteError = false),
          ),
        ],
      ),
    );
  }
}
