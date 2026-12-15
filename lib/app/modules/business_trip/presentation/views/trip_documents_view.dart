import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:MyRoyal/base/utils/dialog/app_dialog.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/allowance_calculator.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/repositories/business_trip_repository.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_format.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_widgets.dart';
import 'package:MyRoyal/app/routes/app_pages.dart';
import 'package:MyRoyal/base/design/colors.dart';
import 'package:MyRoyal/base/design/styles.dart';

/// Loads one trip (and the HR rate table) for the read-only screens below.
class _TripLoader extends StatelessWidget {
  const _TripLoader({required this.title, required this.builder, this.bottom});
  final String title;
  final Widget Function(Trip trip, TripFormData form) builder;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final repo = Get.find<BusinessTripRepository>();
    final id = Get.arguments as String;
    return FutureBuilder<List<Object>>(
      future: Future.wait<Object>([repo.getTrip(id), repo.getFormData()]),
      builder: (context, snap) => BtScaffold(
        title: title,
        bottom: snap.hasData ? bottom : null,
        body: !snap.hasData
            ? const Center(child: CircularProgressIndicator(color: primary))
            : builder(snap.data![0] as Trip, snap.data![1] as TripFormData),
      ),
    );
  }
}

/// 12 · Surat Tugas (PDF). Rendered from data until the backend serves the PDF
/// (`letter_pdf_url`), which then opens in flutter_cached_pdfview.
class TripLetterView extends StatelessWidget {
  const TripLetterView({super.key});

  @override
  Widget build(BuildContext context) {
    return _TripLoader(
      title: 'Surat Tugas Dinas',
      bottom: BtBottomBar(children: [
        BtButton(
          text: 'Unduh PDF',
          onPressed: () => AppDialogImpl().showInfoSnackbar(
            title: 'Belum tersedia',
            description: 'PDF dibuat server setelah API Perjalanan Dinas siap.',
          ),
        ),
      ]),
      builder: (t, form) {
        final e = t.employee;
        final label = TS.bodySmallMuted;
        final value = TS.bodySmall;
        Widget row(String l, String v) => Padding(
              padding: REdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 92.w, child: Text(l, style: label)),
                  Text(': ', style: value),
                  Expanded(child: Text(v, style: value)),
                ],
              ),
            );
        Widget sign(String role, String name, String sub) => Expanded(
              child: Column(
                children: [
                  Text(role, style: label),
                  SizedBox(height: 6.h),
                  Container(
                    padding: REdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      border: Border.all(color: green),
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                    child: Text('TTD digital', style: TS.caption.copyWith(color: green)),
                  ),
                  SizedBox(height: 6.h),
                  Text(name, style: TS.labelSmall),
                  Text(sub, style: TS.bodyMini.copyWith(color: greyText)),
                ],
              ),
            );
        final approver = t.approvals.where((a) => a.role == 'Atasan').firstOrNull;
        return ListView(
          padding: REdgeInsets.all(16),
          children: [
            Container(
              padding: REdgeInsets.all(18),
              decoration: BoxDecoration(color: white, boxShadow: Shadows.small, borderRadius: BorderRadius.circular(4.r)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: Text('SURAT TUGAS DINAS', style: TS.titleSmall)),
                  Center(child: Text('No : ${t.letterNumber ?? '-'}', style: value)),
                  SizedBox(height: 14.h),
                  row('Nama', e.name),
                  row('Jabatan / Grade', '${e.position} / ${e.grade}'),
                  row('Bagian / Departemen', '${e.department} (${e.businessUnit})'),
                  row('Jenis perjalanan', t.tripType.label),
                  row('Tugas', t.task),
                  row('Kota tujuan', t.destinations.map((d) => d.place.city).join(' / ')),
                  row('Tanggal berangkat', t.destinations.map((d) => BtFormat.date(d.dateFrom)).join(' / ')),
                  row('Tanggal pulang', t.destinations.map((d) => BtFormat.date(d.dateTo)).join(' / ')),
                  row('Kendaraan', t.transportLabel),
                  if (t.advance.isNotEmpty) ...[
                    SizedBox(height: 10.h),
                    Text('Uang muka perjalanan dinas', style: TS.labelSmall),
                    for (final a in t.advance)
                      Padding(
                        padding: REdgeInsets.only(left: 12, top: 3),
                        child: Row(children: [
                          Expanded(child: Text(a.category.label, style: value)),
                          Text(BtFormat.money(a.amount), style: value),
                        ]),
                      ),
                    Padding(
                      padding: REdgeInsets.only(left: 12, top: 3),
                      child: Row(children: [
                        Expanded(child: Text('Total uang muka', style: TS.labelSmall)),
                        Text(BtFormat.money(t.advanceTotal), style: TS.labelSmall),
                      ]),
                    ),
                  ],
                  SizedBox(height: 16.h),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      sign('Dibuat oleh', e.name, '10 Des 2026'),
                      sign('Disetujui oleh', approver?.name ?? '-', 'Department Head'),
                      sign('Diketahui oleh', 'HRD & PGA', '10 Des 2026'),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  Align(alignment: Alignment.centerRight, child: Text('F-HGA-18/01', style: label)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// 16 · Detail Riwayat (settled trip)
class TripHistoryView extends StatelessWidget {
  const TripHistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return _TripLoader(
      title: 'Detail Riwayat',
      builder: (t, form) {
        final calc = AllowanceCalculator(form.allowance);
        final meal = calc.mealDays(t.destinations);
        final sub = TS.bodySmallMuted;
        int sum(ExpenseCategory c) => t.expenses.where((e) => e.category == c).fold(0, (s, e) => s + e.amount);
        int count(ExpenseCategory c) => t.expenses.where((e) => e.category == c).length;
        final fuelL = t.expenses.fold<double>(0, (s, e) => s + (e.litres ?? 0));
        final mealTotal = t.advance.any((a) => a.category == ExpenseCategory.meal) ? calc.total(meal) : 0;
        final total = mealTotal + t.expenseTotal;
        final balance = total - t.advanceTotal;
        Widget small(String l, String v) => Padding(
              padding: REdgeInsets.symmetric(vertical: 5),
              child: Row(children: [Expanded(child: Text(l, style: sub)), Text(v, style: TS.labelLarge)]),
            );
        Widget fig(String v, String l) => Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(v, style: TS.titleSmall),
                  SizedBox(height: 2.h),
                  Text(l, style: sub),
                ],
              ),
            );
        return ListView(
          padding: REdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            BtCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(child: Text('No. ${t.letterNumber ?? '-'}', style: TS.labelMedium.copyWith(color: darkGrey))),
                    BtStatus(t.status),
                  ]),
                  SizedBox(height: 10.h),
                  Text(t.routeTitle, style: TS.titleMedium),
                  SizedBox(height: 8.h),
                  Text('${BtFormat.dayDateFull(t.dateFrom)} · ${t.transportLabel} · ${t.tripType.label}', style: sub),
                  SizedBox(height: 8.h),
                  Text('Tugas: ${t.task}', style: TS.bodySmall),
                ],
              ),
            ),
            SizedBox(height: 16.h),
            BtCard(
              child: Row(children: [
                fig('${BtFormat.km1(t.drivenKm)} km', 'Jarak GPS'),
                fig(BtFormat.duration(Duration(minutes: t.driveMinutes)), 'Durasi'),
                fig('${t.visits.length}', 'Kunjungan'),
              ]),
            ),
            for (final f in t.flags) ...[
              SizedBox(height: 16.h),
              BtBanner(
                kind: f.severity == FlagSeverity.ok ? BtBannerKind.ok : BtBannerKind.warn,
                title: f.title,
                text: f.message,
              ),
            ],
            SizedBox(height: 16.h),
            BtCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Rincian biaya', style: TS.titleSmall),
                  SizedBox(height: 8.h),
                  if (mealTotal > 0)
                    small('Uang makan · ${calc.breakdown(meal, BtFormat.money)}', BtFormat.money(mealTotal)),
                  if (count(ExpenseCategory.lodging) > 0)
                    small('Hotel · ${count(ExpenseCategory.lodging)} struk', BtFormat.money(sum(ExpenseCategory.lodging))),
                  if (count(ExpenseCategory.fuel) > 0)
                    small('Bensin · ${count(ExpenseCategory.fuel)} struk · ${BtFormat.litres(fuelL)}', BtFormat.money(sum(ExpenseCategory.fuel))),
                  if (count(ExpenseCategory.toll) > 0)
                    small('Tol · ${count(ExpenseCategory.toll)} struk', BtFormat.money(sum(ExpenseCategory.toll))),
                  if (count(ExpenseCategory.parking) > 0)
                    small('Parkir · ${count(ExpenseCategory.parking)} struk', BtFormat.money(sum(ExpenseCategory.parking))),
                  const BtDivider(vertical: 8),
                  BtKeyValue('Total biaya', BtFormat.money(total)),
                  BtKeyValue('Uang muka diterima', '− ${BtFormat.money(t.advanceTotal)}'),
                  BtKeyValue(
                    balance >= 0 ? 'Kurang kas bon · dibayar 15 Des' : 'Lebih kas bon · dikembalikan',
                    BtFormat.money(balance.abs()),
                    bold: true,
                    valueColor: balance >= 0 ? green : red,
                  ),
                ],
              ),
            ),
            SizedBox(height: 16.h),
            BtCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Riwayat persetujuan', style: TS.titleSmall),
                  SizedBox(height: 8.h),
                  for (final a in t.approvals)
                    Padding(
                      padding: REdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.check_circle_rounded, color: green, size: 18.w),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(a.role, style: TS.labelLarge),
                                Text('${a.name}${a.at != null ? ' · ${BtFormat.dateTime(a.at!)}' : ''}', style: sub),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: 16.h),
            BtCard(
              padding: REdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                children: [
                  _DocRow(
                    icon: Icons.article_rounded,
                    text: 'Surat Tugas (PDF)',
                    onTap: () => Get.toNamed(Routes.BUSINESS_TRIP_LETTER, arguments: t.id),
                  ),
                  const Divider(height: 1, color: borderSubtle),
                  _DocRow(
                    icon: Icons.receipt_long_rounded,
                    text: 'Laporan Biaya (PDF)',
                    onTap: () => AppDialogImpl().showInfoSnackbar(
                      title: 'Belum tersedia',
                      description: 'PDF dibuat server setelah API siap.',
                    ),
                  ),
                  const Divider(height: 1, color: borderSubtle),
                  _DocRow(icon: Icons.flag_rounded, text: 'Laporan Kunjungan · ${t.visits.length} kunjungan', onTap: () {}),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DocRow extends StatelessWidget {
  const _DocRow({required this.icon, required this.text, required this.onTap});
  final IconData icon;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: REdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: primary, size: 20.w),
            SizedBox(width: 12.w),
            Expanded(child: Text(text, style: TS.titleSmall)),
            Icon(Icons.chevron_right_rounded, color: darkGrey, size: 20.w),
          ],
        ),
      ),
    );
  }
}
