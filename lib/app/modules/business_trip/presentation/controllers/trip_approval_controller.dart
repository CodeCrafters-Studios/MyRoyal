import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:MyRoyal/base/utils/dialog/app_dialog.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/repositories/business_trip_repository.dart';

/// 07 · Approval tab "Perjalanan Dinas" (07a approve with signature,
/// 07b reject with note, 11 report review).
class TripApprovalController extends GetxController {
  TripApprovalController({required this.repository});

  final BusinessTripRepository repository;

  final isLoading = true.obs;
  final kind = ApprovalKind.trip.obs;
  final trips = <TripApprovalItem>[].obs;
  final reports = <TripApprovalItem>[].obs;

  /// Drawn once, reused for later approvals (kept in memory for the dummy).
  final savedSignature = Rxn<Uint8List>();

  int get count => trips.length + reports.length;

  List<TripApprovalItem> get items => kind.value == ApprovalKind.trip ? trips : reports;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    final r = await Future.wait([
      repository.getApprovals(ApprovalKind.trip),
      repository.getApprovals(ApprovalKind.report),
    ]);
    trips.assignAll(r[0]);
    reports.assignAll(r[1]);
    isLoading.value = false;
  }

  Future<void> approve(TripApprovalItem item, {Uint8List? signature, bool remember = true}) async {
    if (signature != null && remember) savedSignature.value = signature;
    await repository.approve(item.id);
    await load();
    AppDialogImpl().showSuccessTitledSnackBar(
      title: item.kind == ApprovalKind.trip ? 'Pengajuan disetujui' : 'Laporan disetujui',
      description: '${item.trip.employee.name} · ${item.trip.routeTitle}',
    );
  }

  Future<void> reject(TripApprovalItem item, String note) async {
    await repository.reject(item.id, note);
    await load();
    AppDialogImpl().showInfoSnackbar(
      title: item.kind == ApprovalKind.trip ? 'Pengajuan ditolak' : 'Laporan dikembalikan',
      description: 'Catatan dikirim ke ${item.trip.employee.name}.',
    );
  }
}
