import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/controllers/trip_request_controller.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_format.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_widgets.dart';
import 'package:MyRoyal/base/design/colors.dart';
import 'package:MyRoyal/base/design/styles.dart';

/// 02 · Ajukan Perjalanan Dinas (02b Lainnya, 02c Kendaraan umum, N1, G4, G5, G6, E6)
class TripRequestView extends GetView<TripRequestController> {
  const TripRequestView({super.key});

  @override
  Widget build(BuildContext context) {
    return BtScaffold(
      title: 'Ajukan Perjalanan Dinas',
      bottom: Obx(() {
        if (controller.isLoading.value) return const SizedBox.shrink();
        return BtBottomBar(children: [
          if (controller.submitError.value != null)
            BtBanner(kind: BtBannerKind.error, title: 'Pengajuan gagal', text: controller.submitError.value!),
          BtButton(
            text: controller.primaryActionLabel,
            loading: controller.isSubmitting.value,
            onPressed: controller.onPrimaryAction,
          ),
        ]);
      }),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator(color: primary));
        }
        controller.tick; // rebuild on text changes
        final c = controller;
        return ListView(
          padding: REdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            _EmployeeHeader(employee: c.employee),
            SizedBox(height: 20.h),
            const BtFieldLabel('Jenis perjalanan'),
            BtChoiceChips<TripType>(
              values: TripType.values,
              selected: c.tripType.value,
              label: (t) => t.label,
              onSelected: c.setTripType,
            ),
            SizedBox(height: 16.h),
            _RouteCard(controller: c),
            SizedBox(height: 20.h),
            const BtFieldLabel('Kendaraan'),
            BtChoiceChips<TransportGroup>(
              values: TransportGroup.values,
              selected: c.transport.value,
              columns: 2,
              label: (t) => t.label,
              onSelected: c.setTransport,
              isEnabled: (t) => !c.isOverseas || t == TransportGroup.public,
            ),
            SizedBox(height: 16.h),
            ..._transportDetail(c),
            SizedBox(height: 20.h),
            const BtFieldLabel('Tugas'),
            BtTextField(
              controller: c.taskCtrl,
              hint: 'Contoh: Presentasi proposal & survei gudang klien',
              errorText: c.errors['task'],
            ),
            if (c.isTracked) ...[
              SizedBox(height: 20.h),
              const BtFieldLabel('Perjalanan lokal di kota tujuan (opsional)'),
              BtTextField(
                controller: c.localKmCtrl,
                hint: '0',
                suffixText: 'km',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]'))],
              ),
              SizedBox(height: 8.h),
              _Helper(
                c.destinations.isEmpty
                    ? 'Perkiraan jarak selama di kota tujuan, ditambahkan ke estimasi.'
                    : 'Perkiraan jarak selama di ${c.destinations.map((d) => d.place.city).toSet().join(' & ')}, ditambahkan ke estimasi.',
              ),
            ],
            SizedBox(height: 20.h),
            _AdvanceCard(controller: c),
          ],
        );
      }),
    );
  }

  List<Widget> _transportDetail(TripRequestController c) {
    switch (c.transport.value) {
      case TransportGroup.company:
        return [
          const BtFieldLabel('Jenis kendaraan dinas', required: true),
          BtSegmented<CompanyVehicle>(
            values: CompanyVehicle.values,
            selected: c.vehicle.value,
            label: (v) => v.label,
            onSelected: (v) => c.vehicle.value = v,
          ),
          SizedBox(height: 10.h),
          const _Helper(
            'Mobil dan motor dinas dilacak GPS. Jenisnya dipakai untuk cek wajar struk bensin. '
            'Kendaraan umum dan lainnya tanpa GPS.',
          ),
        ];
      case TransportGroup.public:
        return [
          const BtFieldLabel('Jenis kendaraan umum', required: true),
          BtSegmented<PublicMode>(
            values: PublicMode.values,
            selected: c.publicMode.value,
            label: (v) => v.label,
            onSelected: (v) => c.publicMode.value = v,
          ),
          SizedBox(height: 10.h),
          BtBanner(
            text: 'Kelas sesuai level ${c.rate.levelLabel}: ${c.travelClass}. Tiket dipesan dan dibayar HR.',
          ),
          SizedBox(height: 10.h),
          const _Helper('Tidak dilacak GPS, jadi tidak ada estimasi rute. Langsung diajukan ke atasan.'),
        ];
      case TransportGroup.other:
        return [
          const BtFieldLabel('Kendaraan yang dipakai', required: true),
          BtTextField(
            controller: c.otherTransportCtrl,
            hint: 'Contoh: Mobil sewaan',
            errorText: c.errors['other'],
          ),
          SizedBox(height: 10.h),
          const _Helper('Tidak dilacak GPS. Biaya kendaraan diklaim di laporan dengan struk.'),
        ];
    }
  }
}

class _Helper extends StatelessWidget {
  const _Helper(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: TS.bodySmallMuted.copyWith(height: 1.5));
}

class _EmployeeHeader extends StatelessWidget {
  const _EmployeeHeader({required this.employee});
  final Employee employee;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        BtAvatar(employee.initials, size: 36),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(employee.name, style: TS.titleSmall),
              SizedBox(height: 2.h),
              Text(
                '${employee.position} · ${employee.grade} · ${employee.department} (${employee.businessUnit})',
                style: TS.bodySmallMuted,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RouteCard extends StatelessWidget {
  const _RouteCard({required this.controller});
  final TripRequestController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final error = c.errors['destinations'];
    return BtCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Berangkat dari', style: TS.labelLarge),
          SizedBox(height: 10.h),
          BtSegmented<OriginKind>(
            values: OriginKind.values,
            selected: c.originKind.value,
            label: (o) => o.label,
            icon: (o) => switch (o) {
              OriginKind.home => Icons.home_rounded,
              OriginKind.office => Icons.apartment_rounded,
              OriginKind.other => Icons.place_rounded,
            },
            onSelected: (o) async {
              if (o == OriginKind.other) {
                final p = await _pickPlace(context, title: 'Berangkat dari');
                if (p == null) return;
                c.otherOrigin.value = p;
              }
              c.originKind.value = o;
            },
          ),
          SizedBox(height: 14.h),
          _StopRow(
            marker: _Marker.origin(),
            title: c.origin.label,
            subtitle: c.origin.address,
            showLine: c.destinations.isNotEmpty,
          ),
          for (var i = 0; i < c.destinations.length; i++)
            _StopRow(
              marker: _Marker.number(i + 1),
              title: c.destinations[i].place.label,
              subtitle: c.destinations[i].place.address,
              trailing: BtFormat.rangeShort(c.destinations[i].dateFrom, c.destinations[i].dateTo),
              showLine: i < c.destinations.length - 1,
              onTap: () => _editDestination(context, index: i),
            ),
          SizedBox(height: 4.h),
          if (c.canAddDestination)
            Padding(
              padding: REdgeInsets.only(left: 34),
              child: BtLink('Tambah tujuan (maks. 3)', icon: Icons.add_rounded, onTap: () => _editDestination(context)),
            )
          else
            // G4 · Maksimal 3 tujuan
            Padding(
              padding: REdgeInsets.only(top: 6),
              child: const BtBanner(
                text: 'Maksimal 3 tujuan, sesuai formulir Surat Tugas. Ketuk tujuan untuk mengubah atau menghapus.',
              ),
            ),
          if (error != null) ...[
            SizedBox(height: 8.h),
            Text(error, style: TS.bodySmall.copyWith(color: red)),
          ],
        ],
      ),
    );
  }

  Future<void> _editDestination(BuildContext context, {int? index}) async {
    final c = controller;
    final existing = index == null ? null : c.destinations[index];
    final result = await showBtSheet<Object>(
      context,
      child: _DestinationSheet(
        initial: existing,
        defaultDate: c.nextDefaultDate,
        canDelete: index != null,
      ),
    );
    if (result == 'delete' && index != null) {
      c.removeDestination(index);
    } else if (result is Destination) {
      c.saveDestination(result, index: index);
    }
  }
}

Future<Place?> _pickPlace(BuildContext context, {required String title}) {
  return showBtSheet<Place>(context, child: _PlaceSearch(title: title));
}

class _PlaceSearch extends StatefulWidget {
  const _PlaceSearch({required this.title});
  final String title;

  @override
  State<_PlaceSearch> createState() => _PlaceSearchState();
}

class _PlaceSearchState extends State<_PlaceSearch> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final results = TripRequestController.placeSuggestions
        .where((p) => '${p.label} ${p.city}'.toLowerCase().contains(q.toLowerCase()))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.title, style: TS.titleMedium),
        SizedBox(height: 12.h),
        BtTextField(hint: 'Cari tempat atau kota', prefixIcon: Icons.search_rounded, onChanged: (v) => setState(() => q = v)),
        SizedBox(height: 8.h),
        SizedBox(
          height: 320.h,
          child: ListView.separated(
            itemCount: results.length,
            separatorBuilder: (_, __) => const Divider(height: 1, color: borderSubtle),
            itemBuilder: (_, i) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.place_outlined, color: greyText, size: 22.w),
              title: Text(results[i].label, style: TS.labelLarge),
              subtitle: Text(results[i].address, style: TS.bodySmall.copyWith(color: greyText)),
              onTap: () => Navigator.pop(context, results[i]),
            ),
          ),
        ),
      ],
    );
  }
}

class _DestinationSheet extends StatefulWidget {
  const _DestinationSheet({this.initial, required this.defaultDate, required this.canDelete});
  final Destination? initial;
  final DateTime defaultDate;
  final bool canDelete;

  @override
  State<_DestinationSheet> createState() => _DestinationSheetState();
}

class _DestinationSheetState extends State<_DestinationSheet> {
  Place? place;
  late DateTime from;
  late DateTime to;
  String? error;

  @override
  void initState() {
    super.initState();
    place = widget.initial?.place;
    from = widget.initial?.dateFrom ?? widget.defaultDate;
    to = widget.initial?.dateTo ?? widget.defaultDate.add(const Duration(days: 1));
  }

  Future<void> _pick(bool isFrom) async {
    final d = await showDatePicker(
      context: context,
      initialDate: isFrom ? from : to,
      firstDate: DateTime(2026),
      lastDate: DateTime(2028),
      locale: const Locale('id', 'ID'),
    );
    if (d == null) return;
    setState(() {
      if (isFrom) {
        from = d;
      } else {
        to = d;
      }
      error = null;
    });
  }

  void _save() {
    if (place == null) {
      setState(() => error = 'Pilih tempat tujuan.');
      return;
    }
    // N1 · return before departure
    if (to.isBefore(from)) {
      setState(() => error = 'Tanggal pulang tidak boleh sebelum tanggal berangkat.');
      return;
    }
    Navigator.pop(context, Destination(place: place!, dateFrom: from, dateTo: to));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.initial == null ? 'Tambah tujuan' : 'Ubah tujuan', style: TS.titleMedium),
        SizedBox(height: 16.h),
        const BtFieldLabel('Tempat'),
        BtPickerField(
          text: place == null ? 'Cari customer, kantor, atau kota' : '${place!.label} · ${place!.city}',
          icon: Icons.search_rounded,
          error: error != null && place == null,
          onTap: () async {
            final p = await _pickPlace(context, title: 'Tujuan');
            if (p != null) setState(() => place = p);
          },
        ),
        SizedBox(height: 16.h),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BtFieldLabel('Berangkat'),
                  BtPickerField(text: BtFormat.date(from), onTap: () => _pick(true)),
                ],
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BtFieldLabel('Pulang'),
                  BtPickerField(text: BtFormat.date(to), error: to.isBefore(from), onTap: () => _pick(false)),
                ],
              ),
            ),
          ],
        ),
        if (error != null) ...[
          SizedBox(height: 8.h),
          Text(error!, style: TS.bodySmall.copyWith(color: red)),
        ],
        SizedBox(height: 20.h),
        BtButton(text: 'Simpan Tujuan', onPressed: _save),
        if (widget.canDelete) ...[
          SizedBox(height: 10.h),
          BtButton(text: 'Hapus Tujuan', style: BtButtonStyle.dangerOutline, onPressed: () => Navigator.pop(context, 'delete')),
        ],
      ],
    );
  }
}

class _Marker extends StatelessWidget {
  const _Marker._(this.text, this.color);
  factory _Marker.origin() => const _Marker._('A', green);
  factory _Marker.number(int n) => _Marker._('$n', primary);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20.w,
      height: 20.w,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Text(text, style: TS.caption.copyWith(color: white)),
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow({
    required this.marker,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.showLine = false,
    this.onTap,
  });

  final Widget marker;
  final String title;
  final String subtitle;
  final String? trailing;
  final bool showLine;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 20.w,
              child: Column(
                children: [
                  SizedBox(height: 2.h),
                  marker,
                  if (showLine) Expanded(child: Container(width: 2, color: borderSubtle)),
                ],
              ),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Padding(
                padding: REdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(title, style: TS.titleSmall)),
                        if (trailing != null)
                          Text(trailing!, style: TS.labelMedium.copyWith(color: greyText)),
                      ],
                    ),
                    SizedBox(height: 3.h),
                    Text(subtitle, style: TS.bodySmallMuted),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdvanceCard extends StatelessWidget {
  const _AdvanceCard({required this.controller});
  final TripRequestController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final rate = c.rate;
    final enabled = c.advanceEnabled.value;
    return BtCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Uang muka', style: TS.titleSmall),
                    SizedBox(height: 3.h),
                    Text(
                      c.isOverseas
                          ? 'Tunjangan luar negeri dibayar HR dalam USD'
                          : 'Makan & saku sesuai tabel HR · level ${rate.levelLabel}'
                              '${c.transport.value == TransportGroup.public ? '. Taksi atau ojek ke bandara/stasiun diklaim di laporan biaya.' : ''}',
                      style: TS.bodySmallMuted,
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: enabled,
                activeColor: primary,
                onChanged: (v) => c.advanceEnabled.value = v,
              ),
            ],
          ),
          if (enabled) ...[
            const BtDivider(),
            if (c.isOverseas)
              // G6 · Luar Negeri, level tanpa tunjangan
              rate.hasOverseasAllowance
                  ? BtBanner(
                      text: 'USD ${rate.overseasUsdAsia}/hari (Asia) · USD ${rate.overseasUsdJapanEuropeUsa}/hari '
                          '(Jepang, Eropa, AS) × ${c.overseasDays} hari. Dibayar HR dalam USD.',
                    )
                  : const BtBanner(
                      kind: BtBannerKind.warn,
                      text: 'Tidak ada tunjangan luar negeri untuk level Anda — diatur HR.',
                    )
            else if (c.destinations.isEmpty)
              const _Helper('Tambahkan tujuan dan tanggal untuk menghitung uang makan dan uang saku.')
            else ...[
              BtKeyValue('Uang makan', BtFormat.money(c.mealTotal), sub: c.mealBreakdown),
              BtKeyValue('Uang saku', BtFormat.money(c.pocketTotal), sub: c.pocketBreakdown),
            ],
            if (c.showTollAdvance) BtKeyValue('Uang tol', BtFormat.money(c.tollAmount.value)),
            if (c.showFuelAdvance) BtKeyValue('Uang bensin', BtFormat.money(c.fuelAmount.value)),
            if (c.isTracked && c.employee.hasFuelAllowance)
              // G5 · Penerima Tunjangan BBM
              Padding(
                padding: REdgeInsets.only(top: 6),
                child: const BtBanner(text: 'Uang bensin tidak tersedia karena Anda menerima Tunjangan BBM.'),
              ),
            if (c.isTracked) ...[
              SizedBox(height: 4.h),
              BtLink('Ubah uang tol & bensin', icon: Icons.add_rounded, onTap: () => _editAmounts(context)),
            ],
            if (!c.isOverseas) ...[
              const BtDivider(),
              BtKeyValue('Total uang muka', BtFormat.money(c.advanceTotal), bold: true),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _editAmounts(BuildContext context) async {
    final c = controller;
    final toll = TextEditingController(text: BtFormat.number(c.tollAmount.value));
    final fuel = TextEditingController(text: BtFormat.number(c.fuelAmount.value));
    int parse(String s) => int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    final ok = await showBtSheet<bool>(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Uang tol & bensin', style: TS.titleMedium),
          SizedBox(height: 4.h),
          const _Helper('Jumlah perkiraan. Biaya sebenarnya dilaporkan dengan struk setelah perjalanan.'),
          SizedBox(height: 16.h),
          const BtFieldLabel('Uang tol'),
          BtTextField(controller: toll, prefix: 'Rp ', keyboardType: TextInputType.number, inputFormatters: [RupiahInputFormatter()]),
          if (c.showFuelAdvance) ...[
            SizedBox(height: 16.h),
            const BtFieldLabel('Uang bensin'),
            BtTextField(controller: fuel, prefix: 'Rp ', keyboardType: TextInputType.number, inputFormatters: [RupiahInputFormatter()]),
          ],
          SizedBox(height: 20.h),
          BtButton(text: 'Simpan', onPressed: () => Navigator.pop(context, true)),
        ],
      ),
    );
    if (ok == true) {
      c.tollAmount.value = parse(toll.text);
      c.fuelAmount.value = parse(fuel.text);
    }
  }
}
