import 'package:MyRoyal/app/modules/business_trip/domain/entities/business_trip_entities.dart';
import 'package:MyRoyal/app/modules/business_trip/domain/repositories/business_trip_repository.dart';

/// In-memory dummy implementation of [BusinessTripRepository].
///
/// The API contract is not ready yet (design doc §11 is a proposal), so the
/// UI runs against this. State lives for the app session only. Data mirrors
/// the Figma screens on page "Business Trip".
class BusinessTripDummyRepository implements BusinessTripRepository {
  BusinessTripDummyRepository() {
    _seed();
  }

  static const _latency = Duration(milliseconds: 450);

  static const employee = Employee(
    name: 'Budi Santoso',
    position: 'Field Engineer',
    grade: 'Staff 3',
    department: 'Service',
    businessUnit: 'RAS',
    hasFuelAllowance: false,
    home: Place(
      label: 'Rumah',
      city: 'Jakarta',
      address: 'Jl. Kemang Raya No. 21, Jakarta Selatan',
    ),
    office: Place(
      label: 'Royal Corp HQ',
      city: 'Jakarta',
      address: 'Jl. Jend. Sudirman Kav. 52, Jakarta Selatan',
    ),
  );

  static const allowance = AllowanceRate(
    level: 2,
    levelLabel: 'Staf',
    mealMajor: 50000,
    mealOther: 40000,
    pocket: 30000,
    lodgingCap: 400000,
    landClass: 'Travel / Bis AC / KA Bisnis',
    airClass: 'Ekonomi',
    majorCities: [
      'Jakarta', 'Tangerang', 'Medan', 'Batam', 'Surabaya', 'Makassar',
      'Pekanbaru', 'Bali', 'Kupang', 'Balikpapan', 'Palu', 'Lombok',
    ],
  );

  final Map<String, Trip> _trips = {};
  final Map<String, TripApprovalItem> _approvals = {};
  int _seq = 210;

  Future<T> _delay<T>(T value) => Future.delayed(_latency, () => value);

  static DateTime _d(int day, [int h = 0, int m = 0, int month = 12]) =>
      DateTime(2026, month, day, h, m);

  void _seed() {
    const surabaya = Place(
      label: 'PT Sinar Rungkut Abadi',
      city: 'Surabaya',
      address: 'Jl. Rungkut Industri III No. 18, Surabaya',
    );
    const malang = Place(
      label: 'CV Mitra Kencana',
      city: 'Malang',
      address: 'Jl. Raya Karanglo No. 7, Malang',
    );
    final approvedSteps = [
      ApprovalStep(
        role: 'Atasan',
        name: 'Rina Kartika',
        state: ApprovalState.approved,
        at: _d(10, 9, 12),
      ),
      ApprovalStep(
        role: 'HRD & PGA',
        name: 'Diketahui',
        state: ApprovalState.approved,
        at: _d(10, 13, 0),
      ),
    ];

    final active = Trip(
      id: 'T-0193',
      employee: employee,
      status: TripStatus.inProgress,
      tripType: TripType.domestic,
      transport: TransportGroup.company,
      vehicle: CompanyVehicle.car,
      origin: employee.office,
      destinations: [
        Destination(place: surabaya, dateFrom: _d(15), dateTo: _d(16)),
        Destination(place: malang, dateFrom: _d(16), dateTo: _d(17)),
      ],
      task: 'Presentasi proposal & survei gudang klien',
      notes: 'Menginap di Hotel Santika Gubeng',
      letterNumber: '014/PGA-ST/XII/2026',
      estimate: const RouteEstimate(
        routeKm: 1710,
        localKm: 40,
        durationMinutes: 1470,
        limitFactor: 1.2,
      ),
      advance: const [
        AdvanceLine(category: ExpenseCategory.meal, amount: 140000),
        AdvanceLine(category: ExpenseCategory.pocket, amount: 90000),
        AdvanceLine(category: ExpenseCategory.toll, amount: 450000),
        AdvanceLine(category: ExpenseCategory.fuel, amount: 600000),
      ],
      advancePaid: true,
      approvals: approvedSteps,
      drives: [
        Drive(
          id: 'D-75',
          title: 'Jakarta → Surabaya',
          startedAt: _d(15, 6, 2),
          endedAt: _d(15, 17, 40),
          distanceKm: 786.2,
          stops: 4,
        ),
        Drive(
          id: 'D-76',
          title: 'Di Surabaya',
          startedAt: _d(16, 9, 10),
          endedAt: _d(16, 9, 52),
          distanceKm: 17.8,
          stops: 0,
        ),
      ],
      visits: [
        Visit(
          id: 'V-1',
          at: _d(15, 15, 20),
          place: 'PT Sinar Rungkut Abadi',
          kind: 'Customer',
          result: 'Presentasi proposal, klien minta revisi harga.',
        ),
        Visit(
          id: 'V-2',
          at: _d(16, 9, 55),
          place: 'Gudang Rungkut Industri',
          kind: 'Customer',
          result: 'Survei panel distribusi, 3 unit perlu diganti.',
        ),
      ],
    );

    final submitted = Trip(
      id: 'T-0201',
      employee: employee,
      status: TripStatus.submitted,
      tripType: TripType.domestic,
      transport: TransportGroup.company,
      vehicle: CompanyVehicle.car,
      origin: employee.office,
      destinations: [
        Destination(
          place: const Place(
            label: 'Royal Bandung',
            city: 'Bandung',
            address: 'Jl. Soekarno-Hatta No. 590, Bandung',
          ),
          dateFrom: _d(18),
          dateTo: _d(18),
        ),
      ],
      task: 'Instalasi panel distribusi cabang',
      estimate: const RouteEstimate(
        routeKm: 302,
        localKm: 0,
        durationMinutes: 300,
        limitFactor: 1.2,
      ),
      advance: const [
        AdvanceLine(category: ExpenseCategory.meal, amount: 40000),
        AdvanceLine(category: ExpenseCategory.pocket, amount: 30000),
      ],
      approvals: const [
        ApprovalStep(
          role: 'Atasan',
          name: 'Rina Kartika',
          state: ApprovalState.pending,
        ),
      ],
    );

    final settled = Trip(
      id: 'T-0188',
      employee: employee,
      status: TripStatus.settled,
      tripType: TripType.domestic,
      transport: TransportGroup.company,
      vehicle: CompanyVehicle.car,
      origin: employee.office,
      destinations: [
        Destination(
          place: const Place(
            label: 'Dealer Cikarang',
            city: 'Cikarang',
            address: 'Jl. Raya Industri No. 3, Cikarang',
          ),
          dateFrom: _d(12),
          dateTo: _d(12),
        ),
      ],
      task: 'Kunjungan rutin dealer & penagihan',
      letterNumber: '011/PGA-ST/XII/2026',
      estimate: const RouteEstimate(
        routeKm: 90,
        localKm: 6,
        durationMinutes: 150,
        limitFactor: 1.2,
      ),
      advance: const [
        AdvanceLine(category: ExpenseCategory.meal, amount: 40000),
        AdvanceLine(category: ExpenseCategory.fuel, amount: 160000),
      ],
      advancePaid: true,
      approvals: [
        ApprovalStep(
          role: 'Diajukan',
          name: 'Budi Santoso',
          state: ApprovalState.approved,
          at: _d(10, 8, 30),
        ),
        ApprovalStep(
          role: 'Disetujui atasan',
          name: 'Rina Kartika, Department Head',
          state: ApprovalState.approved,
          at: _d(10, 9, 12),
        ),
        ApprovalStep(
          role: 'Laporan disetujui',
          name: 'Rina Kartika',
          state: ApprovalState.approved,
          at: _d(13, 10, 40),
        ),
        ApprovalStep(
          role: 'Lunas',
          name: 'HRD Personalia Pusat',
          state: ApprovalState.approved,
          at: _d(15, 14, 5),
        ),
      ],
      drives: [
        Drive(
          id: 'D-70',
          title: 'Kantor → Cikarang',
          startedAt: _d(12, 7, 30),
          endedAt: _d(12, 10, 35),
          distanceKm: 97.3,
          stops: 1,
        ),
      ],
      visits: [
        Visit(
          id: 'V-0',
          at: _d(12, 9, 0),
          place: 'Dealer Cikarang',
          kind: 'Customer',
          result: 'Penagihan termin 2 diterima.',
        ),
        Visit(
          id: 'V-01',
          at: _d(12, 10, 0),
          place: 'Dealer Lippo Cikarang',
          kind: 'Customer',
          result: 'Kunjungan rutin, stok aman.',
        ),
      ],
      expenses: [
        Expense(
          id: 'E-1',
          category: ExpenseCategory.fuel,
          date: _d(12),
          amount: 150000,
          litres: 12.4,
          odometerKm: 48012,
          receiptName: 'struk-bbm.jpg',
        ),
        Expense(
          id: 'E-2',
          category: ExpenseCategory.toll,
          date: _d(12),
          amount: 64000,
          title: 'E-toll Cikampek',
          receiptName: 'etoll.jpg',
        ),
        Expense(
          id: 'E-3',
          category: ExpenseCategory.parking,
          date: _d(12),
          amount: 10000,
          title: 'Parkir dealer',
          receiptName: 'parkir.jpg',
        ),
      ],
      flags: const [
        TripFlag(
          code: 'ALL_OK',
          severity: FlagSeverity.ok,
          title: 'Semua pemeriksaan lolos',
          message: 'Jarak GPS sesuai odometer (98 km) dan liter BBM sesuai perkiraan.',
        ),
      ],
    );

    final motor = Trip(
      id: 'T-0185',
      employee: employee,
      status: TripStatus.settled,
      tripType: TripType.domestic,
      transport: TransportGroup.company,
      vehicle: CompanyVehicle.motorcycle,
      origin: employee.home,
      destinations: [
        Destination(
          place: const Place(
            label: 'Gudang Bogor',
            city: 'Bogor',
            address: 'Jl. Raya Pajajaran No. 88, Bogor',
          ),
          dateFrom: _d(5),
          dateTo: _d(5),
        ),
      ],
      task: 'Survei gudang distributor',
      letterNumber: '006/PGA-ST/XII/2026',
      estimate: const RouteEstimate(
        routeKm: 110,
        localKm: 0,
        durationMinutes: 180,
        limitFactor: 1.2,
      ),
      approvals: approvedSteps,
      drives: [
        Drive(
          id: 'D-60',
          title: 'Rumah → Bogor',
          startedAt: _d(5, 7, 0),
          endedAt: _d(5, 9, 40),
          distanceKm: 118.4,
          stops: 2,
        ),
      ],
    );

    final rejected = Trip(
      id: 'T-0170',
      employee: employee,
      status: TripStatus.rejected,
      tripType: TripType.domestic,
      transport: TransportGroup.company,
      vehicle: CompanyVehicle.car,
      origin: employee.office,
      destinations: [
        Destination(
          place: const Place(
            label: 'PT Krakatau Posco',
            city: 'Serang',
            address: 'Jl. Industri No. 5, Cilegon',
          ),
          dateFrom: _d(28, 0, 0, 11),
          dateTo: _d(28, 0, 0, 11),
        ),
      ],
      task: 'Perbaikan panel distribusi',
      estimate: const RouteEstimate(
        routeKm: 191,
        localKm: 0,
        durationMinutes: 210,
        limitFactor: 1.2,
      ),
      approvals: [
        ApprovalStep(
          role: 'Atasan',
          name: 'Rina Kartika',
          state: ApprovalState.rejected,
          at: _d(26, 10, 4, 11),
          note: 'Tanggal bentrok dengan audit gudang. Silakan ajukan ulang untuk minggu depan.',
        ),
      ],
      rejectNote: 'Tanggal bentrok dengan audit gudang. Silakan ajukan ulang untuk minggu depan.',
    );

    for (final t in [submitted, active, settled, motor, rejected]) {
      _trips[t.id] = t;
    }

    _seedApprovals();
  }

  void _seedApprovals() {
    Trip other({
      required String id,
      required String name,
      required String position,
      required String unit,
      required List<Destination> dest,
      required String task,
      required RouteEstimate est,
      required List<AdvanceLine> advance,
      TripStatus status = TripStatus.submitted,
      List<Expense> expenses = const [],
      List<Drive> drives = const [],
      List<TripFlag> flags = const [],
      String? letter,
      String? reason,
    }) {
      final emp = Employee(
        name: name,
        position: position,
        grade: '',
        department: '',
        businessUnit: unit,
        hasFuelAllowance: false,
        home: employee.home,
        office: employee.office,
      );
      return Trip(
        id: id,
        employee: emp,
        status: status,
        tripType: TripType.domestic,
        transport: TransportGroup.company,
        vehicle: CompanyVehicle.car,
        origin: employee.office,
        destinations: dest,
        task: task,
        estimate: est,
        advance: advance,
        expenses: expenses,
        drives: drives,
        flags: flags,
        letterNumber: letter,
        routeReason: reason,
      );
    }

    final a1 = other(
      id: 'T-0207',
      name: 'Budi Santoso',
      position: 'Field Engineer',
      unit: 'RAS',
      dest: [
        Destination(
          place: const Place(
            label: 'PT Krakatau Posco',
            city: 'Cilegon',
            address: 'Jl. Industri No. 5, Cilegon',
          ),
          dateFrom: _d(19),
          dateTo: _d(19),
        ),
      ],
      task: 'Perbaikan panel distribusi',
      est: const RouteEstimate(
        routeKm: 236,
        localKm: 0,
        durationMinutes: 240,
        limitFactor: 1.2,
      ),
      advance: const [AdvanceLine(category: ExpenseCategory.toll, amount: 150000)],
    );
    final a2 = other(
      id: 'T-0208',
      name: 'Sari Wulandari',
      position: 'Account Manager',
      unit: 'CAM',
      dest: [
        Destination(
          place: const Place(label: 'Dealer Bandung', city: 'Bandung', address: 'Bandung'),
          dateFrom: _d(18),
          dateTo: _d(19),
        ),
        Destination(
          place: const Place(label: 'Pameran Cirebon', city: 'Cirebon', address: 'Cirebon'),
          dateFrom: _d(19),
          dateTo: _d(20),
        ),
      ],
      task: 'Kunjungan 4 dealer & pameran',
      est: const RouteEstimate(
        routeKm: 592,
        localKm: 20,
        durationMinutes: 600,
        limitFactor: 1.2,
      ),
      advance: const [
        AdvanceLine(category: ExpenseCategory.meal, amount: 150000),
        AdvanceLine(category: ExpenseCategory.pocket, amount: 105000),
        AdvanceLine(category: ExpenseCategory.toll, amount: 395000),
        AdvanceLine(category: ExpenseCategory.fuel, amount: 500000),
      ],
    );
    final r1 = other(
      id: 'T-0179',
      name: 'Andi Pratama',
      position: 'Sales Engineer',
      unit: 'BM',
      status: TripStatus.reportSubmitted,
      letter: '021/PGA-ST/XII/2026',
      dest: [
        Destination(
          place: const Place(label: 'Distributor Semarang', city: 'Semarang', address: 'Semarang'),
          dateFrom: _d(8),
          dateTo: _d(9),
        ),
        Destination(
          place: const Place(label: 'Distributor Solo', city: 'Solo', address: 'Solo'),
          dateFrom: _d(9),
          dateTo: _d(10),
        ),
      ],
      task: 'Antar sampel & kunjungan distributor',
      est: const RouteEstimate(
        routeKm: 1676,
        localKm: 20,
        durationMinutes: 1500,
        limitFactor: 1.2,
      ),
      advance: const [AdvanceLine(category: ExpenseCategory.fuel, amount: 1200000)],
      drives: [
        Drive(
          id: 'D-50',
          title: 'Jakarta → Semarang → Solo',
          startedAt: _d(8, 5, 0),
          endedAt: _d(10, 20, 0),
          distanceKm: 2096,
          stops: 9,
        ),
      ],
      reason: 'Antar sampel ke gudang distributor di Boyolali.',
      expenses: [
        Expense(id: 'R-1', category: ExpenseCategory.lodging, date: _d(8), amount: 800000, nights: 2),
        Expense(id: 'R-2', category: ExpenseCategory.meal, date: _d(8), amount: 210000),
        Expense(id: 'R-3', category: ExpenseCategory.fuel, date: _d(8), amount: 2480000, litres: 268),
        Expense(id: 'R-4', category: ExpenseCategory.toll, date: _d(8), amount: 512000),
      ],
      flags: const [
        TripFlag(
          code: 'FUEL_OVER_EXPECTED',
          severity: FlagSeverity.warn,
          title: 'BBM lebih banyak dari perkiraan',
          message: '268,0 l diklaim · perkiraan dari GPS 209,6 l (+28%)',
        ),
        TripFlag(
          code: 'ROUTE_OVER_LIMIT',
          severity: FlagSeverity.warn,
          title: 'Rute lewat batas wajar 61 km',
          message: 'Batas 2.035 km · GPS 2.096 km',
        ),
        TripFlag(
          code: 'ODOMETER_OK',
          severity: FlagSeverity.ok,
          title: 'Odometer sesuai GPS',
          message: '2.104 km odometer · selisih 0,4%',
        ),
      ],
    );

    _approvals['A-551'] = TripApprovalItem(id: 'A-551', kind: ApprovalKind.trip, trip: a1);
    _approvals['A-552'] = TripApprovalItem(id: 'A-552', kind: ApprovalKind.trip, trip: a2);
    _approvals['A-560'] = TripApprovalItem(id: 'A-560', kind: ApprovalKind.report, trip: r1);
  }

  Trip _get(String id) {
    final t = _trips[id];
    if (t == null) throw StateError('Perjalanan $id tidak ditemukan');
    return t;
  }

  Trip _put(Trip t) => _trips[t.id] = t;

  @override
  Future<TripFormData> getFormData() => _delay(const TripFormData(
        employee: employee,
        allowance: allowance,
        routeLimitFactor: 1.2,
      ));

  @override
  Future<TripSummary> getSummary(DateTime month) async {
    final trips = await getTrips(month);
    // Dummy: two earlier trips this month (822,3 km) are not in the list.
    const earlierKm = 822.3;
    return TripSummary(
      tripCount: 6,
      distanceKm: earlierKm + trips.fold<double>(0, (s, t) => s + t.drivenKm),
      claimedAmount: 2763000,
      waitingCount: trips.where((t) => t.status == TripStatus.submitted).length,
    );
  }

  @override
  Future<List<Trip>> getTrips(DateTime month) {
    final list = _trips.values.toList()
      ..sort((a, b) => b.dateFrom.compareTo(a.dateFrom));
    return _delay(list);
  }

  @override
  Future<Trip?> getActiveTrip() => _delay(_trips.values
      .where((t) => t.status == TripStatus.inProgress)
      .firstOrNull);

  @override
  Future<Trip> getTrip(String id) => _delay(_get(id));

  // Rough road distances for the dummy estimate (km).
  static const _km = <String, int>{
    'jakarta|surabaya': 780,
    'surabaya|malang': 95,
    'malang|jakarta': 835,
    'jakarta|bandung': 151,
    'jakarta|cikarang': 45,
    'jakarta|bogor': 60,
    'jakarta|serang': 95,
    'jakarta|cilegon': 118,
    'bandung|cirebon': 130,
    'cirebon|jakarta': 220,
    'jakarta|semarang': 450,
    'semarang|solo': 100,
    'solo|jakarta': 560,
  };

  int _leg(String a, String b) {
    final x = a.toLowerCase();
    final y = b.toLowerCase();
    if (x == y) return 10;
    return _km['$x|$y'] ?? _km['$y|$x'] ?? 120;
  }

  @override
  Future<RouteEstimate> estimate({
    required Place origin,
    required List<Destination> destinations,
    required double localKm,
  }) {
    final stops = [origin.city, ...destinations.map((d) => d.place.city), origin.city];
    var km = 0;
    for (var i = 0; i < stops.length - 1; i++) {
      km += _leg(stops[i], stops[i + 1]);
    }
    return _delay(RouteEstimate(
      routeKm: km.toDouble(),
      localKm: localKm,
      durationMinutes: (km / 70 * 60).round(),
      limitFactor: 1.2,
    ));
  }

  @override
  Future<Trip> submitTrip(TripRequest r) async {
    // E6: backend refuses overlapping dates with another active trip.
    for (final t in _trips.values) {
      final active = t.status == TripStatus.submitted ||
          t.status == TripStatus.approved ||
          t.status == TripStatus.inProgress;
      final overlaps = !r.destinations.last.dateTo.isBefore(t.dateFrom) &&
          !r.destinations.first.dateFrom.isAfter(t.dateTo);
      if (active && overlaps) {
        await Future.delayed(_latency);
        throw TripOverlapException(t);
      }
    }
    final id = 'T-0${_seq++}';
    final trip = Trip(
      id: id,
      employee: employee,
      status: TripStatus.submitted,
      tripType: r.tripType,
      transport: r.transport,
      vehicle: r.vehicle,
      publicMode: r.publicMode,
      transportOther: r.transportOther,
      origin: r.origin,
      destinations: r.destinations,
      task: r.task,
      estimate: r.estimate,
      advance: r.advance,
      approvals: const [
        ApprovalStep(role: 'Atasan', name: 'Rina Kartika', state: ApprovalState.pending),
      ],
    );
    return _delay(_put(trip));
  }

  @override
  Future<Trip> cancelTrip(String id, String reason) =>
      _delay(_put(_get(id).copyWith(status: TripStatus.cancelled)));

  @override
  Future<Trip> startDrive(String tripId) {
    final t = _get(tripId);
    return _delay(_put(t.copyWith(status: TripStatus.inProgress)));
  }

  @override
  Future<Trip> endDrive(String tripId, {required double distanceKm, required int stops}) {
    final t = _get(tripId);
    final now = DateTime.now();
    final drive = Drive(
      id: 'D-${now.millisecondsSinceEpoch}',
      title: t.nextLeg ?? 'Perjalanan ${t.drives.length + 1}',
      startedAt: now.subtract(const Duration(hours: 3, minutes: 12)),
      endedAt: now,
      distanceKm: distanceKm,
      stops: stops,
    );
    return _delay(_put(t.copyWith(drives: [...t.drives, drive])));
  }

  @override
  Future<Trip> addVisit(String tripId, Visit visit) {
    final t = _get(tripId);
    return _delay(_put(t.copyWith(visits: [...t.visits, visit])));
  }

  @override
  Future<Trip> finishTrip(String tripId) {
    var t = _get(tripId);
    // Dummy only: fill the legs that were not driven in the demo so the
    // summary matches Figma 06 (over the route limit, one GPS gap).
    if (t.id == 'T-0193' && t.drives.length < 4) {
      t = t.copyWith(drives: [
        ...t.drives.take(2),
        Drive(
          id: 'D-77',
          title: 'Surabaya → Malang',
          startedAt: _d(16, 13, 0),
          endedAt: _d(16, 15, 10),
          distanceKm: 94.6,
          stops: 1,
        ),
        Drive(
          id: 'D-78',
          title: 'Malang → Jakarta',
          startedAt: _d(17, 6, 0),
          endedAt: _d(17, 18, 48),
          distanceKm: 1249.4,
          stops: 6,
        ),
      ]);
    }
    final flags = <TripFlag>[
      if (t.id == 'T-0193')
        const TripFlag(
          code: 'GPS_GAP',
          severity: FlagSeverity.warn,
          title: 'GPS terputus',
          message: 'GPS terputus 12 menit di Perjalanan 4 (Tol Cipali km 142). '
              'Bagian ini dihitung garis lurus: 9,4 km.',
        ),
    ];
    final expenses = t.expenses.isNotEmpty || t.id != 'T-0193' ? t.expenses : _reportSeed();
    return _delay(_put(t.copyWith(
      status: TripStatus.completed,
      flags: flags,
      expenses: expenses,
    )));
  }

  List<Expense> _reportSeed() => [
        Expense(
          id: 'X-1',
          category: ExpenseCategory.lodging,
          date: _d(15),
          dateTo: _d(16),
          amount: 400000,
          title: 'Hotel Santika Gubeng',
          city: 'Surabaya',
          nights: 1,
          pricePerNight: 450000,
          receiptName: 'struk-santika.jpg',
        ),
        Expense(
          id: 'X-2',
          category: ExpenseCategory.lodging,
          date: _d(16),
          dateTo: _d(17),
          amount: 400000,
          title: 'Ibis Styles Malang',
          city: 'Malang',
          nights: 1,
          pricePerNight: 450000,
          receiptName: 'struk-ibis.jpg',
        ),
        for (final f in const [
          (15, 40.0, 400000, 48210),
          (15, 38.5, 385000, 48602),
          (16, 37.0, 370000, 48990),
          (17, 39.0, 390000, 49390),
          (17, 38.0, 380000, 49780),
          (17, 39.0, 390000, 50160),
        ])
          Expense(
            id: 'F-${f.$4}',
            category: ExpenseCategory.fuel,
            date: _d(f.$1, 11, 42),
            amount: f.$3,
            litres: f.$2,
            odometerKm: f.$4,
            title: 'SPBU',
            receiptName: 'struk-bbm-${f.$4}.jpg',
          ),
        for (final t in const [
          ('Tol Cikampek – Cipali', 145000),
          ('Tol Batang – Semarang', 98000),
          ('Tol Surabaya – Malang', 32000),
          ('Tol Malang – Pandaan', 25000),
          ('Tol Semarang – Cikampek', 95000),
        ])
          Expense(
            id: 'T-${t.$1}',
            category: ExpenseCategory.toll,
            date: _d(15),
            amount: t.$2,
            title: t.$1,
            receiptName: 'etoll.jpg',
          ),
        for (final p in const [
          ('Parkir Hotel Santika', 30000),
          ('Parkir Gudang Rungkut', 20000),
          ('Parkir Ibis Malang', 30000),
        ])
          Expense(
            id: 'P-${p.$1}',
            category: ExpenseCategory.parking,
            date: _d(16),
            amount: p.$2,
            title: p.$1,
            receiptName: 'parkir.jpg',
          ),
      ];

  @override
  Future<Trip> saveRouteReason(String tripId, String reason) =>
      _delay(_put(_get(tripId).copyWith(routeReason: reason)));

  @override
  Future<Trip> saveExpense(String tripId, Expense expense) {
    final t = _get(tripId);
    final list = [...t.expenses];
    final i = list.indexWhere((e) => e.id == expense.id);
    if (i >= 0) {
      list[i] = expense;
    } else {
      list.add(expense);
    }
    return _delay(_put(t.copyWith(expenses: list)));
  }

  @override
  Future<Trip> submitReport(String tripId) =>
      _delay(_put(_get(tripId).copyWith(status: TripStatus.reportSubmitted)));

  @override
  Future<List<TripApprovalItem>> getApprovals(ApprovalKind kind) =>
      _delay(_approvals.values.where((a) => a.kind == kind).toList());

  @override
  Future<int> getApprovalCount() => Future.value(_approvals.length);

  @override
  Future<void> approve(String approvalId) {
    _approvals.remove(approvalId);
    return _delay(null);
  }

  @override
  Future<void> reject(String approvalId, String note) {
    _approvals.remove(approvalId);
    return _delay(null);
  }
}

class TripOverlapException implements Exception {
  TripOverlapException(this.other);
  final Trip other;

  @override
  String toString() => 'Tanggal bentrok dengan perjalanan ${other.routeTitle}';
}
