import 'dart:async';

import 'package:get/get.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/repositories/business_trip_repository.dart';
import 'package:MyRoyal/app/routes/app_pages.dart';

/// 05 · Active drive.
///
/// Dummy: distance and stops are simulated with a timer at ~67 km/h. The real
/// tracker (geolocator foreground service, design doc §8.2) replaces [_tick]
/// once the SM-A336E spike passes.
class ActiveDriveController extends GetxController {
  ActiveDriveController({required this.repository});

  final BusinessTripRepository repository;

  late final Trip trip = Get.arguments as Trip;

  final elapsed = Duration.zero.obs;
  final km = 0.0.obs;
  final stops = 0.obs;
  final accuracyM = 6.obs;
  final isEnding = false.obs;

  Timer? _timer;
  static const _kmPerSecond = 67 / 3600;

  @override
  void onInit() {
    super.onInit();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }

  void _tick() {
    elapsed.value += const Duration(seconds: 1);
    km.value += _kmPerSecond;
    accuracyM.value = 4 + (elapsed.value.inSeconds % 5);
  }

  String get legTitle => (trip.nextLeg ?? 'Perjalanan ${trip.drives.length + 1}').toUpperCase();

  int get driveNumber => trip.drives.length + 1;

  double get avgSpeed =>
      elapsed.value.inSeconds == 0 ? 0 : km.value / (elapsed.value.inSeconds / 3600);

  double? get kmLeft {
    final limit = trip.estimate?.limitKm;
    if (limit == null) return null;
    return limit - trip.drivenKm - km.value;
  }

  bool get gpsGood => accuracyM.value <= 20;

  Future<void> end() async {
    if (isEnding.value) return;
    isEnding.value = true;
    _timer?.cancel();
    await repository.endDrive(trip.id, distanceKm: double.parse(km.value.toStringAsFixed(1)), stops: stops.value);
    // Pop back to the trip detail even if another route (e.g. the dev HTTP
    // inspector, opened by its own long-press) sits on top.
    Get.until((r) => r.settings.name == Routes.BUSINESS_TRIP_DETAIL || r.isFirst);
  }
}
