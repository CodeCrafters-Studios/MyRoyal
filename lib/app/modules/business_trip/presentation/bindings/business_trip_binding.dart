import 'package:get/get.dart';
import 'package:MyRoyal/app/modules/business_trip/data/repositories/business_trip_dummy_repository.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/repositories/business_trip_repository.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/controllers/active_drive_controller.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/controllers/business_trip_dashboard_controller.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/controllers/expense_report_controller.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/controllers/trip_approval_controller.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/controllers/trip_detail_controller.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/controllers/trip_request_controller.dart';
import 'package:MyRoyal/app/modules/business_trip/presentation/controllers/trip_summary_controller.dart';

/// Registers the Perjalanan Dinas repository once for the app session.
/// Swap [BusinessTripDummyRepository] for the remote implementation when the
/// API contract (design doc §11) is agreed.
void registerBusinessTripRepository() {
  if (!Get.isRegistered<BusinessTripRepository>()) {
    Get.put<BusinessTripRepository>(BusinessTripDummyRepository(), permanent: true);
  }
}

class BusinessTripDashboardBinding extends Bindings {
  @override
  void dependencies() {
    registerBusinessTripRepository();
    Get.lazyPut(() => BusinessTripDashboardController(repository: Get.find()));
  }
}

class TripRequestBinding extends Bindings {
  @override
  void dependencies() {
    registerBusinessTripRepository();
    Get.lazyPut(() => TripRequestController(repository: Get.find()));
  }
}

class TripDetailBinding extends Bindings {
  @override
  void dependencies() {
    registerBusinessTripRepository();
    Get.lazyPut(() => TripDetailController(repository: Get.find()));
  }
}

class ActiveDriveBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ActiveDriveController(repository: Get.find()));
  }
}

class TripSummaryBinding extends Bindings {
  @override
  void dependencies() {
    registerBusinessTripRepository();
    Get.lazyPut(() => TripSummaryController(repository: Get.find()));
  }
}

class ExpenseReportBinding extends Bindings {
  @override
  void dependencies() {
    registerBusinessTripRepository();
    Get.lazyPut(() => ExpenseReportController(repository: Get.find()));
  }
}

class TripApprovalBinding extends Bindings {
  @override
  void dependencies() {
    registerBusinessTripRepository();
    Get.lazyPut(() => TripApprovalController(repository: Get.find()));
  }
}
