import 'package:get/get.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/allowance_calculator.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/repositories/business_trip_repository.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/widgets/bt_format.dart';
import 'package:MyRoyal/app/routes/app_pages.dart';
import 'package:MyRoyal/base/utils/dialog/app_dialog.dart';

/// 09 · Laporan Biaya, shared by 10, 13, 14 and 15 while the report is open.
class ExpenseReportController extends GetxController {
  ExpenseReportController({required this.repository});

  final BusinessTripRepository repository;

  late final String tripId = Get.arguments as String;

  final isLoading = true.obs;
  final isSubmitting = false.obs;
  final trip = Rxn<Trip>();
  final formData = Rxn<TripFormData>();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    final r = await Future.wait(
        [repository.getTrip(tripId), repository.getFormData()]);
    trip.value = r[0] as Trip;
    formData.value = r[1] as TripFormData;
    isLoading.value = false;
  }

  Trip get t => trip.value!;
  AllowanceRate get rate => formData.value!.allowance;
  Employee get employee => formData.value!.employee;
  AllowanceCalculator get _calc => AllowanceCalculator(rate);

  bool get editable =>
      t.status == TripStatus.completed || t.status == TripStatus.reportRejected;

  bool get fuelLocked => employee.hasFuelAllowance;

  List<Expense> of(ExpenseCategory c) =>
      t.expenses.where((e) => e.category == c).toList()
        ..sort((a, b) => a.date.compareTo(b.date));

  List<AllowanceDay> allowanceDays(ExpenseCategory c) => switch (c) {
        ExpenseCategory.meal => t.tripType == TripType.overseas
            ? const []
            : _calc.mealDays(t.destinations),
        ExpenseCategory.pocket => t.tripType == TripType.overseas
            ? const []
            : _calc.pocketDays(t.destinations),
        _ => const [],
      };

  int totalOf(ExpenseCategory c) => c.isAllowance
      ? _calc.total(allowanceDays(c))
      : of(c).fold(0, (s, e) => s + e.amount);

  String subtitleOf(ExpenseCategory c) {
    final list = of(c);
    switch (c) {
      case ExpenseCategory.lodging:
        final nights = list.fold<int>(0, (s, e) => s + (e.nights ?? 1));
        return '$nights malam · plafon ${BtFormat.money(rate.lodgingCap)}';
      case ExpenseCategory.meal:
      case ExpenseCategory.pocket:
        return _calc.breakdown(allowanceDays(c), BtFormat.money);
      case ExpenseCategory.fuel:
        final l = list.fold<double>(0, (s, e) => s + (e.litres ?? 0));
        return '${list.length} struk · ${BtFormat.litres(l)}';
      default:
        return '${list.length} struk';
    }
  }

  /// Rows shown on 09: allowances always, other categories once they have items.
  List<ExpenseCategory> get rows => ExpenseCategory.values
      .where((c) => c.isAllowance ? totalOf(c) > 0 : of(c).isNotEmpty)
      .toList();

  int get total => ExpenseCategory.values.fold(0, (s, c) => s + totalOf(c));

  int get advanceReceived => t.advancePaid ? t.advanceTotal : 0;

  int advanceFor(ExpenseCategory c) =>
      t.advance.where((a) => a.category == c).fold(0, (s, a) => s + a.amount);

  /// Positive: the company pays the employee (kurang kas bon).
  int get balance => total - advanceReceived;

  // ─── Checks (computed by backend later; previewed here) ─────────────────────
  double get claimedLitres =>
      of(ExpenseCategory.fuel).fold(0, (s, e) => s + (e.litres ?? 0));

  double get expectedLitres =>
      t.drivenKm / (t.vehicle ?? CompanyVehicle.car).kmPerLitre;

  int? get odometerKm {
    final readings = of(ExpenseCategory.fuel)
        .map((e) => e.odometerKm)
        .whereType<int>()
        .toList()
      ..sort();
    if (readings.length < 2) return null;
    return readings.last - readings.first;
  }

  List<TripFlag> get checks {
    if (!t.isTracked) return const [];
    final list = <TripFlag>[];
    final odo = odometerKm;
    if (odo != null) {
      final diff = (odo - t.drivenKm).abs() / t.drivenKm;
      final ok = diff <= 0.15;
      list.add(TripFlag(
        code: ok ? 'ODOMETER_OK' : 'ODOMETER_MISMATCH',
        severity: ok ? FlagSeverity.ok : FlagSeverity.warn,
        title: 'Jarak GPS vs odometer',
        message:
            '${BtFormat.km0(t.drivenKm)} km GPS · ${BtFormat.km0(odo.toDouble())} km odometer',
        statusLabel: ok ? 'Sesuai' : 'Selisih ${(diff * 100).round()}%',
      ));
    }
    if (claimedLitres > 0) {
      final ratio = claimedLitres / expectedLitres;
      final ok = ratio <= 1.25;
      final pct = ((ratio - 1) * 100).round();
      list.add(TripFlag(
        code: ok ? 'FUEL_OK' : 'FUEL_OVER_EXPECTED',
        severity: ok ? FlagSeverity.ok : FlagSeverity.warn,
        title: 'Liter BBM vs jarak',
        message:
            '${BtFormat.litres(claimedLitres)} diklaim · perkiraan ${BtFormat.litres(expectedLitres)} '
            '(${pct >= 0 ? '+' : ''}$pct%)',
        statusLabel: ok ? 'Wajar' : 'Dicek atasan',
      ));
    }
    if (t.isOverLimit) {
      final over = t.drivenKm - t.estimate!.limitKm;
      list.add(TripFlag(
        code: 'ROUTE_OVER_LIMIT',
        severity: FlagSeverity.warn,
        title: 'Rute melebihi batas wajar',
        message:
            '+${BtFormat.km0(over)} km · ${(t.routeReason ?? '').isEmpty ? 'alasan belum diisi' : 'alasan sudah diisi'}',
        statusLabel: 'Dicek atasan',
      ));
    }
    return list;
  }

  bool get blockedByReason =>
      t.isTracked && t.isOverLimit && (t.routeReason ?? '').isEmpty;

  // ─── Actions ───────────────────────────────────────────────────────────────
  Future<void> saveExpense(Expense e) async {
    trip.value = await repository.saveExpense(tripId, e);
  }

  void openCategory(ExpenseCategory c) {
    if (c.isAllowance) {
      Get.toNamed(Routes.BUSINESS_TRIP_ALLOWANCE, arguments: c);
    } else {
      Get.toNamed(Routes.BUSINESS_TRIP_EXPENSES, arguments: c);
    }
  }

  void addExpense([ExpenseCategory? c]) {
    if (c == ExpenseCategory.fuel) {
      Get.toNamed(Routes.BUSINESS_TRIP_FUEL_FORM);
    } else {
      Get.toNamed(Routes.BUSINESS_TRIP_EXPENSE_FORM,
          arguments: {'category': c ?? ExpenseCategory.lodging});
    }
  }

  void editExpense(Expense e) {
    if (e.category == ExpenseCategory.fuel) {
      Get.toNamed(Routes.BUSINESS_TRIP_FUEL_FORM, arguments: e);
    } else {
      Get.toNamed(Routes.BUSINESS_TRIP_EXPENSE_FORM,
          arguments: {'category': e.category, 'expense': e});
    }
  }

  Future<void> submit() async {
    isSubmitting.value = true;
    await repository.submitReport(tripId);
    isSubmitting.value = false;
    Get.until((r) => r.settings.name == Routes.BUSINESS_TRIP || r.isFirst);
    AppDialogImpl().showSuccessTitledSnackBar(
      title: 'Laporan terkirim',
      description: 'Menunggu persetujuan atasan.',
    );
  }
}
