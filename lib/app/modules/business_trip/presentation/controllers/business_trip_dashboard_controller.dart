import 'package:get/get.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/repositories/business_trip_repository.dart';
import 'package:MyRoyal/app/routes/app_pages.dart';

/// Screen 01 · Dashboard (and 01b empty state).
class BusinessTripDashboardController extends GetxController {
  BusinessTripDashboardController({required this.repository});

  final BusinessTripRepository repository;

  final isLoading = true.obs;
  final error = RxnString();
  final month = DateTime(2026, 12).obs;
  final summary = Rxn<TripSummary>();
  final activeTrip = Rxn<Trip>();
  final trips = <Trip>[].obs;
  final showAll = false.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    error.value = null;
    try {
      final results = await Future.wait([
        repository.getSummary(month.value),
        repository.getActiveTrip(),
        repository.getTrips(month.value),
      ]);
      summary.value = results[0] as TripSummary;
      activeTrip.value = results[1] as Trip?;
      trips.assignAll((results[2] as List<Trip>).where((t) => t.status != TripStatus.inProgress));
    } catch (e) {
      error.value = 'Periksa koneksi internet Anda lalu coba lagi.';
    } finally {
      isLoading.value = false;
    }
  }

  void changeMonth(DateTime m) {
    month.value = m;
    load();
  }

  List<Trip> get visibleTrips => showAll.value ? trips : trips.take(4).toList();

  Future<void> openTrip(Trip t) async {
    final settled = t.status == TripStatus.settled;
    await Get.toNamed(
      settled ? Routes.BUSINESS_TRIP_HISTORY : Routes.BUSINESS_TRIP_DETAIL,
      arguments: t.id,
    );
    load();
  }

  Future<void> createTrip() async {
    await Get.toNamed(Routes.BUSINESS_TRIP_REQUEST);
    load();
  }
}
