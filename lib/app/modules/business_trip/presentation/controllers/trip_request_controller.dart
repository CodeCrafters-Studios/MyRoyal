import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:MyRoyal/base/utils/dialog/app_dialog.dart';
import 'package:MyRoyal/app/modules/business_trip/data/repositories/business_trip_dummy_repository.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/allowance_calculator.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/repositories/business_trip_repository.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_format.dart';
import 'package:MyRoyal/app/routes/app_pages.dart';

/// 02 · Request form (02b Lainnya, 02c Kendaraan umum) and 03 · Route preview.
class TripRequestController extends GetxController {
  TripRequestController({required this.repository});

  final BusinessTripRepository repository;

  static const maxDestinations = 3;

  /// Dummy result list for the Places search until the backend proxies it.
  static const placeSuggestions = <Place>[
    Place(label: 'PT Sinar Rungkut Abadi', city: 'Surabaya', address: 'Jl. Rungkut Industri III No. 18, Surabaya'),
    Place(label: 'CV Mitra Kencana', city: 'Malang', address: 'Jl. Raya Karanglo No. 7, Malang'),
    Place(label: 'Royal Bandung', city: 'Bandung', address: 'Jl. Soekarno-Hatta No. 590, Bandung'),
    Place(label: 'PT Krakatau Posco', city: 'Cilegon', address: 'Jl. Industri No. 5, Cilegon'),
    Place(label: 'Dealer Cikarang', city: 'Cikarang', address: 'Jl. Raya Industri No. 3, Cikarang'),
    Place(label: 'Distributor Semarang', city: 'Semarang', address: 'Jl. Kaligawe Raya No. 12, Semarang'),
    Place(label: 'Pameran Cirebon', city: 'Cirebon', address: 'Jl. Tuparev No. 40, Cirebon'),
    Place(label: 'Gudang Bogor', city: 'Bogor', address: 'Jl. Raya Pajajaran No. 88, Bogor'),
    Place(label: 'Royal Singapore Office', city: 'Singapura', address: '1 Raffles Place, Singapore'),
  ];

  final isLoading = true.obs;
  final isSubmitting = false.obs;
  final formData = Rxn<TripFormData>();

  final tripType = TripType.domestic.obs;
  final originKind = OriginKind.office.obs;
  final otherOrigin = Rxn<Place>();
  final destinations = <Destination>[].obs;

  final transport = TransportGroup.company.obs;
  final vehicle = CompanyVehicle.car.obs;
  final publicMode = PublicMode.plane.obs;

  final otherTransportCtrl = TextEditingController();
  final taskCtrl = TextEditingController();
  final localKmCtrl = TextEditingController();

  final advanceEnabled = true.obs;
  final tollAmount = 450000.obs;
  final fuelAmount = 600000.obs;

  /// N1 · validation errors, shown after the first submit attempt.
  final errors = <String, String>{}.obs;
  final estimate = Rxn<RouteEstimate>();

  // Triggers Obx rebuilds when text fields change.
  final _tick = 0.obs;

  @override
  void onInit() {
    super.onInit();
    for (final c in [otherTransportCtrl, taskCtrl, localKmCtrl]) {
      c.addListener(() {
        _tick.value++;
        if (errors.isNotEmpty) validate();
      });
    }
    _load();
  }

  /// N3 · "Salin ke pengajuan baru" passes the rejected trip; dates are not copied.
  void _prefill(Trip t) {
    tripType.value = t.tripType;
    transport.value = t.transport;
    if (t.vehicle != null) vehicle.value = t.vehicle!;
    if (t.publicMode != null) publicMode.value = t.publicMode!;
    otherTransportCtrl.text = t.transportOther ?? '';
    taskCtrl.text = t.task;
    if (t.estimate != null && t.estimate!.localKm > 0) {
      localKmCtrl.text = BtFormat.km0(t.estimate!.localKm);
    }
    if (t.origin.label == employee.home.label) {
      originKind.value = OriginKind.home;
    } else if (t.origin.label != employee.office.label) {
      originKind.value = OriginKind.other;
      otherOrigin.value = t.origin;
    }
    final start = nextDefaultDate;
    for (final d in t.destinations) {
      final offset = d.dateFrom.difference(t.dateFrom);
      final length = d.dateTo.difference(d.dateFrom);
      destinations.add(Destination(place: d.place, dateFrom: start.add(offset), dateTo: start.add(offset + length)));
    }
  }

  @override
  void onClose() {
    otherTransportCtrl.dispose();
    taskCtrl.dispose();
    localKmCtrl.dispose();
    super.onClose();
  }

  Future<void> _load() async {
    formData.value = await repository.getFormData();
    final copy = Get.arguments;
    if (copy is Trip) _prefill(copy);
    isLoading.value = false;
  }

  Employee get employee => formData.value!.employee;
  AllowanceRate get rate => formData.value!.allowance;
  AllowanceCalculator get _calc => AllowanceCalculator(rate);

  Place get origin => switch (originKind.value) {
        OriginKind.home => employee.home,
        OriginKind.office => employee.office,
        OriginKind.other => otherOrigin.value ?? employee.office,
      };

  bool get isOverseas => tripType.value == TripType.overseas;
  bool get isTracked => transport.value == TransportGroup.company;
  bool get canAddDestination => destinations.length < maxDestinations;
  double get localKm => double.tryParse(localKmCtrl.text.replaceAll(',', '.')) ?? 0;

  void setTripType(TripType t) {
    tripType.value = t;
    // Luar Negeri forces Kendaraan umum.
    if (t == TripType.overseas) {
      transport.value = TransportGroup.public;
      publicMode.value = PublicMode.plane;
    }
  }

  void setTransport(TransportGroup g) {
    if (isOverseas && g != TransportGroup.public) return;
    transport.value = g;
    if (errors.isNotEmpty) validate();
  }

  // ─── Destinations ───────────────────────────────────────────────────────────
  void saveDestination(Destination d, {int? index}) {
    if (index != null) {
      destinations[index] = d;
    } else if (canAddDestination) {
      destinations.add(d);
    }
    destinations.sort((a, b) => a.dateFrom.compareTo(b.dateFrom));
    if (errors.isNotEmpty) validate();
  }

  void removeDestination(int index) => destinations.removeAt(index);

  DateTime get nextDefaultDate {
    if (destinations.isNotEmpty) return destinations.last.dateTo;
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day).add(const Duration(days: 7));
  }

  // ─── Allowance preview (§7.7) ───────────────────────────────────────────────
  List<AllowanceDay> get mealDays =>
      isOverseas ? const [] : _calc.mealDays(destinations);
  List<AllowanceDay> get pocketDays =>
      isOverseas ? const [] : _calc.pocketDays(destinations);

  int get mealTotal => _calc.total(mealDays);
  int get pocketTotal => _calc.total(pocketDays);

  String get mealBreakdown => _calc.breakdown(mealDays, BtFormat.money);
  String get pocketBreakdown => _calc.breakdown(pocketDays, BtFormat.money);

  bool get showFuelAdvance => isTracked && !employee.hasFuelAllowance;
  bool get showTollAdvance => isTracked;

  int get overseasDays => isOverseas ? AllowanceCalculator(rate).mealDays(destinations).length : 0;

  List<AdvanceLine> get advanceLines {
    if (!advanceEnabled.value) return const [];
    return [
      if (mealTotal > 0) AdvanceLine(category: ExpenseCategory.meal, amount: mealTotal, breakdown: mealBreakdown),
      if (pocketTotal > 0) AdvanceLine(category: ExpenseCategory.pocket, amount: pocketTotal, breakdown: pocketBreakdown),
      if (showTollAdvance && tollAmount.value > 0) AdvanceLine(category: ExpenseCategory.toll, amount: tollAmount.value),
      if (showFuelAdvance && fuelAmount.value > 0) AdvanceLine(category: ExpenseCategory.fuel, amount: fuelAmount.value),
    ];
  }

  int get advanceTotal => advanceLines.fold(0, (s, l) => s + l.amount);

  String get travelClass => publicMode.value.travelClass == 'air' ? rate.airClass : rate.landClass;

  // ─── Validation (N1) ───────────────────────────────────────────────────────
  bool validate() {
    _tick.value;
    final e = <String, String>{};
    if (destinations.isEmpty) e['destinations'] = 'Tambahkan minimal satu tujuan.';
    for (var i = 0; i < destinations.length; i++) {
      if (destinations[i].dateTo.isBefore(destinations[i].dateFrom)) {
        e['destinations'] = 'Tanggal pulang tujuan ${i + 1} sebelum tanggal berangkat.';
      }
    }
    if (transport.value == TransportGroup.other && otherTransportCtrl.text.trim().isEmpty) {
      e['other'] = 'Tulis kendaraan yang dipakai, misalnya Mobil sewaan.';
    }
    if (taskCtrl.text.trim().isEmpty) e['task'] = 'Tugas wajib diisi.';
    errors.assignAll(e);
    return e.isEmpty;
  }

  String get primaryActionLabel => isTracked ? 'Lihat Rute & Estimasi' : 'Ajukan ke Atasan';

  Future<void> onPrimaryAction() async {
    if (!validate()) {
      AppDialogImpl().showErrorSnackBar(description: 'Ada isian yang belum lengkap.');
      return;
    }
    if (isTracked) {
      isSubmitting.value = true;
      estimate.value = await repository.estimate(
        origin: origin,
        destinations: destinations,
        localKm: localKm,
      );
      isSubmitting.value = false;
      Get.toNamed(Routes.BUSINESS_TRIP_ROUTE);
    } else {
      await submit();
    }
  }

  /// E6 · message when the backend refuses the request.
  final submitError = RxnString();

  Future<void> submit() async {
    isSubmitting.value = true;
    submitError.value = null;
    try {
      final trip = await repository.submitTrip(TripRequest(
        tripType: tripType.value,
        transport: transport.value,
        vehicle: isTracked ? vehicle.value : null,
        publicMode: transport.value == TransportGroup.public ? publicMode.value : null,
        transportOther: transport.value == TransportGroup.other ? otherTransportCtrl.text.trim() : null,
        origin: origin,
        destinations: destinations.toList(),
        task: taskCtrl.text.trim(),
        localKm: localKm,
        advance: advanceLines,
        estimate: estimate.value,
      ));
      Get.offNamedUntil(
        Routes.BUSINESS_TRIP_DETAIL,
        ModalRoute.withName(Routes.BUSINESS_TRIP),
        arguments: trip.id,
      );
      AppDialogImpl().showSuccessTitledSnackBar(
        title: 'Pengajuan terkirim',
        description: 'Menunggu persetujuan atasan.',
      );
    } on TripOverlapException catch (e) {
      // E6 · backend refuses overlapping dates.
      submitError.value = '${e.toString()} (${BtFormat.range(e.other.dateFrom, e.other.dateTo)}). '
          'Ubah tanggal tujuan lalu ajukan lagi.';
    } finally {
      isSubmitting.value = false;
    }
  }

  void clearSubmitError() => submitError.value = null;

  int get tick => _tick.value;

  String get destinationSummary =>
      [origin.city, ...destinations.map((d) => d.place.city)].join(' → ');
}
