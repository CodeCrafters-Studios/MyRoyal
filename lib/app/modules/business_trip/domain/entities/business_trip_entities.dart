// Entities for Perjalanan Dinas (Business Trip).
// Shapes follow the proposed API contract in
// docs/superpowers/specs/2026-12-14-business-trip-design.md §11.
// The contract is not agreed yet: data comes from a dummy data source.

enum TripStatus {
  draft('Draft'),
  submitted('Diajukan'),
  approved('Disetujui'),
  inProgress('Berjalan'),
  completed('Selesai'),
  reportSubmitted('Laporan diajukan'),
  reportRejected('Laporan ditolak'),
  reportApproved('Laporan disetujui'),
  settled('Dibayar'),
  rejected('Ditolak'),
  cancelled('Dibatalkan');

  const TripStatus(this.label);
  final String label;

  bool get canStartDrive => this == approved || this == inProgress;
  bool get canCancel => this == draft || this == submitted || this == approved;
}

enum TripType {
  domestic('Dalam Negeri'),
  overseas('Luar Negeri'),
  secondment('Datasering');

  const TripType(this.label);
  final String label;
}

/// Transport group chosen on the request form.
enum TransportGroup {
  company('Kendaraan dinas'),
  public('Kendaraan umum'),
  other('Lainnya');

  const TransportGroup(this.label);
  final String label;
}

/// Sub-choice for Kendaraan dinas. API codes COMPANY_CAR / COMPANY_MOTORCYCLE.
enum CompanyVehicle {
  car('Mobil', 'Mobil dinas', 10),
  motorcycle('Motor', 'Motor dinas', 35);

  const CompanyVehicle(this.label, this.fullLabel, this.kmPerLitre);
  final String label;
  final String fullLabel;
  final int kmPerLitre;
}

/// Sub-choice for Kendaraan umum (`transport_mode`).
enum PublicMode {
  plane('Pesawat', 'air'),
  train('Kereta', 'land'),
  bus('Bus / Travel', 'land');

  const PublicMode(this.label, this.travelClass);
  final String label;
  final String travelClass;
}

enum OriginKind {
  home('Rumah'),
  office('Kantor'),
  other('Lokasi lain');

  const OriginKind(this.label);
  final String label;
}

enum ExpenseCategory {
  lodging('Hotel', true),
  meal('Uang makan', false),
  pocket('Uang saku', false),
  fuel('Bensin', true),
  toll('Tol', true),
  parking('Parkir', true),
  other('Lain-lain', true);

  const ExpenseCategory(this.label, this.needsReceipt);
  final String label;
  final bool needsReceipt;

  String get shortLabel => switch (this) {
        ExpenseCategory.meal => 'Makan',
        ExpenseCategory.pocket => 'Saku',
        _ => label,
      };

  bool get isAllowance =>
      this == ExpenseCategory.meal || this == ExpenseCategory.pocket;
}

enum ApprovalState { pending, approved, rejected }

enum FlagSeverity { ok, warn, info }

class Place {
  const Place({
    required this.label,
    required this.city,
    required this.address,
  });

  final String label;
  final String city;
  final String address;
}

class Destination {
  const Destination({
    required this.place,
    required this.dateFrom,
    required this.dateTo,
  });

  final Place place;
  final DateTime dateFrom;
  final DateTime dateTo;
}

class AllowanceRate {
  const AllowanceRate({
    required this.level,
    required this.levelLabel,
    required this.mealMajor,
    required this.mealOther,
    required this.pocket,
    required this.lodgingCap,
    required this.landClass,
    required this.airClass,
    required this.majorCities,
    this.overseasUsdAsia,
    this.overseasUsdJapanEuropeUsa,
  });

  final int level;
  final String levelLabel;
  final int mealMajor;
  final int mealOther;
  final int pocket;
  final int lodgingCap;
  final String landClass;
  final String airClass;
  final List<String> majorCities;
  final int? overseasUsdAsia;
  final int? overseasUsdJapanEuropeUsa;

  bool get hasOverseasAllowance => overseasUsdAsia != null;

  bool isMajorCity(String city) => majorCities
      .any((c) => c.toLowerCase() == city.trim().toLowerCase());

  int mealFor(String city) => isMajorCity(city) ? mealMajor : mealOther;
}

class Employee {
  const Employee({
    required this.name,
    required this.position,
    required this.grade,
    required this.department,
    required this.businessUnit,
    required this.hasFuelAllowance,
    required this.home,
    required this.office,
  });

  final String name;
  final String position;
  final String grade;
  final String department;
  final String businessUnit;
  final bool hasFuelAllowance;
  final Place home;
  final Place office;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }
}

class TripFormData {
  const TripFormData({
    required this.employee,
    required this.allowance,
    required this.routeLimitFactor,
  });

  final Employee employee;
  final AllowanceRate allowance;
  final double routeLimitFactor;
}

class RouteEstimate {
  const RouteEstimate({
    required this.routeKm,
    required this.localKm,
    required this.durationMinutes,
    required this.limitFactor,
  });

  final double routeKm;
  final double localKm;
  final int durationMinutes;
  final double limitFactor;

  double get estimateKm => routeKm + localKm;
  double get limitKm => estimateKm * limitFactor;
}

class AdvanceLine {
  const AdvanceLine({
    required this.category,
    required this.amount,
    this.breakdown,
  });

  final ExpenseCategory category;
  final int amount;
  final String? breakdown;
}

class ApprovalStep {
  const ApprovalStep({
    required this.role,
    required this.name,
    required this.state,
    this.at,
    this.note,
  });

  final String role;
  final String name;
  final ApprovalState state;
  final DateTime? at;
  final String? note;
}

class Stop {
  const Stop({required this.from, required this.to});
  final DateTime from;
  final DateTime to;
}

class Drive {
  const Drive({
    required this.id,
    required this.title,
    required this.startedAt,
    this.endedAt,
    required this.distanceKm,
    required this.stops,
  });

  final String id;
  final String title;
  final DateTime startedAt;
  final DateTime? endedAt;
  final double distanceKm;
  final int stops;

  bool get isPlanned => endedAt == null && distanceKm == 0;
  Duration get duration =>
      (endedAt ?? startedAt).difference(startedAt);
}

class Visit {
  const Visit({
    required this.id,
    required this.at,
    required this.place,
    required this.kind,
    required this.result,
  });

  final String id;
  final DateTime at;
  final String place;
  final String kind;
  final String result;
}

class TripFlag {
  const TripFlag({
    required this.code,
    required this.severity,
    required this.title,
    required this.message,
    this.statusLabel,
  });

  final String code;
  final FlagSeverity severity;
  final String title;
  final String message;
  final String? statusLabel;
}

class Expense {
  const Expense({
    required this.id,
    required this.category,
    required this.date,
    required this.amount,
    this.title,
    this.city,
    this.receiptName,
    this.nights,
    this.pricePerNight,
    this.litres,
    this.odometerKm,
    this.dateTo,
  });

  final String id;
  final ExpenseCategory category;
  final DateTime date;
  final DateTime? dateTo;

  /// Amount reimbursed (lodging is capped at the level's plafon).
  final int amount;
  final String? title;
  final String? city;
  final String? receiptName;
  final int? nights;
  final int? pricePerNight;
  final double? litres;
  final int? odometerKm;

  int get receiptAmount =>
      pricePerNight != null && nights != null ? pricePerNight! * nights! : amount;
}

class AllowanceDay {
  const AllowanceDay({
    required this.date,
    required this.cityLabel,
    required this.note,
    required this.amount,
  });

  final DateTime date;
  final String cityLabel;
  final String note;
  final int amount;
}

class Trip {
  const Trip({
    required this.id,
    required this.employee,
    required this.status,
    required this.tripType,
    required this.transport,
    this.vehicle,
    this.publicMode,
    this.transportOther,
    required this.origin,
    required this.destinations,
    required this.task,
    this.notes,
    this.letterNumber,
    this.estimate,
    this.advance = const [],
    this.advancePaid = false,
    this.approvals = const [],
    this.drives = const [],
    this.visits = const [],
    this.expenses = const [],
    this.flags = const [],
    this.routeReason,
    this.rejectNote,
    this.reportRejectNote,
  });

  final String id;
  final Employee employee;
  final TripStatus status;
  final TripType tripType;
  final TransportGroup transport;
  final CompanyVehicle? vehicle;
  final PublicMode? publicMode;
  final String? transportOther;
  final Place origin;
  final List<Destination> destinations;
  final String task;
  final String? notes;
  final String? letterNumber;
  final RouteEstimate? estimate;
  final List<AdvanceLine> advance;
  final bool advancePaid;
  final List<ApprovalStep> approvals;
  final List<Drive> drives;
  final List<Visit> visits;
  final List<Expense> expenses;
  final List<TripFlag> flags;
  final String? routeReason;
  final String? rejectNote;
  final String? reportRejectNote;

  bool get isTracked => transport == TransportGroup.company;

  DateTime get dateFrom => destinations.first.dateFrom;
  DateTime get dateTo => destinations.last.dateTo;

  String get routeTitle {
    final cities = <String>[_originShort, ...destinations.map((d) => d.place.city)];
    return cities.join(' → ');
  }

  String get _originShort {
    if (origin.label == employee.home.label) return 'Rumah';
    if (origin.label == employee.office.label) return 'Kantor';
    return origin.city;
  }

  String get transportLabel => switch (transport) {
        TransportGroup.company => (vehicle ?? CompanyVehicle.car).fullLabel,
        TransportGroup.public => publicMode?.label ?? 'Kendaraan umum',
        TransportGroup.other => transportOther ?? 'Lainnya',
      };

  double get drivenKm =>
      drives.fold<double>(0, (sum, d) => sum + d.distanceKm);

  int get advanceTotal => advance.fold<int>(0, (s, l) => s + l.amount);

  int get expenseTotal => expenses.fold<int>(0, (s, e) => s + e.amount);

  bool get isOverLimit =>
      estimate != null && drivenKm > estimate!.limitKm;

  int get driveMinutes =>
      drives.fold<int>(0, (s, d) => s + d.duration.inMinutes);

  int get stopCount => drives.fold<int>(0, (s, d) => s + d.stops);

  /// Legs the employee is expected to drive: origin → d1, local, d1 → d2 …, dn → origin.
  List<String> get plannedLegs {
    final cities = destinations.map((d) => d.place.city).toList();
    final legs = <String>['${origin.city} → ${cities.first}', 'Di ${cities.first}'];
    for (var i = 1; i < cities.length; i++) {
      legs.add('${cities[i - 1]} → ${cities[i]}');
    }
    legs.add('${cities.last} → ${origin.city}');
    return legs;
  }

  /// Next leg not driven yet, shown dashed on the detail timeline.
  String? get nextLeg =>
      drives.length < plannedLegs.length ? plannedLegs[drives.length] : null;

  Trip copyWith({
    TripStatus? status,
    String? letterNumber,
    List<ApprovalStep>? approvals,
    List<Drive>? drives,
    List<Visit>? visits,
    List<Expense>? expenses,
    List<TripFlag>? flags,
    String? routeReason,
    String? rejectNote,
    String? reportRejectNote,
  }) {
    return Trip(
      id: id,
      employee: employee,
      status: status ?? this.status,
      tripType: tripType,
      transport: transport,
      vehicle: vehicle,
      publicMode: publicMode,
      transportOther: transportOther,
      origin: origin,
      destinations: destinations,
      task: task,
      notes: notes,
      letterNumber: letterNumber ?? this.letterNumber,
      estimate: estimate,
      advance: advance,
      advancePaid: advancePaid,
      approvals: approvals ?? this.approvals,
      drives: drives ?? this.drives,
      visits: visits ?? this.visits,
      expenses: expenses ?? this.expenses,
      flags: flags ?? this.flags,
      routeReason: routeReason ?? this.routeReason,
      rejectNote: rejectNote ?? this.rejectNote,
      reportRejectNote: reportRejectNote ?? this.reportRejectNote,
    );
  }
}

class TripSummary {
  const TripSummary({
    required this.tripCount,
    required this.distanceKm,
    required this.claimedAmount,
    required this.waitingCount,
  });

  final int tripCount;
  final double distanceKm;
  final int claimedAmount;
  final int waitingCount;
}

enum ApprovalKind { trip, report }

class TripApprovalItem {
  const TripApprovalItem({
    required this.id,
    required this.kind,
    required this.trip,
  });

  final String id;
  final ApprovalKind kind;
  final Trip trip;
}

/// Request body for creating a trip (maps to POST myroyaltrip/trips).
class TripRequest {
  const TripRequest({
    required this.tripType,
    required this.transport,
    this.vehicle,
    this.publicMode,
    this.transportOther,
    required this.origin,
    required this.destinations,
    required this.task,
    required this.localKm,
    required this.advance,
    this.estimate,
  });

  final TripType tripType;
  final TransportGroup transport;
  final CompanyVehicle? vehicle;
  final PublicMode? publicMode;
  final String? transportOther;
  final Place origin;
  final List<Destination> destinations;
  final String task;
  final double localKm;
  final List<AdvanceLine> advance;
  final RouteEstimate? estimate;
}
