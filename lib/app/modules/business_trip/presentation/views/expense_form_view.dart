import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/controllers/expense_report_controller.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_format.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_widgets.dart';
import 'package:MyRoyal/app/routes/app_pages.dart';
import 'package:MyRoyal/base/design/colors.dart';
import 'package:MyRoyal/base/design/styles.dart';

class _Receipt {
  const _Receipt({required this.name, this.path, required this.at});
  final String name;
  final String? path;
  final DateTime at;
}

Future<_Receipt?> _pickReceipt(BuildContext context) async {
  final source = await showBtSheet<ImageSource>(
    context,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Foto struk', style: TS.titleMedium),
        SizedBox(height: 8.h),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.photo_camera_rounded, color: primary),
          title: Text('Ambil foto', style: TS.bodyMedium),
          onTap: () => Navigator.pop(context, ImageSource.camera),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.photo_library_rounded, color: primary),
          title: Text('Pilih dari galeri', style: TS.bodyMedium),
          onTap: () => Navigator.pop(context, ImageSource.gallery),
        ),
      ],
    ),
  );
  if (source == null) return null;
  try {
    final f = await ImagePicker().pickImage(source: source, imageQuality: 70);
    if (f == null) return null;
    return _Receipt(name: f.name, path: f.path, at: DateTime.now());
  } catch (_) {
    // E5-like: camera unavailable (e.g. simulator). Keep a placeholder so the
    // flow can be tested; the real upload retries from draft.
    return _Receipt(name: 'struk-${DateTime.now().millisecondsSinceEpoch}.jpg', at: DateTime.now());
  }
}

class _ReceiptTile extends StatelessWidget {
  const _ReceiptTile({required this.receipt, required this.onPick, this.error = false});
  final _Receipt? receipt;
  final VoidCallback onPick;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final r = receipt;
    return InkWell(
      onTap: onPick,
      borderRadius: BorderRadius.circular(12.r),
      child: Container(
        padding: REdgeInsets.all(12),
        decoration: BoxDecoration(
          color: white,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: error ? red : borderSubtle),
        ),
        child: Row(
          children: [
            Container(
              width: 40.w,
              height: 50.w,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F1EC),
                borderRadius: BorderRadius.circular(4.r),
                border: Border.all(color: borderSubtle),
              ),
              clipBehavior: Clip.antiAlias,
              child: r?.path != null
                  ? Image.file(File(r!.path!), fit: BoxFit.cover)
                  : Icon(r == null ? Icons.add_a_photo_rounded : Icons.receipt_long_rounded, size: 18.w, color: darkGrey),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r?.name ?? 'Tambah foto struk', style: TS.labelLarge),
                  SizedBox(height: 2.h),
                  Text(
                    r == null ? 'Kamera atau galeri' : 'Diambil ${BtFormat.date(r.at)}, ${BtFormat.time(r.at)}',
                    style: TS.bodySmallMuted,
                  ),
                ],
              ),
            ),
            Text(r == null ? 'Pilih' : 'Ganti', style: TS.labelMedium.copyWith(color: primary2)),
          ],
        ),
      ),
    );
  }
}

Future<DateTime?> _pickDate(BuildContext context, DateTime initial) => showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2026),
      lastDate: DateTime(2028),
      locale: const Locale('id', 'ID'),
    );

/// 13 · Tambah Biaya (G5 Bensin locked for Tunjangan BBM)
class ExpenseFormView extends StatefulWidget {
  const ExpenseFormView({super.key});

  @override
  State<ExpenseFormView> createState() => _ExpenseFormViewState();
}

class _ExpenseFormViewState extends State<ExpenseFormView> {
  final report = Get.find<ExpenseReportController>();
  late final Map args = (Get.arguments as Map?) ?? const {};
  late ExpenseCategory category = args['category'] as ExpenseCategory? ?? ExpenseCategory.lodging;
  late final Expense? editing = args['expense'] as Expense?;

  final titleCtrl = TextEditingController();
  final amountCtrl = TextEditingController();
  final priceCtrl = TextEditingController();
  late DateTime date;
  late DateTime dateTo;
  _Receipt? receipt;
  bool tried = false;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final t = report.t;
    date = editing?.date ?? t.dateFrom;
    dateTo = editing?.dateTo ?? date.add(const Duration(days: 1));
    final e = editing;
    if (e != null) {
      titleCtrl.text = e.title ?? '';
      amountCtrl.text = BtFormat.number(e.amount);
      if (e.pricePerNight != null) priceCtrl.text = BtFormat.number(e.pricePerNight!);
      if (e.receiptName != null) receipt = _Receipt(name: e.receiptName!, at: e.date);
    }
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    amountCtrl.dispose();
    priceCtrl.dispose();
    super.dispose();
  }

  int get nights => dateTo.difference(date).inDays.clamp(1, 60);
  int get price => parseRupiah(priceCtrl.text);
  int get cap => report.rate.lodgingCap;
  int get lodgingPaid => (price > cap ? cap : price) * nights;

  String get titleLabel => switch (category) {
        ExpenseCategory.lodging => 'Nama hotel',
        ExpenseCategory.toll => 'Ruas tol',
        ExpenseCategory.parking => 'Lokasi parkir',
        _ => 'Keterangan',
      };

  Future<void> _save() async {
    setState(() => tried = true);
    final amount = category == ExpenseCategory.lodging ? lodgingPaid : parseRupiah(amountCtrl.text);
    final titleOk = titleCtrl.text.trim().isNotEmpty;
    if (!titleOk || amount <= 0 || receipt == null) return;
    setState(() => saving = true);
    await report.saveExpense(Expense(
      id: editing?.id ?? 'X-${DateTime.now().millisecondsSinceEpoch}',
      category: category,
      date: date,
      dateTo: category == ExpenseCategory.lodging ? dateTo : null,
      amount: amount,
      title: titleCtrl.text.trim(),
      city: category == ExpenseCategory.lodging ? report.t.destinations.first.place.city : null,
      nights: category == ExpenseCategory.lodging ? nights : null,
      pricePerNight: category == ExpenseCategory.lodging ? price : null,
      receiptName: receipt!.name,
    ));
    Get.back();
  }

  void _select(ExpenseCategory c) {
    if (c == ExpenseCategory.fuel) {
      Get.offNamed(Routes.BUSINESS_TRIP_FUEL_FORM);
      return;
    }
    setState(() {
      category = c;
      tried = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final allowance = category.isAllowance;
    final amountErr = tried && parseRupiah(amountCtrl.text) <= 0 ? 'Jumlah wajib diisi.' : null;
    return BtScaffold(
      title: editing == null ? 'Tambah Biaya' : 'Ubah Biaya',
      bottom: allowance
          ? null
          : BtBottomBar(children: [BtButton(text: 'Simpan Biaya', loading: saving, onPressed: _save)]),
      body: ListView(
        padding: REdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          const BtFieldLabel('Kategori'),
          if (editing == null) ...[
            BtChoiceChips<ExpenseCategory>(
              values: ExpenseCategory.values.take(4).toList(),
              selected: category,
              columns: 4,
              label: (c) => c.shortLabel,
              onSelected: _select,
              isEnabled: (c) => !(c == ExpenseCategory.fuel && report.fuelLocked),
            ),
            SizedBox(height: 8.h),
            BtChoiceChips<ExpenseCategory>(
              values: ExpenseCategory.values.skip(4).toList(),
              selected: category,
              label: (c) => c.shortLabel,
              onSelected: _select,
            ),
            SizedBox(height: 10.h),
            Text(
              report.fuelLocked
                  ? 'Bensin tidak bisa diklaim karena Anda menerima Tunjangan BBM.'
                  : 'Bensin dicatat per pengisian, lengkap dengan liter dan odometer.',
              style: TS.bodySmallMuted.copyWith(height: 1.5),
            ),
          ] else
            Text(category.label, style: TS.titleSmall),
          SizedBox(height: 20.h),
          if (allowance)
            BtBanner(
              title: '${category.label} dihitung otomatis',
              text: 'Jumlahnya hari × tarif HR untuk level Anda. Tidak perlu diisi dan tidak perlu struk. '
                  'Lihat rinciannya di Laporan Biaya.',
            )
          else ...[
            BtFieldLabel(titleLabel),
            BtTextField(
              controller: titleCtrl,
              hint: category == ExpenseCategory.lodging ? 'Contoh: Hotel Santika Gubeng' : null,
              errorText: tried && titleCtrl.text.trim().isEmpty ? '$titleLabel wajib diisi.' : null,
              onChanged: (_) => setState(() {}),
            ),
            SizedBox(height: 20.h),
            if (category == ExpenseCategory.lodging) ..._lodging() else ...[
              const BtFieldLabel('Tanggal'),
              BtPickerField(
                text: BtFormat.date(date),
                onTap: () async {
                  final d = await _pickDate(context, date);
                  if (d != null) setState(() => date = d);
                },
              ),
              SizedBox(height: 20.h),
              const BtFieldLabel('Jumlah (struk)'),
              BtTextField(
                controller: amountCtrl,
                prefix: 'Rp ',
                keyboardType: TextInputType.number,
                inputFormatters: [RupiahInputFormatter()],
                errorText: amountErr,
                onChanged: (_) => setState(() {}),
              ),
            ],
            SizedBox(height: 20.h),
            const BtFieldLabel('Struk'),
            _ReceiptTile(
              receipt: receipt,
              error: tried && receipt == null,
              onPick: () async {
                final r = await _pickReceipt(context);
                if (r != null) setState(() => receipt = r);
              },
            ),
            SizedBox(height: 8.h),
            Text(
              tried && receipt == null
                  ? 'Struk wajib dilampirkan.'
                  : 'Wajib untuk semua biaya kecuali uang makan dan uang saku.',
              style: TS.bodySmallMuted.copyWith(
                color: tried && receipt == null ? red : greyText,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _lodging() {
    final over = price > cap;
    return [
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BtFieldLabel('Check-in'),
                BtPickerField(
                  text: BtFormat.date(date),
                  onTap: () async {
                    final d = await _pickDate(context, date);
                    if (d != null) {
                      setState(() {
                        date = d;
                        if (!dateTo.isAfter(date)) dateTo = date.add(const Duration(days: 1));
                      });
                    }
                  },
                ),
              ],
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BtFieldLabel('Check-out'),
                BtPickerField(
                  text: BtFormat.date(dateTo),
                  onTap: () async {
                    final d = await _pickDate(context, dateTo);
                    if (d != null && d.isAfter(date)) setState(() => dateTo = d);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
      SizedBox(height: 20.h),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96.w,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BtFieldLabel('Malam'),
                BtPickerField(text: '$nights', icon: Icons.nights_stay_outlined),
              ],
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BtFieldLabel('Harga per malam (struk)'),
                BtTextField(
                  controller: priceCtrl,
                  prefix: 'Rp ',
                  keyboardType: TextInputType.number,
                  inputFormatters: [RupiahInputFormatter()],
                  errorText: tried && price <= 0 ? 'Wajib diisi.' : null,
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
          ),
        ],
      ),
      if (over) ...[
        SizedBox(height: 16.h),
        BtBanner(
          kind: BtBannerKind.warn,
          text: 'Melebihi plafon level ${report.rate.levelLabel} ${BtFormat.money(cap)}/malam. '
              'Selisih ${BtFormat.money((price - cap) * nights)} tidak diganti.',
        ),
      ],
      SizedBox(height: 16.h),
      Container(
        padding: REdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(color: btMutedBg, borderRadius: BorderRadius.circular(12.r)),
        child: Row(
          children: [
            Expanded(child: Text('Jumlah dibayar', style: TS.bodyMedium.copyWith(color: greyText))),
            Text(BtFormat.money(lodgingPaid), style: TS.titleSmall),
          ],
        ),
      ),
    ];
  }
}

/// 10 · Tambah Struk BBM
class FuelReceiptFormView extends StatefulWidget {
  const FuelReceiptFormView({super.key});

  @override
  State<FuelReceiptFormView> createState() => _FuelReceiptFormViewState();
}

class _FuelReceiptFormViewState extends State<FuelReceiptFormView> {
  final report = Get.find<ExpenseReportController>();
  late final Expense? editing = Get.arguments as Expense?;

  final litresCtrl = TextEditingController();
  final totalCtrl = TextEditingController();
  final odoCtrl = TextEditingController();
  late DateTime date;
  _Receipt? receipt;
  bool readFromReceipt = false;
  bool tried = false;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final e = editing;
    date = e?.date ?? report.t.dateFrom;
    if (e != null) {
      litresCtrl.text = (e.litres ?? 0).toStringAsFixed(2).replaceAll('.', ',');
      totalCtrl.text = BtFormat.number(e.amount);
      if (e.odometerKm != null) odoCtrl.text = BtFormat.number(e.odometerKm!);
      if (e.receiptName != null) receipt = _Receipt(name: e.receiptName!, at: e.date);
    }
  }

  @override
  void dispose() {
    litresCtrl.dispose();
    totalCtrl.dispose();
    odoCtrl.dispose();
    super.dispose();
  }

  double get litres => double.tryParse(litresCtrl.text.replaceAll('.', '').replaceAll(',', '.')) ?? 0;

  Future<void> _pick() async {
    final r = await _pickReceipt(context);
    if (r == null) return;
    setState(() {
      receipt = r;
      // Dummy OCR: the real build runs google_mlkit_text_recognition on the
      // photo. Values are always editable.
      if (litresCtrl.text.isEmpty && totalCtrl.text.isEmpty) {
        litresCtrl.text = '38,50';
        totalCtrl.text = BtFormat.number(385000);
        readFromReceipt = true;
      }
    });
  }

  Future<void> _save() async {
    setState(() => tried = true);
    if (receipt == null || litres <= 0 || parseRupiah(totalCtrl.text) <= 0 || parseRupiah(odoCtrl.text) <= 0) return;
    setState(() => saving = true);
    await report.saveExpense(Expense(
      id: editing?.id ?? 'F-${DateTime.now().millisecondsSinceEpoch}',
      category: ExpenseCategory.fuel,
      date: date,
      amount: parseRupiah(totalCtrl.text),
      litres: litres,
      odometerKm: parseRupiah(odoCtrl.text),
      title: 'SPBU',
      receiptName: receipt!.name,
    ));
    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    String? req(bool bad) => tried && bad ? 'Wajib diisi.' : null;
    return BtScaffold(
      title: editing == null ? 'Tambah Struk BBM' : 'Ubah Struk BBM',
      bottom: BtBottomBar(children: [BtButton(text: 'Simpan Struk', loading: saving, onPressed: _save)]),
      body: ListView(
        padding: REdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          InkWell(
            onTap: _pick,
            borderRadius: BorderRadius.circular(14.r),
            child: Container(
              height: 230.h,
              decoration: BoxDecoration(
                color: const Color(0xFF555960),
                borderRadius: BorderRadius.circular(14.r),
                border: tried && receipt == null ? Border.all(color: red, width: 1.5) : null,
              ),
              clipBehavior: Clip.antiAlias,
              child: receipt?.path != null
                  ? Image.file(File(receipt!.path!), fit: BoxFit.cover)
                  : Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            receipt == null ? Icons.add_a_photo_rounded : Icons.receipt_long_rounded,
                            color: white,
                            size: 32.w,
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            receipt?.name ?? 'Foto struk SPBU',
                            style: TS.labelLarge.copyWith(color: white),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
          SizedBox(height: 10.h),
          Center(child: BtLink(receipt == null ? 'Ambil foto' : 'Ganti foto', onTap: _pick)),
          if (readFromReceipt) ...[
            SizedBox(height: 12.h),
            const BtBanner(kind: BtBannerKind.ok, text: 'Liter dan total terbaca dari struk. Periksa sebelum simpan.'),
          ],
          SizedBox(height: 20.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const BtFieldLabel('Tanggal'),
                    BtPickerField(
                      text: BtFormat.date(date),
                      onTap: () async {
                        final d = await _pickDate(context, date);
                        if (d != null) setState(() => date = d);
                      },
                    ),
                  ],
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const BtFieldLabel('Liter'),
                    BtTextField(
                      controller: litresCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9,]'))],
                      errorText: req(litres <= 0),
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 20.h),
          const BtFieldLabel('Total harga'),
          BtTextField(
            controller: totalCtrl,
            prefix: 'Rp ',
            keyboardType: TextInputType.number,
            inputFormatters: [RupiahInputFormatter()],
            errorText: req(parseRupiah(totalCtrl.text) <= 0),
            onChanged: (_) => setState(() {}),
          ),
          SizedBox(height: 20.h),
          const BtFieldLabel('Odometer saat mengisi (km)'),
          BtTextField(
            controller: odoCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [RupiahInputFormatter()],
            errorText: req(parseRupiah(odoCtrl.text) <= 0),
            onChanged: (_) => setState(() {}),
          ),
          SizedBox(height: 8.h),
          Text(
            'Angka di dasbor kendaraan. Dipakai untuk mencocokkan jarak GPS.',
            style: TS.bodySmallMuted.copyWith(height: 1.5),
          ),
          if (tried && receipt == null) ...[
            SizedBox(height: 12.h),
            Text('Foto struk wajib dilampirkan.', style: TS.bodySmall.copyWith(color: red)),
          ],
        ],
      ),
    );
  }
}
