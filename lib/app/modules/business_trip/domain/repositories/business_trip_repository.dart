import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';

/// Contract for Perjalanan Dinas data. Implemented by a dummy data source
/// until the backend API (design doc §11) is agreed; swap the binding to a
/// remote implementation then.
abstract class BusinessTripRepository {
  Future<TripFormData> getFormData();

  Future<TripSummary> getSummary(DateTime month);

  Future<List<Trip>> getTrips(DateTime month);

  Future<Trip?> getActiveTrip();

  Future<Trip> getTrip(String id);

  Future<RouteEstimate> estimate({
    required Place origin,
    required List<Destination> destinations,
    required double localKm,
  });

  Future<Trip> submitTrip(TripRequest request);

  Future<Trip> cancelTrip(String id, String reason);

  Future<Trip> startDrive(String tripId);

  Future<Trip> endDrive(String tripId, {required double distanceKm, required int stops});

  Future<Trip> addVisit(String tripId, Visit visit);

  Future<Trip> finishTrip(String tripId);

  Future<Trip> saveRouteReason(String tripId, String reason);

  Future<Trip> saveExpense(String tripId, Expense expense);

  Future<Trip> submitReport(String tripId);

  Future<List<TripApprovalItem>> getApprovals(ApprovalKind kind);

  Future<int> getApprovalCount();

  Future<void> approve(String approvalId);

  Future<void> reject(String approvalId, String note);
}
