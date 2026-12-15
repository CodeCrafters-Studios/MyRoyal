import 'package:get/get.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/repositories/business_trip_repository.dart';
import 'package:MyRoyal/app/routes/app_pages.dart';

/// 06 · Trip summary (G1 over the route limit, N8 continue without a reason).
class TripSummaryController extends GetxController {
  TripSummaryController({required this.repository});

  final BusinessTripRepository repository;

  late final String tripId = Get.arguments as String;

  final isLoading = true.obs;
  final trip = Rxn<Trip>();

  /// N8 · set when the user tries to continue past the limit with no reason.
  final reasonMissing = false.obs;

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

  double get overKm => t.estimate == null ? 0 : t.drivenKm - t.estimate!.limitKm;

  bool get needsReason => t.isTracked && t.isOverLimit && (t.routeReason ?? '').trim().isEmpty;

  Future<void> saveReason(String reason) async {
    trip.value = await repository.saveRouteReason(tripId, reason);
    reasonMissing.value = false;
  }

  /// Returns false when blocked by ROUTE_REASON_REQUIRED.
  bool createReport() {
    if (needsReason) {
      reasonMissing.value = true;
      return false;
    }
    Get.toNamed(Routes.BUSINESS_TRIP_REPORT, arguments: tripId);
    return true;
  }
}
