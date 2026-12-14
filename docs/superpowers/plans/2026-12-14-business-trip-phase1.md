# Perjalanan Dinas — Phase 1 (Surat Tugas) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Employees request a business trip (Surat Tugas) with a cash advance in MyRoyal. Approvers approve or reject it in a new Approval tab, and employees see the letter number and PDF. The Android tracking spike runs in parallel; it gates phase 2.

**Architecture:** A new module `lib/app/modules/business_trip/` (`data / domain / presentation`), built like `leave_summary`. The data source lives behind an interface. A fake source returns the shapes in spec §11, so the app can be built before the backend exists: `--dart-define=BT_FAKE=true`. Form rules are a plain Dart class (`TripRequestForm`) that is unit-tested without GetX. The Approval screen gets a tab bar; the leave list underneath is unchanged.

**Tech Stack:** Flutter, GetX, dartz `Either<Failure, T>`, `HttpService.request`, google_maps_flutter, flutter_cached_pdfview, flutter_local_notifications, intl. New dependencies: `geocoding` and `timezone`.

**Spec:** `docs/superpowers/specs/2026-12-14-business-trip-design.md` (§5–7, §11.1–11.3, §11.7–11.8, §12). Figma frames 01, 02, 03, 04, 07 and 12 are on the page "Business Trip" in https://www.figma.com/design/hFikiSdJ7uR0oee5Wlh1e1/MyRoyal.

## Global Constraints

- API prefix `myroyaltrip/`, snake_case, envelope `{code, message, data}`, bearer token (`withToken: true`). Distances are in metres (int), durations in seconds, money in rupiah (int), and IDs are strings.
- All UI copy is in Bahasa Indonesia, using the exact labels from spec §6:
  - Draft · Diajukan · Disetujui · Berjalan · Selesai
  - Laporan diajukan · Laporan ditolak · Laporan disetujui
  - Lunas · Ditolak · Dibatalkan
- Visual tokens come only from `lib/base/design/colors.dart` and `styles.dart` (Montserrat TS scale):
  - card radius 14 with the app's double shadow; control radius 12, button height 48
  - Material rounded icons; status shown as a dot plus text; no emoji
  - Match the Figma frames.
- Money displays as `Rp 1.575.000` and distance as `1.710 km` (id_ID grouping).
- The backend decides permissions (`trip.can.*`). The app never re-derives edit or cancel rules from status.
- The leave approval behaviour on the Approval screen must not change.
- Phase 1 has no GPS tracking, drives, visits or expenses. The trip detail shows only the phase 1 parts.
- `pubspec.yaml` carries the user's uncommitted version bump (1.6.2+48), so never commit that line:
  - stage only your dependency hunk, using `git diff pubspec.yaml > /tmp/p.diff`
  - edit the patch down to the dependency lines
  - stage it with `git apply --cached /tmp/p.diff`
  - commit by path: `git commit -m … -- <paths>`
- Tests use hand-written fakes (no mocktail), like `test/attendance/attendance_test_fakes.dart`.
- Calls decided while writing this plan (not in the spec), recorded here:
  - "Lokasi lain" and the destinations are picked by dropping a pin on a Google Map, then reverse-geocoded with `geocoding` (free, on device). This replaces "Places search" for phase 1, because Places would put a paid key on the phone.
  - Reminders are local and inexact (`AndroidScheduleMode.inexactAllowWhileIdle`), so no exact-alarm permission is needed.
- Before turning `BT_FAKE` off for a release, the backend team must sign off §11.1–11.3 and §11.7 (spec §11). Record any changes back in the spec.

## Review Focus

Allowance rates are fixed by HR's "Tabel Perjalanan Dinas" Rev-2 (spec §7.7). The app previews them and the backend recomputes; overseas allowances are shown in USD and never converted.


1. **Destination dates out of order** (return before departure, destination 2 before destination 1, departure in the past). Expect a field error and no submit. Tested in Task 5.
2. **Status string the app doesn't know** (the backend adds one later). Expect it to show as `—` with neutral styling, no crash. Tested in Task 2.
3. **Submit fails** (network or `code != 200`). Expect the form to keep every value and the button to work again. Tested in Task 6.
4. **Approve/Reject tapped twice quickly.** Expect exactly one request. Reject with an empty note is refused. Tested in Task 9.
5. **Day shared by two destination cities** (leave Surabaya and arrive in Malang on 16 Des). Expect it counted once, at the higher rate. Tested in Task 5.
6. **Rupiah typed with separators** ("1.575.000", "1575000", "Rp 450.000", blank). Expect them parsed to int, or treated as missing. Tested in Task 2.

---

### Task 1: Android tracking spike (gates phase 2; runs in parallel, throwaway)

**Files:** branch `spike/trip-tracking` only; never merged. Create `lib/spike/tracking_spike_view.dart` and add a debug-only entry to it. Make the Android manifest changes below.

This is a spike: no tests, no review. The deliverable is a filled-in result table in the spec.

- [ ] **Step 1:** Run `git switch -c spike/trip-tracking`.
- [ ] **Step 2:** Make the manifest changes:
  - add `ACCESS_BACKGROUND_LOCATION`, `FOREGROUND_SERVICE` and `FOREGROUND_SERVICE_LOCATION`
  - add the geolocator service `com.baseflow.geolocator.GeolocatorLocationService` with `android:foregroundServiceType="location"`
- [ ] **Step 3:** Build the spike screen (Start, Stop, live km, point count, gap list).
  - Stream from `Geolocator.getPositionStream(locationSettings: AndroidSettings(accuracy: LocationAccuracy.high, distanceFilter: 25, intervalDuration: Duration(seconds: 10), foregroundNotificationConfig: ForegroundNotificationConfig(notificationTitle: 'Perjalanan dinas berjalan', notificationText: 'Spike', enableWakeLock: true)))`.
  - Append each fix to a Hive box `spike_points` as `{seq, t, lat, lng, acc, speed, mock}`.
  - Km = sum of Haversine distances between fixes with `acc <= 50`.
  - A gap is a moving fix (speed > 2 m/s) more than 2 min after the previous one.
  - On launch, if the box has points without an end, resume the stream and record the gap.
  - Add an "Export" button that shares the points as CSV via the existing share util.
- [ ] **Step 4:** Ask Samsung to exempt the app from battery optimisation: open `Settings > Apps > MyRoyal > Battery > Unrestricted` from the screen with a button using `AppSettings`/intent, or tell the user how to get there.
- [ ] **Step 5:** The user drives at least 2 h on the SM-A336E with the screen locked. They swipe the app from recents mid-drive, reboot once, and reopen the app.
- [ ] **Step 6:** Record the results against the spec §4 pass criteria in a new spec subsection, "§4.1 Spike result":

  | Criterion | Result |
  |---|---|
  | No gap > 2 min while moving | |
  | GPS km within ±3 % of the odometer | |
  | Survives swipe from recents | |
  | Resumes after reboot when the app is reopened, with the gap flagged | |

  Pass → phase 2 uses geolocator. Fail on any of the first three → the Transistor licence decision (spec §5 "Still open").
- [ ] **Step 7:** Commit the spec change on the feature branch, by path. The spike branch stays unmerged.

---

### Task 2: Enums and formatting

**Files:**
- Create: `lib/app/modules/business_trip/domain/entities/trip_enums.dart`
- Create: `lib/app/modules/business_trip/presentation/utils/trip_format.dart`
- Test: `test/business_trip/trip_enums_test.dart`, `test/business_trip/trip_format_test.dart`

**Interfaces:**
- Produces:
  - `enum TripStatus { draft, submitted, approved, inProgress, completed, reportSubmitted, reportRejected, reportApproved, settled, rejected, cancelled, unknown }`
    - `static TripStatus fromApi(String? v)`; API values are SCREAMING_SNAKE from spec §6
    - `String get label`
    - `StatusTone get tone`
  - `enum StatusTone { neutral, warning, success, info, danger }`
  - `enum TripType { domestic, overseas, secondment }`
    - `fromApi`, `apiValue`, `label`
    - API values DOMESTIC / OVERSEAS / SECONDMENT; labels Dalam Negeri / Luar Negeri / Datasering
  - `enum AdvanceCategory { meal, pocket, toll, fuel }`
    - `apiValue`, `label`
    - API values MEAL / POCKET / TOLL / FUEL; labels Uang makan / Uang saku / Uang tol / Uang bensin
  - `enum OriginKind { home, office, other }`
    - `apiValue`, `label`
    - API values HOME / OFFICE / OTHER; labels Rumah / Kantor / Lokasi lain
  - Formatting functions:
    - `String formatRupiah(int v)`
    - `int? parseRupiah(String s)`
    - `String formatKm(int metres, {int decimals = 0})`
    - `String formatDuration(int seconds)` → `± 24 j 30 m`
    - `String formatUsd(int v)` → `USD 280`
    - `String formatDateRange(DateTime from, DateTime to)` → `15–17 Des 2026`, or `30 Des 2026 – 2 Jan 2027` across months

- [ ] **Step 1: Write the failing tests.**

```dart
test('status maps api values and unknown safely', () {
  expect(TripStatus.fromApi('IN_PROGRESS'), TripStatus.inProgress);
  expect(TripStatus.fromApi('REPORT_REJECTED').label, 'Laporan ditolak');
  expect(TripStatus.fromApi('SOMETHING_NEW'), TripStatus.unknown);
  expect(TripStatus.fromApi(null).label, '—');
  expect(TripStatus.unknown.tone, StatusTone.neutral);
  expect(TripStatus.submitted.tone, StatusTone.warning);
  expect(TripStatus.approved.tone, StatusTone.success);
  expect(TripStatus.rejected.tone, StatusTone.danger);
});
test('rupiah', () {
  expect(formatRupiah(1575000), 'Rp 1.575.000');
  expect(parseRupiah('1.575.000'), 1575000);
  expect(parseRupiah('Rp 450.000'), 450000);
  expect(parseRupiah('1575000'), 1575000);
  expect(parseRupiah(''), isNull);
  expect(parseRupiah('abc'), isNull);
});
test('km and duration', () {
  expect(formatKm(1710000), '1.710 km');
  expect(formatKm(786240, decimals: 1), '786,2 km');
  expect(formatDuration(88200), '± 24 j 30 m');
  expect(formatDateRange(DateTime(2026,12,15), DateTime(2026,12,17)), '15–17 Des 2026');
});
```

- [ ] **Step 2:** Run `flutter test test/business_trip/` and expect FAIL (files missing).
- [ ] **Step 3:** Implement both files. Use `NumberFormat.decimalPattern('id_ID')`. Use Indonesian short month names (Jan Feb Mar Apr Mei Jun Jul Agu Sep Okt Nov Des) in a const list, not `DateFormat('MMM', 'id')`, so the tests don't need locale init.
- [ ] **Step 4:** Run `flutter test test/business_trip/` and expect PASS.
- [ ] **Step 5:** Commit by path: `feat(business-trip): status enums and id formatting`.

---

### Task 3: Entities and JSON models

**Files:**
- Create in `lib/app/modules/business_trip/domain/entities/`:
  - `trip_form_data.dart`
  - `trip.dart`
  - `trip_request.dart`
  - `trip_summary.dart`
  - `trip_approval.dart`
- Create: `lib/app/modules/business_trip/data/models/trip_models.dart` (fromJson for all of them, plus `TripRequestModel.toJson`)
- Create: `test/business_trip/fixtures.dart` (the spec §11 JSON samples as Dart maps, reused by Tasks 4–9)
- Test: `test/business_trip/trip_models_test.dart`
- Modify: spec §11.3 and §11.7, to add the list-item and approval-item shapes below

**Interfaces (Equatable, immutable, all fields final):**
- `TripPlace { String label; String? city; String address; double lat; double lng; }`
- `TripOrigin { OriginKind kind; int? locationId; TripPlace place; }`
- `TripDestination { int order; TripPlace place; DateTime dateFrom; DateTime dateTo; String? region; }` (`region` = `ASIA` / `JAPAN_EUROPE_USA`, overseas only)
- `AdvanceLine { AdvanceCategory category; int? days; int? rate; int amount; }`
- `TransportOption { String code; String label; String? group; bool trackable; double? kmPerLitre; }` (`group == 'COMPANY'` for the car and motorcycle; the form shows them as one "Kendaraan dinas" chip with a Mobil/Motor sub-choice)
- `TripFormData`:
  - `employee` fields: name, grade, department, businessUnit, hasFuelAllowance, isOperational, `homeAddress: TripPlace?`
  - `AllowanceRates rates`: `{ int level; String levelLabel; int mealMajor, mealOther, pocket, lodgingCap; Map<String, int>? overseasUsd; String landClass, airClass; Set<String> majorCities; }` from `form_data.allowance` (spec §7.7, §11.1). City matching is case-insensitive.
  - `List<TripPlace> offices`, carrying `locationId` via `TripOffice extends TripPlace { int locationId; }`
  - `List<TripType> tripTypes`
  - `List<TransportOption> transports`
  - `List<PublicMode> publicModes`, where `PublicMode { String code; String label; String classKey; }` (`PLANE` / `TRAIN` / `BUS`, `classKey` `air` or `land`)
  - `double routeLimitFactor`
- `TripEstimate { int routeDistanceM, localDistanceM, estimateDistanceM, limitDistanceM, durationS; String polyline; }`
- `ApprovalStep { int step; String role; String name; String state; DateTime? at; String? note; }`
- `TripCan { bool edit, cancel, startDrive, finish, createReport; }`
- `Trip`:
  - identity and status: id, letterNumber?, status, tripType, transport (code)
  - route: origin, destinations, task, notes?
  - `localDistanceM`, `estimate: TripEstimate?`
  - `advanceLines`, `advanceTotal`, `advancePaid`
  - `approvals`, `hrAcknowledgedAt?`, `letterPdfUrl?`
  - `can`
  - `distanceM`
- `TripListItem`:
  - from JSON `{id, status, transport_label, route_label, date_from, date_to, distance_m}`
  - `route_label` is e.g. `"Kantor → Surabaya → Malang"`
- `TripPage { List<TripListItem> items; int page; bool hasMore; }`
- `TripSummary { int tripCount, distanceM, claimedAmount, waitingCount; String? activeTripId; }`
- `TripApproval`:
  - from JSON `{approval_id, kind, employee:{name, role, initials}, trip:{id, route_label, date_from, date_to, transport_label, trip_type_label, task}, advance_total, estimate:{estimate_distance_m, limit_distance_m}|null}`
  - fields `approvalId, kind, employeeName, employeeRole, initials, tripId, routeLabel, dateFrom, dateTo, transportLabel, tripTypeLabel, task, advanceTotal, estimateM?, limitM?`
- `TripRequest`:
  - fields: tripType, transport, transportMode?, transportOther?, origin, destinations, task, notes?, localDistanceM?, advance, submit
  - `TripRequestModel.fromEntity(r).toJson()` produces exactly the §11.3 body
  - Dates are `yyyy-MM-dd`.
- `EstimateRequest { TripPlace origin; List<TripPlace> destinations; String transport; int localDistanceM; }` → JSON `{origin:{lat,lng}, destinations:[{lat,lng}], round_trip:true, transport, local_distance_m}`

- [ ] **Step 1: Write the failing tests** (fixtures copy the spec §11 samples, expanding `…` into realistic values):

```dart
test('trip parses spec sample', () {
  final t = TripModel.fromJson(tripJson);
  expect(t.status, TripStatus.approved);
  expect(t.letterNumber, '014/PGA-ST/XII/2026');
  expect(t.destinations.first.dateTo, DateTime(2026,12,17));
  expect(t.estimate!.limitDistanceM, 1920000);
  expect(t.can.cancel, isTrue);
  expect(t.approvals.single.name, 'Rina Kartika');
});
test('trip tolerates missing optional blocks', () {
  final t = TripModel.fromJson({...tripJson, 'estimate': null, 'letter_number': null, 'approvals': null, 'status': 'NEW_THING'});
  expect(t.estimate, isNull);
  expect(t.approvals, isEmpty);
  expect(t.status, TripStatus.unknown);
});
test('request serialises to §11.3 body', () {
  expect(TripRequestModel.fromEntity(sampleRequest).toJson(), requestJson);
});
test('form data hides nothing itself but exposes fuel allowance', () {
  expect(TripFormDataModel.fromJson(formDataJson).hasFuelAllowance, isFalse);
});
```

- [ ] **Step 2:** Run `flutter test test/business_trip/trip_models_test.dart` and expect FAIL.
- [ ] **Step 3:** Implement the entities and models. Parse dates with `DateTime.parse(...).toLocal()` for timestamps and `DateTime.parse` for `yyyy-MM-dd`. A null list becomes `[]`. A missing bool becomes `false`.
- [ ] **Step 4:** Run the test again and expect PASS. Add the `TripListItem` and `TripApproval` JSON shapes to spec §11.3 and §11.7.
- [ ] **Step 5:** Commit by path: `feat(business-trip): entities and JSON models`.

---

### Task 4: Data sources, repository, use cases, binding

**Files:**
- Create: `lib/app/modules/business_trip/data/datasources/remote_data.dart`
  - `abstract class BusinessTripRemoteDataSources`
  - `BusinessTripRemoteDataSourcesImpl({required HttpService httpService})`
- Create: `lib/app/modules/business_trip/data/datasources/fake_data.dart` (`BusinessTripFakeDataSources implements BusinessTripRemoteDataSources`)
- Create: `lib/app/modules/business_trip/domain/repositories/business_trip_repository.dart`
- Create: `lib/app/modules/business_trip/data/repositories/business_trip_repository_impl.dart`
- Create: `lib/app/modules/business_trip/domain/usecases/*.dart`, one per method, named `<Method>Usecase` like `GetLeaveUsecase`
- Create: `lib/app/modules/business_trip/presentation/bindings/business_trip_binding.dart` (`BusinessTripBinding`, which registers the data source, repository and use cases; later tasks add their controllers to it)
- Test: `test/business_trip/business_trip_repository_test.dart`

**Interfaces:**
- Consumes: the Task 3 models.
- Produces `BusinessTripRepository`. Every method returns `Future<Either<Failure, T>>`:

  | Method | Returns | Endpoint |
  |---|---|---|
  | `getFormData()` | `TripFormData` | `GET myroyaltrip/form_data` |
  | `estimate(EstimateRequest r)` | `TripEstimate` | `POST myroyaltrip/estimate` |
  | `createTrip(TripRequest r)` | `Trip` | `POST myroyaltrip/trips` |
  | `updateTrip(String id, TripRequest r)` | `Trip` | `PUT myroyaltrip/trips/{id}` |
  | `cancelTrip(String id, String reason)` | `Trip` | `POST myroyaltrip/trips/{id}/cancel` |
  | `getTrips({required String month, String? status, int page = 1})` | `TripPage` | `GET myroyaltrip/trips?month=yyyy-MM&…` |
  | `getTrip(String id)` | `Trip` | `GET myroyaltrip/trips/{id}` |
  | `getSummary(String month)` | `TripSummary` | `GET myroyaltrip/summary?month=` |
  | `getApprovals({String kind = 'TRIP', int page = 1})` | `List<TripApproval>` | `GET myroyaltrip/approvals?kind=&status=PENDING&page=` |
  | `actOnApproval(String approvalId, String action, String? note)` | `Unit` | `POST myroyaltrip/approvals/{id}` |
  | `getApprovalCount()` | `int` | `GET myroyaltrip/approvals/count` → `data.count` |

  - Notes:
    - `submitTrip` is folded into `createTrip` / `updateTrip` through `submit: true`.
    - `actOnApproval` action is `APPROVE | REJECT`.
    - The remote source calls `httpService.request(endpoint:, method:, params:, withToken: true)` and returns `response['data']` parsed.
    - The repository maps `ApiException` → `ServerFailure()`, as `LeaveRepositoryImpl` does.
- The fake source holds in-memory state seeded from `test/business_trip/fixtures.dart`, copied into `fake_data.dart`:
  - `createTrip` with `submit: true` returns status SUBMITTED with a new id `T-01xx` and adds a pending `TripApproval` for it (`A-01xx`)
  - `actOnApproval('A-…','APPROVE')` flips that trip to APPROVED and sets `letter_number` and `letter_pdf_url` (use a public sample PDF URL)
  - each call has a 400 ms delay
- Binding selection: `const bool.fromEnvironment('BT_FAKE')` → the fake source, otherwise the real one.

- [ ] **Step 1: Write the failing tests** against the repository, using a hand-written `ThrowingRemote` and the fake:

```dart
test('api exception becomes ServerFailure', () async {
  final r = await BusinessTripRepositoryImpl(remoteData: ThrowingRemote()).getTrip('T-1');
  expect(r, const Left(ServerFailure()));
});
test('fake: submit then approve gives letter number', () async {
  final repo = BusinessTripRepositoryImpl(remoteData: BusinessTripFakeDataSources(delay: Duration.zero));
  final trip = (await repo.createTrip(sampleRequest)).getOrElse(() => throw 'x');
  expect(trip.status, TripStatus.submitted);
  final pending = (await repo.getApprovals()).getOrElse(() => []);
  await repo.actOnApproval(pending.firstWhere((a) => a.tripId == trip.id).approvalId, 'APPROVE', null);
  final after = (await repo.getTrip(trip.id)).getOrElse(() => throw 'x');
  expect(after.status, TripStatus.approved);
  expect(after.letterNumber, isNotNull);
});
```

- [ ] **Step 2:** Run `flutter test test/business_trip/business_trip_repository_test.dart` and expect FAIL.
- [ ] **Step 3:** Implement the data sources, repository, use cases and binding.
- [ ] **Step 4:** Run the test again and expect PASS.
- [ ] **Step 5:** Commit by path: `feat(business-trip): repository with remote and fake sources`.

---

### Task 5: Request form rules (`TripRequestForm`)

**Files:**
- Create: `lib/app/modules/business_trip/domain/trip_request_form.dart` (plain Dart, mutable state, no GetX)
- Test: `test/business_trip/trip_request_form_test.dart`

**Interfaces:**
- Consumes: `TripFormData`, `TripRequest`, `AdvanceLine`, the enums.
- Produces `TripRequestForm(TripFormData data, {required DateTime today})`.
  - Fields:
    - `tripType`
    - `transport` (String code: `COMPANY_CAR` / `COMPANY_MOTORCYCLE` / `PUBLIC` / `OTHER`)
    - `transportMode` (`String?`: `PLANE` / `TRAIN` / `BUS`, only sent when `transport == 'PUBLIC'`)
    - `transportOther` (`String?`, free text, only sent when `transport == 'OTHER'`)
    - `origin` (`TripOrigin?`; defaults to the first office)
    - `destinations` (`List<DestinationDraft>`, where `DestinationDraft { TripPlace? place; DateTime? dateFrom; DateTime? dateTo; String? region; }`, starting with one empty item)
    - `task`, `notes`, `localKm` (`int?`)
    - `advanceEnabled`, `lumps` (`Map<AdvanceCategory, int?>` for `toll` and `fuel` only; meal and pocket money are never typed)
  - Members:
    - `bool get canAddDestination` (fewer than 3)
    - `void addDestination()`, `void removeDestination(int i)` (never below 1)
    - `List<TransportOption> get selectableTransports`: when overseas, only `PUBLIC`; setting `tripType = overseas` forces `transport = 'PUBLIC'`
    - `bool get needsEstimate`: the transport is `trackable`
    - `bool get isCompanyVehicle`: the chosen option's `group == 'COMPANY'`; choosing the "Kendaraan dinas" chip sets `transport = 'COMPANY_CAR'` unless a company code is already chosen, and the Mobil/Motor control switches between `COMPANY_CAR` and `COMPANY_MOTORCYCLE`
    - `List<AdvanceCategory> get advanceCategories`: excludes `fuel` when `hasFuelAllowance`
    - `List<AllowanceDay> get allowanceDays`, where `AllowanceDay { DateTime date; String city; int mealRate; int pocketRate; }`:
      - one entry per calendar date across all destinations, inclusive
      - a date shared by two destinations counts once, at the higher meal rate
      - `mealRate` is `mealMajor` when the city is in `majorCities`, else `mealOther`
      - a destination in the origin's city gives 0 / 0 (spec §7.7, note 2)
      - overseas trips give `[]`
    - `int advanceAmount(AdvanceCategory c)`: meal = Σ `mealRate`, pocket = Σ `pocketRate`, toll and fuel = the lump or 0
    - `int get advanceTotal` (rupiah only)
    - `OverseasAllowance? get overseasAllowance` (`{ String region; int days; int usdPerDay; int usdTotal; }`):
      - null unless the trip is overseas and `rates.overseasUsd` is set
      - `region` is the first destination's region
    - `bool get overseasNotEntitled`: overseas and `rates.overseasUsd == null`
    - `String get travelClassLabel`: `rates.airClass` when `transportMode == 'PLANE'`, `rates.landClass` otherwise, shown when transport is `PUBLIC` and a mode is chosen
    - `Map<String, String> validate()`: an empty map means valid
    - `TripRequest toRequest({required bool submit})`
    - `EstimateRequest toEstimateRequest()`
    - `void loadFrom(Trip t)`, for editing
- Validation keys and messages (exact):

  | Key | Message | When |
  |---|---|---|
  | `origin` | `Pilih lokasi berangkat` | no origin |
  | `destination.$i.place` | `Pilih tujuan` | no place |
  | `destination.$i.dates` | `Isi tanggal berangkat dan pulang` | a date is missing |
  | `destination.$i.dates` | `Tanggal pulang tidak boleh sebelum tanggal berangkat` | return before departure |
  | `destination.$i.past` | `Tanggal berangkat sudah lewat` | `dateFrom` before `today` |
  | `destination.$i.order` | `Tujuan harus berurutan sesuai tanggal` | `dateFrom` before the previous destination's `dateFrom` |
  | `transportMode` | `Pilih jenis kendaraan umum` | `transport == 'PUBLIC'` and `transportMode` is null |
  | `transportOther` | `Isi jenis kendaraan` | `transport == 'OTHER'` and `transportOther` blank after trim |
  | `task` | `Tugas wajib diisi` | blank after trim |
  | `advance` | `Isi minimal satu uang muka` | `advanceEnabled` and `advanceTotal == 0` |

  - `toRequest` drops advance lines whose amount is 0 and never includes `fuel` when `hasFuelAllowance`. It sends `MEAL` / `POCKET` as `{days}` only, with `rate` and `amount` null, because the backend fills them from the table. It converts `localKm` to metres.
  - Region validation: `destination.$i.region` → `Pilih wilayah` when overseas and region missing.

- [ ] **Step 1: Write the failing tests:**

```dart
final today = DateTime(2026,12,14);
TripRequestForm f() => TripRequestForm(formData(), today: today);

test('max three destinations', () { final x = f()..addDestination()..addDestination();
  expect(x.destinations.length, 3); expect(x.canAddDestination, isFalse); });
test('overseas forces PUBLIC and no estimate', () { final x = f()..tripType = TripType.overseas;
  expect(x.transport, 'PUBLIC'); expect(x.needsEstimate, isFalse);
  expect(x.selectableTransports.map((t) => t.code), ['PUBLIC']); });
test('Lainnya needs a vehicle name', () { final x = f()..transport = 'OTHER';
  expect(x.validate()['transportOther'], 'Isi jenis kendaraan'); });
test('fuel advance hidden with allowance', () {
  final x = TripRequestForm(formData(hasFuelAllowance: true), today: today);
  expect(x.advanceCategories, isNot(contains(AdvanceCategory.fuel))); });
test('advance amount and total', () { final x = f()..advanceEnabled = true;
  // level 2 (Staf): meal 50.000 major / 40.000 other, pocket 30.000
  x.destinations[0] = DestinationDraft(place: surabaya, dateFrom: DateTime(2026,12,15), dateTo: DateTime(2026,12,16));
  x.addDestination(); x.destinations[1] = DestinationDraft(place: malang, dateFrom: DateTime(2026,12,16), dateTo: DateTime(2026,12,17));
  expect(x.allowanceDays.map((d) => d.mealRate), [50000, 50000, 40000]);
  expect(x.advanceAmount(AdvanceCategory.meal), 140000);
  expect(x.advanceAmount(AdvanceCategory.pocket), 90000);
  x.lumps[AdvanceCategory.toll] = 450000;
  expect(x.advanceTotal, 680000); });
test('same-city destination gives no meal or pocket', () { final x = f()..advanceEnabled = true; // origin Jakarta office
  x.destinations[0] = DestinationDraft(place: jakartaBranch, dateFrom: DateTime(2026,12,15), dateTo: DateTime(2026,12,15));
  expect(x.advanceAmount(AdvanceCategory.meal), 0); expect(x.advanceAmount(AdvanceCategory.pocket), 0); });
test('overseas: USD for level 4, none for level 2', () {
  final hi = TripRequestForm(formData(level: 4), today: today)..tripType = TripType.overseas;
  hi.destinations[0] = DestinationDraft(place: tokyo, region: 'JAPAN_EUROPE_USA', dateFrom: DateTime(2026,12,15), dateTo: DateTime(2026,12,18));
  expect(hi.overseasAllowance!.usdTotal, 280); expect(hi.advanceAmount(AdvanceCategory.meal), 0);
  final lo = TripRequestForm(formData(level: 2), today: today)..tripType = TripType.overseas;
  expect(lo.overseasNotEntitled, isTrue); expect(lo.overseasAllowance, isNull); });
test('date rules', () { final x = validForm(f());
  x.destinations[0] = DestinationDraft(place: surabaya, dateFrom: DateTime(2026,12,16), dateTo: DateTime(2026,12,15));
  expect(x.validate()['destination.0.dates'], 'Tanggal pulang tidak boleh sebelum tanggal berangkat');
  x.destinations[0] = DestinationDraft(place: surabaya, dateFrom: DateTime(2026,12,13), dateTo: DateTime(2026,12,15));
  expect(x.validate()['destination.0.past'], 'Tanggal berangkat sudah lewat');
  x.destinations[0] = DestinationDraft(place: surabaya, dateFrom: DateTime(2026,12,16), dateTo: DateTime(2026,12,16));
  x.addDestination(); x.destinations[1] = DestinationDraft(place: malang, dateFrom: DateTime(2026,12,15), dateTo: DateTime(2026,12,17));
  expect(x.validate()['destination.1.order'], 'Tujuan harus berurutan sesuai tanggal'); });
test('task required', () { final x = validForm(f())..task = '  ';
  expect(x.validate(), containsPair('task', 'Tugas wajib diisi')); });
test('toRequest matches §11.3 body for the sample', () {
  expect(TripRequestModel.fromEntity(sampleForm(f()).toRequest(submit: true)).toJson(), requestJson); });
```

- [ ] **Step 2:** Run `flutter test test/business_trip/trip_request_form_test.dart` and expect FAIL.
- [ ] **Step 3:** Implement `TripRequestForm`.
- [ ] **Step 4:** Run the test again and expect PASS.
- [ ] **Step 5:** Commit by path: `feat(business-trip): request form rules`.

---

### Task 6: Request form and route preview screens (Figma 02, 03)

**Files:**
- Create: `presentation/controllers/trip_request_controller.dart` (`TripRequestController`)
- Create: `presentation/views/trip_request_view.dart`
- Create: `presentation/views/trip_route_preview_view.dart`
- Create: `presentation/views/components/` holding:
  - `place_picker_sheet.dart`: map with a centre pin, "Gunakan lokasi ini", reverse-geocodes to `TripPlace`, label and city editable
  - `destination_tile.dart`
  - `advance_section.dart`
  - `segmented_choice.dart`
- Modify:
  - `lib/app/routes/app_routes.dart`, `app_pages.dart`: add `BUSINESS_TRIP_FORM = '/business-trip/form'` and `BUSINESS_TRIP_PREVIEW = '/business-trip/preview'`, both with `BusinessTripBinding`
  - `pubspec.yaml`: add `geocoding: ^3.0.0` (dependency hunk only; see Global Constraints)
- Test: `test/business_trip/trip_request_view_test.dart`

**Interfaces:**
- Consumes: `TripRequestForm`, `GetFormDataUsecase`, `EstimateUsecase`, `CreateTripUsecase`, `UpdateTripUsecase`.
- Produces `TripRequestController`:
  - fields:
    - `Rx<TripRequestForm?> form`
    - `RxMap<String, String> errors`
    - `RxBool submitting`
    - `Rx<TripEstimate?> estimate`
  - methods:
    - `onContinue()`: validate; if valid and `needsEstimate`, fetch the estimate and go to preview, else submit
    - `submit()`
  - route arguments: `{'trip_id': String?}` for editing
  - on successful submit: `Get.offNamed(Routes.BUSINESS_TRIP_DETAIL, arguments: {'trip_id': id})`
  - on failure: keep `form`, set `submitting=false`, show the failure (the HttpService pop-up already shows the server message)

The screens follow Figma 02 and 03 exactly:
- Form: employee strip; Jenis perjalanan segmented control; Berangkat dari (3-way); destination rail with "Tambah tujuan (maks. 3)"; Kendaraan grid; Tugas; local km with its helper text; Uang muka card with switch, per-category rows and total. No urgent option.
- Errors show under their fields.
- Bottom button: "Lihat Rute & Estimasi" when `needsEstimate`, otherwise "Ajukan ke Atasan".
- Preview: a map with the decoded polyline (decode Google's encoded polyline in `trip_format.dart`, `List<LatLng> decodePolyline(String)`, with its own test); Rute pulang-pergi, Perjalanan lokal, Waktu tempuh, Total estimasi, Batas wajar rute (+20%); Uang muka diminta; "Ajukan ke Atasan".

- [ ] **Step 1: Write the failing widget tests.** Pump `TripRequestView` with a controller over the fake repository (`delay: Duration.zero`), wrapped in `ScreenUtilInit(designSize: Size(375, 812))`, as the attendance widget tests do.

```dart
testWidgets('add-destination link disappears at three', (t) async { … tap 'Tambah tujuan (maks. 3)' twice …
  expect(find.text('Tambah tujuan (maks. 3)'), findsNothing); });
testWidgets('meal row is computed, not an input', (t) async { … toggle Uang muka …
  expect(find.text('2 hari × Rp 50.000 · 1 hari × Rp 40.000'), findsOneWidget); expect(find.widgetWithText(TextField, 'Uang makan'), findsNothing); });
testWidgets('fuel row absent with allowance', (t) async { … formData(hasFuelAllowance: true), toggle Uang muka …
  expect(find.text('Uang bensin'), findsNothing); expect(find.text('Uang makan'), findsOneWidget); });
testWidgets('submit failure keeps values and re-enables button', (t) async { … failing repo, fill Tugas 'Survei', tap Ajukan …
  expect(find.text('Survei'), findsOneWidget); expect(controller.submitting.value, isFalse); });
test('decodePolyline', () { expect(decodePolyline('_p~iF~ps|U_ulLnnqC_mqNvxq`@').length, 3); });
```

- [ ] **Step 2:** Run `flutter test test/business_trip/trip_request_view_test.dart` and expect FAIL.
- [ ] **Step 3:** Implement the controller, views, components and routes. Add `geocoding`, then run `flutter pub get`.
- [ ] **Step 4:** Run `flutter test test/business_trip/` and expect PASS. Then run `flutter run --dart-define=BT_FAKE=true` on the emulator, open `/business-trip/form`, and compare against the Figma 02 and 03 screenshots.
- [ ] **Step 5:** Commit by path, including the staged pubspec dependency hunk: `feat(business-trip): request form and route preview`.

---

### Task 7: Trip detail (phase 1 parts) and Surat Tugas PDF viewer (Figma 04, 12)

**Files:**
- Create: `presentation/controllers/trip_detail_controller.dart`
- Create: `presentation/views/trip_detail_view.dart`
- Create: `presentation/views/trip_pdf_view.dart`
- Create: `presentation/views/components/trip_status_label.dart` (dot + text from `StatusTone`, colours green / red / gold from `colors.dart`)
- Modify: routes, adding `BUSINESS_TRIP_DETAIL = '/business-trip/detail'` and `BUSINESS_TRIP_PDF = '/business-trip/pdf'`
- Test: `test/business_trip/trip_detail_view_test.dart`

**Interfaces:**
- Consumes: `GetTripUsecase`, `CancelTripUsecase`; route args `{'trip_id': String}`.
- Produces:
  - `TripDetailController { Rx<Trip?> trip; RxBool loading; Future<void> load(); Future<void> cancel(String reason); }`
  - `TripStatusLabel(TripStatus status)`, reused by Tasks 8 and 9

Detail content (Figma 04 without drives and visits):
- Header card:
  - "No. Surat Tugas" with `letterNumber`, or "Menunggu nomor dari HR" when null
  - "Lihat PDF" only when `letterPdfUrl != null`
  - date range and transport
  - approval steps (icon by state, name, role, time)
  - HRD & PGA "Diketahui" row when `hrAcknowledgedAt` is set
- Route list: origin plus destinations with dates.
- Task and notes.
- Uang muka lines and total, plus "Sudah dibayar" when `advancePaid`.
- Bottom actions driven only by `trip.can`:
  - "Ubah" (`can.edit`) → form with `trip_id`
  - "Batalkan Perjalanan" (`can.cancel`) → dialog with a required reason
- Pull to refresh.
- The PDF screen opens `const PDF().cachedFromUrl(url)` under the navy app bar "Surat Tugas Dinas", with an "Unduh PDF" button using the existing download util.

- [ ] **Step 1: Write the failing widget tests:**

```dart
testWidgets('no letter yet', … trip with letter_number null → expect(find.text('Menunggu nomor dari HR'), findsOneWidget); expect(find.text('Lihat PDF'), findsNothing));
testWidgets('actions follow can', … can.edit=false, can.cancel=true → expect(find.text('Ubah'), findsNothing); expect(find.text('Batalkan Perjalanan'), findsOneWidget));
testWidgets('cancel needs reason', … tap Batalkan, confirm with empty field → fake repo cancel call count stays 0);
```

- [ ] **Step 2:** Run `flutter test test/business_trip/trip_detail_view_test.dart` and expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run the test again and expect PASS. Do a visual check against Figma 04 and 12 with `BT_FAKE`.
- [ ] **Step 5:** Commit by path: `feat(business-trip): trip detail and Surat Tugas PDF`.

---

### Task 8: Dashboard and Home entry (Figma 01)

**Files:**
- Create: `presentation/controllers/business_trip_controller.dart`
- Create: `presentation/views/business_trip_view.dart`
- Modify: routes, adding `BUSINESS_TRIP = '/business-trip'`
- Modify: `lib/app/modules/home/presentation/views/components/home_menu.dart`, adding a tile "Perjalanan Dinas" like the existing tiles; the icon is `Icons.directions_car_rounded` in the existing tile style
- Test: `test/business_trip/business_trip_view_test.dart`

**Interfaces:**
- Consumes: `GetSummaryUsecase`, `GetTripsUsecase`, `TripStatusLabel`, `formatKm`, `formatRupiah`.
- Produces `BusinessTripController`:
  - fields: `Rx<DateTime> month`, `Rx<TripSummary?> summary`, `RxList<TripListItem> items`, `RxBool hasMore`
  - methods: `changeMonth(DateTime m)`, `loadMore()`, `refresh()`

Content:
- Month picker ("Desember 2026").
- Summary figures: trips, km, "Menunggu" count.
- "Riwayat" list: date block, `route_label`, transport, km and status label; tapping opens the detail.
- An empty state "Belum ada perjalanan dinas bulan ini".
- Bottom button "Ajukan Perjalanan Dinas".
- Paging loads the next page on scroll end while `hasMore`.
- The active-trip card is phase 2 and is not built here.

- [ ] **Step 1: Write the failing widget tests:**

```dart
testWidgets('empty month shows empty state', … fake with no items → find.text('Belum ada perjalanan dinas bulan ini'));
testWidgets('list renders route and status', … → find.text('Kantor → Surabaya → Malang'), find.text('Diajukan'));
```

- [ ] **Step 2:** Run `flutter test test/business_trip/business_trip_view_test.dart` and expect FAIL.
- [ ] **Step 3:** Implement, including the Home tile.
- [ ] **Step 4:** Run `flutter test` (the whole suite, so the attendance and ocr tests still pass) and expect PASS. Do a visual check against Figma 01.
- [ ] **Step 5:** Commit by path: `feat(business-trip): dashboard and home entry`.

---

### Task 9: Approval screen tabs (Figma 07)

**Files:**
- Modify: `lib/app/modules/approval/presentation/views/approval_view.dart`
  - wrap it in `DefaultTabController(length: 2, initialIndex: args['tab'] == 'trip' ? 1 : 0)`
  - tab bar labels "Cuti & Izin" and "Perjalanan Dinas"; the latter has a count badge from `getApprovalCount`
  - tab 0 is the current search plus `AllApprovalRequestView`, moved as-is
- Create: `lib/app/modules/approval/presentation/controllers/trip_approval_controller.dart`
- Create: `lib/app/modules/approval/presentation/views/components/trip_approval_tab.dart`
- Create: `lib/app/modules/approval/presentation/views/components/trip_approval_card.dart`
- Modify: `approval_binding.dart`, registering the business-trip data source, repository and use cases (same selection as `BusinessTripBinding`) and `TripApprovalController`
- Test: `test/business_trip/trip_approval_test.dart`

**Interfaces:**
- Consumes: `GetApprovalsUsecase`, `ActOnApprovalUsecase`, `GetApprovalCountUsecase`, `formatRupiah`, `formatKm`.
- Produces `TripApprovalController`:
  - fields: `RxList<TripApproval> items`, `RxInt count`, `RxSet<String> busy`
  - `Future<void> approve(String approvalId)`
  - `Future<void> reject(String approvalId, String note)`
  - A call is ignored while that id is in `busy`. Reject with a blank note is a no-op returning `false`. On success the item is removed and `count` is decremented.

Card (Figma 07):
- avatar initials, name and role
- status label "Diajukan"
- route and dates · transport · trip type
- grey key-value block: Tugas, Estimasi · batas wajar (only when estimate is present), Uang muka
- Tolak (red outline) and Setujui (primary)

Reject opens a bottom sheet with a required note: "Alasan penolakan".

- [ ] **Step 1: Write the failing tests:**

```dart
test('double approve sends one request', () async { final c = controllerWith(countingRepo);
  await Future.wait([c.approve('A-1'), c.approve('A-1')]); expect(countingRepo.actCalls, 1); });
test('reject needs note', () async { expect(await c.reject('A-1', '  '), isFalse); expect(countingRepo.actCalls, 0); });
testWidgets('leave tab unchanged and first', … pump ApprovalView with existing ApprovalController fakes →
  expect(find.text('Cuti & Izin'), findsOneWidget); expect(find.byType(AllApprovalRequestView), findsOneWidget));
testWidgets('trip tab shows request card', … tap 'Perjalanan Dinas' → find.text('Kantor → Bandung → Cirebon'));
```

- [ ] **Step 2:** Run `flutter test test/business_trip/trip_approval_test.dart` and expect FAIL.
- [ ] **Step 3:** Implement. Keep the `ApprovalController` code untouched.
- [ ] **Step 4:** Run `flutter test` and expect all PASS. Check by hand that the leave approval still approves with a real account on dev, or with the existing flow if that isn't possible.
- [ ] **Step 5:** Commit by path: `feat(approval): Perjalanan Dinas tab`.

---

### Task 10: Departure reminders

**Files:**
- Create: `lib/app/modules/business_trip/domain/trip_reminders.dart` (pure)
- Create: `lib/base/services/trip_reminder_service.dart` (flutter_local_notifications `zonedSchedule`)
- Modify:
  - `pubspec.yaml`: add `timezone: ^0.10.0`, the same constraint flutter_local_notifications 19 uses (dependency hunk only)
  - `TripDetailController.load` and `BusinessTripController.refresh`: call `TripReminderService.sync(trip)` / `syncAll(items)`
- Test: `test/business_trip/trip_reminders_test.dart`

**Interfaces:**
- `class PlannedReminder { int id; DateTime at; String title; String body; }`
- `List<PlannedReminder> remindersFor({required String tripId, required TripStatus status, required DateTime departure, required String city, required DateTime now})`
  - Only for `submitted` or `approved`; any other status → `[]`.
  - Reminder 1 at departure − 1 day, 17:00. Title `Besok berangkat dinas`; body `Perjalanan ke $city besok. Pastikan uang muka dan dokumen sudah siap.`
  - Reminder 2 on the departure day at 07:00. Title `Hari ini berangkat dinas`; body `Perjalanan ke $city hari ini. Tekan Mulai Perjalanan saat berangkat.`
  - Times not after `now` are dropped.
  - `id = (tripId.hashCode & 0x7ffffff) * 10 + k`, with k = 1 or 2.
- `TripReminderService`:
  - `Future<void> sync({...same args})` cancels both ids, then schedules what `remindersFor` returns
  - schedule with `tz.TZDateTime.from(at, tz.UTC)`, `AndroidScheduleMode.inexactAllowWhileIdle`, and channel `business_trip` / "Perjalanan Dinas"
  - the tap payload is `/business-trip/detail?trip_id=$tripId`
- `syncAll(List<TripListItem>)` uses `item.dateFrom` and the first city of `route_label`.

- [ ] **Step 1: Write the failing tests:**

```dart
test('two reminders for approved trip', () {
  final r = remindersFor(tripId: 'T-1', status: TripStatus.approved, departure: DateTime(2026,12,15), city: 'Surabaya', now: DateTime(2026,12,13,9));
  expect(r.map((e) => e.at), [DateTime(2026,12,14,17), DateTime(2026,12,15,7)]);
  expect(r.last.body, 'Perjalanan ke Surabaya hari ini. Tekan Mulai Perjalanan saat berangkat.'); });
test('past times dropped', () { expect(remindersFor(..., now: DateTime(2026,12,14,18)).length, 1); });
test('cancelled trip has none', () { expect(remindersFor(..., status: TripStatus.cancelled), isEmpty); });
```

- [ ] **Step 2:** Run `flutter test test/business_trip/trip_reminders_test.dart` and expect FAIL.
- [ ] **Step 3:** Implement. Call `tz.initializeTimeZones()` once in the service init.
- [ ] **Step 4:** Run `flutter test` and expect PASS. On the emulator, set a trip departing tomorrow with the clock moved to 16:59 and confirm the notification appears.
- [ ] **Step 5:** Commit by path, including the pubspec dependency hunk: `feat(business-trip): departure reminders`.

---

### Task 11: Push and notification-tap routing

**Files:**
- Modify: `lib/base/initialization/firebase_messaging_callbacks.dart`
- Create: `lib/app/modules/business_trip/presentation/utils/trip_push_route.dart`
- Test: `test/business_trip/trip_push_route_test.dart`

**Interfaces:**
- `TripRouteTarget? tripRouteFor(Map<String, dynamic> data)`, where `TripRouteTarget { String route; Map<String, dynamic> arguments; }`. It reads both FCM data maps and the local payload string, through `tripRouteFromPayload(String payload)`:
  - `{route: '/business-trip/detail', trip_id: 'T-1'}` → `(Routes.BUSINESS_TRIP_DETAIL, {'trip_id': 'T-1'})`
  - `{route: '/approval', type: 'APPROVAL_REQUEST'}` → `(Routes.APPROVAL, {'tab': 'trip'})`
  - anything else → `null`, so the existing switch runs unchanged
  - the payload `'/business-trip/detail?trip_id=T-1'` gives the same result as the first map
- When an FCM message's route starts with `/business-trip`, the foreground local-notification payload is built as `'${data['route']}?trip_id=${data['trip_id']}'`. Every other message keeps its payload as today.
- Both tap handlers call `tripRouteFor` / `tripRouteFromPayload` first. When the result is not null, they call `Get.offNamedUntil(target.route, ModalRoute.withName(Routes.BOTTOMNAVBAR), arguments: target.arguments)`.

- [ ] **Step 1: Write the failing tests** for the four mappings above.
- [ ] **Step 2:** Run `flutter test test/business_trip/trip_push_route_test.dart` and expect FAIL.
- [ ] **Step 3:** Implement. Make minimal edits in `firebase_messaging_callbacks.dart`, placed before the existing `switch`.
- [ ] **Step 4:** Run `flutter test` and expect all PASS.
- [ ] **Step 5:** Commit by path: `feat(business-trip): push routing to trip detail and approval tab`.

---

### Task 12: Phase 1 check

- [ ] **Step 1:** Run `flutter analyze lib/app/modules/business_trip lib/app/modules/approval lib/base/services/trip_reminder_service.dart` and expect no errors or warnings in the new code.
- [ ] **Step 2:** Run `flutter test` and expect everything to pass.
- [ ] **Step 3:** With `BT_FAKE=true` on the Android emulator, walk the whole flow:
  1. Home tile, then request with 2 destinations and an advance
  2. Preview, then submit
  3. Approval tab: approve
  4. Detail shows the letter number, and the PDF opens
  5. Cancel a second trip
- [ ] **Step 4:** List what fake mode cannot cover, for the backend sign-off: real `code != 200` messages, quota errors and overlapping-date errors.
