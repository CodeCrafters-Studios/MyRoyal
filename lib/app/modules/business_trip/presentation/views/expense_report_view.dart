import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/controllers/expense_report_controller.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_format.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_widgets.dart';
import 'package:MyRoyal/base/design/colors.dart';
import 'package:MyRoyal/base/design/styles.dart';

/// 09 · Laporan Biaya (N4 rejected report)
class ExpenseReportView extends GetView<ExpenseReportController> {
  const ExpenseReportView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const BtScaffold(
          title: 'Laporan Biaya',
          body: Center(child: CircularProgressIndicator(color: primary)),
        );
      }
      final c = controller;
      final t = c.t;
      final checks = c.checks;
      return BtScaffold(
        title: 'Laporan Biaya',
        bottom: c.editable
            ? BtBottomBar(children: [
                if (c.blockedByReason)
                  const BtBanner(
                    kind: BtBannerKind.error,
                    text: 'Tulis alasan rute melebihi batas wajar di Ringkasan Perjalanan sebelum mengirim.',
                  ),
                BtButton(
                  text: t.status == TripStatus.reportRejected ? 'Kirim Ulang Laporan' : 'Kirim Laporan',
                  loading: c.isSubmitting.value,
                  onPressed: c.blockedByReason ? null : c.submit,
                ),
              ])
            : null,
        body: ListView(
          padding: REdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.routeTitle, style: TS.titleMedium),
                      SizedBox(height: 4.h),
                      Text(
                        '${t.letterNumber ?? '-'} · ${BtFormat.range(t.dateFrom, t.dateTo)}',
                        style: TS.bodySmallMuted,
                      ),
                    ],
                  ),
                ),
                t.status == TripStatus.completed
                    ? Text('• Draft', style: TS.labelMedium.copyWith(color: darkGrey))
                    : BtStatus(t.status),
              ],
            ),
            if (t.status == TripStatus.reportRejected && t.reportRejectNote != null) ...[
              SizedBox(height: 14.h),
              BtBanner(kind: BtBannerKind.error, title: 'Laporan ditolak atasan', text: t.reportRejectNote!),
            ],
            if (checks.isNotEmpty) ...[
              SizedBox(height: 16.h),
              BtCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pemeriksaan otomatis', style: TS.titleSmall),
                    SizedBox(height: 4.h),
                    for (final f in checks) BtCheckRow(flag: f),
                  ],
                ),
              ),
            ],
            BtSectionTitle(
              'Rincian biaya',
              trailing: c.editable ? BtLink('Tambah', icon: Icons.add_rounded, onTap: () => c.addExpense()) : null,
            ),
            BtCard(
              padding: REdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                children: [
                  for (var i = 0; i < c.rows.length; i++) ...[
                    if (i > 0) const Divider(height: 1, color: borderSubtle),
                    BtKeyValue(
                      c.rows[i].label,
                      BtFormat.money(c.totalOf(c.rows[i])),
                      sub: c.subtitleOf(c.rows[i]),
                      padding: REdgeInsets.symmetric(vertical: 12),
                      onTap: () => c.openCategory(c.rows[i]),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: 16.h),
            BtCard(
              child: Column(
                children: [
                  BtKeyValue('Total biaya', BtFormat.money(c.total)),
                  BtKeyValue('Uang muka diterima', '− ${BtFormat.money(c.advanceReceived)}'),
                  const BtDivider(vertical: 6),
                  BtKeyValue(
                    c.balance >= 0 ? 'Kurang kas bon' : 'Lebih kas bon',
                    BtFormat.money(c.balance.abs()),
                    sub: c.balance >= 0 ? 'Dibayar perusahaan ke Anda' : 'Dikembalikan ke perusahaan',
                    bold: true,
                    valueColor: c.balance >= 0 ? green : red,
                  ),
                ],
              ),
            ),
            SizedBox(height: 16.h),
            Row(
              children: [
                Icon(Icons.flag_rounded, size: 16.w, color: primary2),
                SizedBox(width: 8.w),
                Text(
                  'Laporan Kunjungan · ${t.visits.length} kunjungan',
                  style: TS.labelMedium.copyWith(color: primary2),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }
}

/// 14 · Detail biaya (Hotel, Bensin, Tol, Parkir, Lain-lain)
class ExpenseCategoryView extends GetView<ExpenseReportController> {
  const ExpenseCategoryView({super.key});

  @override
  Widget build(BuildContext context) {
    final cat = Get.arguments as ExpenseCategory;
    return Obx(() {
      final c = controller;
      final items = c.of(cat);
      final missing = items.where((e) => e.receiptName == null).length;
      return BtScaffold(
        title: cat.label,
        bottom: c.editable
            ? BtBottomBar(children: [
                BtButton(
                  text: cat == ExpenseCategory.fuel ? 'Tambah Struk BBM' : 'Tambah ${cat.label}',
                  icon: Icons.add_rounded,
                  style: BtButtonStyle.outline,
                  onPressed: () => c.addExpense(cat),
                ),
              ])
            : null,
        body: ListView(
          padding: REdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            BtCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total ${cat.label.toLowerCase()}', style: TS.bodySmall.copyWith(color: greyText)),
                  SizedBox(height: 4.h),
                  Text(BtFormat.money(c.totalOf(cat)), style: TS.headlineSmall),
                  SizedBox(height: 4.h),
                  Text(
                    cat == ExpenseCategory.lodging
                        ? '${c.subtitleOf(cat).split(' · ').first} · plafon ${c.rate.levelLabel} ${BtFormat.money(c.rate.lodgingCap)}/malam'
                        : c.subtitleOf(cat),
                    style: TS.bodySmallMuted,
                  ),
                ],
              ),
            ),
            BtSectionTitle(
              'Rincian',
              trailing: c.editable ? Text('Ketuk untuk ubah', style: TS.bodySmall.copyWith(color: darkGrey)) : null,
            ),
            if (items.isEmpty)
              BtEmpty(
                icon: Icons.receipt_long_rounded,
                title: 'Belum ada ${cat.label.toLowerCase()}',
                message: 'Tambahkan biaya beserta foto struknya.',
              )
            else
              BtCard(
                padding: REdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Column(
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0) const Divider(height: 1, color: borderSubtle),
                      _ExpenseRow(
                        e: items[i],
                        onTap: c.editable ? () => c.editExpense(items[i]) : null,
                      ),
                    ],
                  ],
                ),
              ),
            SizedBox(height: 16.h),
            if (items.isNotEmpty)
              missing == 0
                  ? const BtBanner(kind: BtBannerKind.ok, text: 'Semua biaya sudah ada struknya.')
                  : BtBanner(kind: BtBannerKind.warn, text: '$missing biaya belum ada struk.'),
          ],
        ),
      );
    });
  }
}

class _ExpenseRow extends StatelessWidget {
  const _ExpenseRow({required this.e, this.onTap});
  final Expense e;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final sub = TS.bodySmallMuted;
    final lines = <String>[];
    switch (e.category) {
      case ExpenseCategory.lodging:
        lines.add('${e.city ?? ''} · ${BtFormat.rangeShort(e.date, e.dateTo ?? e.date)}');
        if (e.receiptAmount != e.amount) {
          lines.add('Struk ${BtFormat.money(e.receiptAmount)} · dibayar ${BtFormat.money(e.amount)}');
        }
      case ExpenseCategory.fuel:
        lines.add('${BtFormat.dateShort(e.date)} · ${BtFormat.litres(e.litres ?? 0)}');
        if (e.odometerKm != null) lines.add('Odometer ${BtFormat.number(e.odometerKm!)} km');
      default:
        lines.add(BtFormat.dateShort(e.date));
    }
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: REdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36.w,
              height: 44.w,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F1EC),
                borderRadius: BorderRadius.circular(4.r),
                border: Border.all(color: borderSubtle),
              ),
              child: Icon(Icons.receipt_long_rounded, size: 18.w, color: darkGrey),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.title ?? (e.category == ExpenseCategory.fuel ? 'SPBU' : e.category.label),
                    style: TS.titleSmall,
                  ),
                  SizedBox(height: 2.h),
                  for (final l in lines) Text(l, style: sub),
                ],
              ),
            ),
            Text(BtFormat.money(e.amount), style: TS.titleSmall),
            if (onTap != null) ...[
              SizedBox(width: 6.w),
              Icon(Icons.chevron_right_rounded, size: 20.w, color: darkGrey),
            ],
          ],
        ),
      ),
    );
  }
}

/// 15 · Detail biaya (Uang makan, Uang saku)
class AllowanceDetailView extends GetView<ExpenseReportController> {
  const AllowanceDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final cat = Get.arguments as ExpenseCategory;
    final c = controller;
    final t = c.t;
    final days = c.allowanceDays(cat);
    final total = c.totalOf(cat);
    final advance = c.advanceFor(cat);
    final title = cat == ExpenseCategory.meal ? 'Uang Makan' : 'Uang Saku';
    final sub = TS.bodySmallMuted;
    return BtScaffold(
      title: title,
      body: ListView(
        padding: REdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          BtCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total ${title.toLowerCase()}', style: TS.bodySmall.copyWith(color: greyText)),
                SizedBox(height: 4.h),
                Text(BtFormat.money(total), style: TS.headlineSmall),
                SizedBox(height: 4.h),
                Text('${days.length} hari · sesuai Surat Tugas ${BtFormat.range(t.dateFrom, t.dateTo)}', style: sub),
              ],
            ),
          ),
          const BtSectionTitle('Per hari'),
          BtCard(
            padding: REdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                for (var i = 0; i < days.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: borderSubtle),
                  BtKeyValue(
                    BtFormat.dayDate(days[i].date),
                    BtFormat.money(days[i].amount),
                    sub: cat == ExpenseCategory.meal ? '${days[i].cityLabel} · ${days[i].note}' : days[i].cityLabel,
                    padding: REdgeInsets.symmetric(vertical: 12),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: 16.h),
          BtCard(
            child: Column(
              children: [
                BtKeyValue('Uang muka ${cat == ExpenseCategory.meal ? 'makan' : 'saku'} diterima', BtFormat.money(advance)),
                BtKeyValue('Selisih', BtFormat.money(total - advance)),
              ],
            ),
          ),
          SizedBox(height: 16.h),
          BtBanner(
            title: 'Tarif dari Tabel Perjalanan Dinas HR',
            text: cat == ExpenseCategory.meal
                ? 'Level ${c.rate.levelLabel}: kota besar ${BtFormat.money(c.rate.mealMajor)}, kota lain '
                    '${BtFormat.money(c.rate.mealOther)} per hari. Tidak bisa diubah dan tidak perlu struk.'
                : 'Level ${c.rate.levelLabel}: ${BtFormat.money(c.rate.pocket)} per hari. Tidak bisa diubah dan tidak perlu struk.',
          ),
        ],
      ),
    );
  }
}
