import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:MyRoyal/base/utils/dialog/app_dialog.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/repositories/business_trip_repository.dart';
import 'package:MyRoyal/app/routes/app_pages.dart';

/// 04 · Trip detail (N3 rejected, N5 cancel, N6 start before approval, E1 GPS off).
class TripDetailController extends GetxController {
  TripDetailController({required this.repository});

  final BusinessTripRepository repository;

  late final String tripId = Get.arguments as String;

  final isLoading = true.obs;
  final isBusy = false.obs;
  final trip = Rxn<Trip>();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    trip.value = await repository.getTrip(tripId);
    isLoading.value = false;
  }

  Trip get t => trip.value!;

  /// Returns false when GPS is off (E1); the view then shows the blocking sheet.
  Future<bool> isGpsOn() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      return true;
    }
  }

  Future<void> startDrive() async {
    isBusy.value = true;
    trip.value = await repository.startDrive(tripId);
    isBusy.value = false;
    await Get.toNamed(Routes.BUSINESS_TRIP_DRIVE, arguments: t);
    await load();
  }

  Future<void> addVisit() async {
    await Get.toNamed(Routes.BUSINESS_TRIP_VISIT, arguments: t);
    await load();
  }

  Future<void> finish() async {
    isBusy.value = true;
    await repository.finishTrip(tripId);
    isBusy.value = false;
    Get.offNamed(Routes.BUSINESS_TRIP_SUMMARY, arguments: tripId);
  }

  Future<void> cancel(String reason) async {
    isBusy.value = true;
    trip.value = await repository.cancelTrip(tripId, reason);
    isBusy.value = false;
    AppDialogImpl().showInfoSnackbar(
      title: 'Perjalanan dibatalkan',
      description: 'Atasan dan HR mendapat pemberitahuan.',
    );
  }

  void openLetter() => Get.toNamed(Routes.BUSINESS_TRIP_LETTER, arguments: tripId);

  void openSummary() => Get.toNamed(Routes.BUSINESS_TRIP_SUMMARY, arguments: tripId);

  void openReport() => Get.toNamed(Routes.BUSINESS_TRIP_REPORT, arguments: tripId);

  /// N3 · a rejected request is final; the employee starts a new one from a copy.
  void copyToNewRequest() =>
      Get.offNamed(Routes.BUSINESS_TRIP_REQUEST, arguments: t);
}
