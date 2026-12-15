# Business Trip Maps Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the drawn map placeholder on screens 03 (Rute & Estimasi), 05 (Active drive) and 06 (Ringkasan Perjalanan) with a real map: Google Maps on phones with Google Play, Google 2D map tiles in `flutter_map` on phones without, and a plain fallback when neither loads.

**Architecture:** One `TripMap` widget takes route geometry (planned path, driven path, current position, camera mode) and picks a renderer once via `MapRendererResolver`. Geometry lives in the domain as `GeoPoint` lists so the dummy repository now, and the remote repository later, feed the same widget. The tile renderer gets its session token through `BusinessTripRepository.getMapTileSession()` and a small cache.

**Tech Stack:** Flutter 3.35.1 (run via `.fvm/flutter_sdk/bin/flutter`), GetX, `google_maps_flutter` ^2.5.0, `flutter_map` ^7.0.2 + `latlong2`, `google_api_availability`, `dio`, `package_info_plus`.

**Spec:** `docs/superpowers/specs/2026-12-14-business-trip-design.md` — §8.3, §8.5, §7.2 and §15 (maps and team handoff).

**Out of scope (separate plans):** the real GPS tracker, point buffer and foreground service (§8.2, gated by the SM-A336E spike) and the remote repository (§11, gated by the API sign-off with the Laravel team). This plan keeps `BusinessTripDummyRepository` as the data source and keeps the simulated drive in `ActiveDriveController`.

## Global Constraints

- UI copy in Bahasa Indonesia, no emoji; app tokens from `lib/base/design/styles.dart` and `bt_widgets.dart`.
- Fallback copy is exactly `Peta tidak dapat dimuat`; straight-line estimate note is exactly `Estimasi kasar, rute tidak tersedia`.
- The map is never required: every number and button on 03/05/06 stays usable when the map fails (§15.1).
- No Google server key in the app. The app key comes from `--dart-define=MAPS_API_KEY=…` for the tile renderer; Android's `AndroidManifest.xml` keeps its existing key for the SDK renderer.
- Tile requests send `X-Android-Package` (from `package_info_plus`, so `com.myroyal` and `com.myroyal.dev` both work) and `X-Android-Cert` (from `--dart-define=MAPS_ANDROID_CERT=<SHA-1, no colons, uppercase>`).
- Tile URL: `https://tile.googleapis.com/v1/2dtiles/{z}/{x}/{y}?session=<token>&key=<MAPS_API_KEY>`.
- Planned route dashed, driven route solid (§8.3, §8.5); navy driven line and start (green) / end (red) dots as in Figma group 52:1340.
- Polylines are simplified with Douglas–Peucker at 5 m before drawing (§15.3).
- Tests live under `test/business_trip/`; fakes are hand-written (no mocking package), like `test/attendance/attendance_test_fakes.dart`.

## Review Focus

1. **Empty or one-point geometry** (a `STRAIGHT_LINE` estimate with no path, a drive that just started): the map frames the origin and destination points, or that single point at zoom 14 — never a crash or a zoomed-out world. Pinned in Task 1 (`boundsOf`) and Task 4.
2. **Tile session expires while the screen is open** (403 on tiles): the cache is invalidated and refetched once; a second failure shows the fallback. Pinned in Task 3 and Task 4.
3. **User pans during a drive**: following stops and a re-centre button appears; tapping it resumes following. Pinned in Task 6.
4. **Very long trips** (1,700+ km, 20,000+ points): drawing uses the simplified path. Pinned in Task 1 (`simplifyPath` reduces a 20,000-point straight line to 2 points).
5. **Missing build configuration** (`MAPS_API_KEY` empty on a phone without Google Play): the fallback shows, with no exception. Pinned in Task 4.

---

## File Structure

| File | Responsibility |
|---|---|
| `lib/app/modules/business_trip/domain/geo/geo.dart` (create) | `GeoPoint`, `GeoBounds`, `boundsOf`, `distanceM`, `simplifyPath`, `decodePolyline` — pure Dart |
| `lib/app/modules/business_trip/domain/entities/business_trip_entities.dart` (modify) | Geometry fields on `Place`, `RouteEstimate`, `Drive`; `EstimateSource`; `MapTileSession` |
| `lib/app/modules/business_trip/domain/repositories/business_trip_repository.dart` (modify) | `getMapTileSession()` |
| `lib/app/modules/business_trip/data/repositories/business_trip_dummy_repository.dart` (modify) | City coordinates, generated paths, session from dart-define |
| `lib/app/modules/business_trip/presentation/map/map_config.dart` (create) | dart-define values, tile URL, request headers |
| `lib/app/modules/business_trip/presentation/map/map_renderer.dart` (create) | `MapRenderer`, `MapRendererResolver` |
| `lib/app/modules/business_trip/presentation/map/map_tile_session_cache.dart` (create) | Token caching, refresh, single-flight |
| `lib/app/modules/business_trip/presentation/map/trip_map.dart` (create) | `TripMap`, `TripMapMode`, fallback, renderer switch |
| `lib/app/modules/business_trip/presentation/map/trip_map_google.dart` (create) | `GoogleMap` renderer |
| `lib/app/modules/business_trip/presentation/map/trip_map_tiles.dart` (create) | `flutter_map` + Google tiles renderer + attribution |
| `presentation/views/route_preview_view.dart`, `active_drive_view.dart`, `trip_summary_view.dart` (modify) | Use `TripMap` |
| `presentation/controllers/trip_request_controller.dart`, `active_drive_controller.dart` (modify) | Estimate reuse; driven path, follow mode |
| `presentation/bindings/business_trip_binding.dart` (modify) | Register resolver and session cache |
| `presentation/widgets/bt_widgets.dart` (modify) | Remove `BtMap` / `_MapPainter` once unused |
| `ios/Runner/AppDelegate.swift`, `ios/Runner/Info.plist` (modify) | Google Maps key on iOS |

---

### Task 1: Geo primitives

**Files:**
- Create: `lib/app/modules/business_trip/domain/geo/geo.dart`
- Test: `test/business_trip/geo_test.dart`

**Interfaces:**
- Produces:
  - `class GeoPoint { const GeoPoint(this.lat, this.lng); final double lat; final double lng; }` with `==`/`hashCode`
  - `class GeoBounds { const GeoBounds(this.southWest, this.northEast); final GeoPoint southWest, northEast; bool get isPoint; }`
  - `GeoBounds? boundsOf(Iterable<GeoPoint> points)` — null when empty
  - `double distanceM(GeoPoint a, GeoPoint b)` — haversine, earth radius 6,371,000 m
  - `List<GeoPoint> simplifyPath(List<GeoPoint> path, {double toleranceM = 5})` — Douglas–Peucker, keeps first and last
  - `List<GeoPoint> decodePolyline(String encoded)` — Google encoded polyline, precision 1e5

- [ ] **Step 1: Write the failing tests**

```dart
test('decodePolyline decodes Google reference string', () {
  expect(decodePolyline('_p~iF~ps|U_ulLnnqC_mqNvxq`@'), const [
    GeoPoint(38.5, -120.2), GeoPoint(40.7, -120.95), GeoPoint(43.252, -126.453),
  ]);
});
test('decodePolyline of empty string is empty', () => expect(decodePolyline(''), isEmpty));
test('distanceM Jakarta–Surabaya is about 663 km', () {
  expect(distanceM(const GeoPoint(-6.2, 106.8167), const GeoPoint(-7.2575, 112.7521)) / 1000, closeTo(663, 5));
});
test('simplifyPath collapses 20,000 collinear points to 2', () {
  final path = List.generate(20000, (i) => GeoPoint(-6.2 + i * 1e-5, 106.8));
  expect(simplifyPath(path), [path.first, path.last]);
});
test('simplifyPath keeps a corner larger than tolerance', () {
  final path = const [GeoPoint(0, 0), GeoPoint(0, 0.001), GeoPoint(0.001, 0.001)];
  expect(simplifyPath(path), path);
});
test('simplifyPath of 0, 1, 2 points returns input', () { /* each length */ });
test('boundsOf empty is null, one point isPoint, many spans extremes', () {
  expect(boundsOf(const []), isNull);
  expect(boundsOf(const [GeoPoint(1, 2)])!.isPoint, isTrue);
  final b = boundsOf(const [GeoPoint(-7, 112), GeoPoint(-6, 106)])!;
  expect(b.southWest, const GeoPoint(-7, 106));
  expect(b.northEast, const GeoPoint(-6, 112));
});
```

- [ ] **Step 2: Run to verify failure**

Run: `.fvm/flutter_sdk/bin/flutter test test/business_trip/geo_test.dart`
Expected: FAIL, `geo.dart` not found.

- [ ] **Step 3: Implement `geo.dart`**

Douglas–Peucker uses perpendicular distance in metres on an equirectangular projection around the segment's start point (accurate enough at 5 m tolerance); iterative with an explicit stack so 20,000 points don't recurse deeply.

- [ ] **Step 4: Run tests — expected PASS**

- [ ] **Step 5: Commit** — `feat(business-trip): geo primitives for trip maps`

---

### Task 2: Geometry in the domain and dummy data

**Files:**
- Modify: `lib/app/modules/business_trip/domain/entities/business_trip_entities.dart`
- Modify: `lib/app/modules/business_trip/domain/repositories/business_trip_repository.dart`
- Modify: `lib/app/modules/business_trip/data/repositories/business_trip_dummy_repository.dart`
- Test: `test/business_trip/dummy_repository_geo_test.dart`

**Interfaces:**
- Consumes: `GeoPoint`, `distanceM` (Task 1)
- Produces:
  - `Place.point` — `GeoPoint?`, optional constructor param (default null)
  - `enum EstimateSource { routesApi, straightLine }`
  - `RouteEstimate.path` — `List<GeoPoint>`, default `const []`; `RouteEstimate.source` — `EstimateSource`, default `EstimateSource.routesApi`
  - `Drive.path` — `List<GeoPoint>`, default `const []`
  - `Trip.plannedPath` getter → `estimate?.path ?? const []`; `Trip.drivenPaths` getter → `drives.where((d) => d.path.isNotEmpty).map((d) => d.path).toList()`
  - `class MapTileSession { const MapTileSession({required this.token, required this.expiry}); final String token; final DateTime expiry; }`
  - `BusinessTripRepository.getMapTileSession()` → `Future<MapTileSession>`

- [ ] **Step 1: Write the failing tests**

```dart
test('every dummy place has a point', () async {
  final form = await repo.getFormData();
  expect(form.employee.home.point, isNotNull);
  expect(form.employee.office.point, isNotNull);
});
test('estimate path starts and ends at the origin (round trip)', () async {
  final e = await repo.estimate(origin: office, destinations: [surabaya, malang], localKm: 40);
  expect(e.path.length, greaterThan(50));
  expect(distanceM(e.path.first, office.point!), lessThan(50));
  expect(distanceM(e.path.last, office.point!), lessThan(50));
});
test('estimate for a place without a point is straightLine with empty path', () async {
  final e = await repo.estimate(origin: const Place(label: 'X', city: 'X', address: ''), destinations: [surabaya], localKm: 0);
  expect(e.source, EstimateSource.straightLine);
  expect(e.path, isEmpty);
});
test('finished dummy drives carry a path', () async {
  final trip = await repo.getTrip('T-0193') // Jakarta → Surabaya → Malang, drives D-75 and D-76 ended;
  expect(trip.drivenPaths, hasLength(trip.drives.where((d) => d.endedAt != null).length));
});
test('getMapTileSession without MAPS_TILE_SESSION define throws StateError', () {
  expect(repo.getMapTileSession(), throwsStateError);
});
```

- [ ] **Step 2: Run — expected FAIL** (`point`, `path`, `getMapTileSession` undefined)

Run: `.fvm/flutter_sdk/bin/flutter test test/business_trip/dummy_repository_geo_test.dart`

- [ ] **Step 3: Implement**

- Entity fields and getters as in Interfaces; existing constructor calls keep compiling because every new param is optional.
- Dummy repo: a `const Map<String, GeoPoint> _cityPoints` for every city it uses (at least Jakarta -6.2000,106.8167; Surabaya -7.2575,112.7521; Malang -7.9666,112.6326; Bandung -6.9175,107.6191; Semarang -6.9667,110.4167); set `point` on every `Place` it builds. Paths: `_fakeRoad(GeoPoint a, GeoPoint b)` interpolates one point per ~2 km with a small deterministic sideways offset (seeded by the pair) so the line looks like a road; the estimate path chains origin → destinations → origin. Finished drives get the matching leg's path. `getMapTileSession()` returns `MapTileSession(token: const String.fromEnvironment('MAPS_TILE_SESSION'), expiry: now + 1 day)` when that define is non-empty, else throws `StateError('no tile session in dummy mode')` — this is how a developer tests the tile renderer before the backend endpoint exists.

- [ ] **Step 4: Run all business_trip tests — expected PASS**

Run: `.fvm/flutter_sdk/bin/flutter test test/business_trip`

- [ ] **Step 5: Commit** — `feat(business-trip): route geometry in domain and dummy data`

---

### Task 3: Map renderer choice, config and tile session cache

**Files:**
- Create: `lib/app/modules/business_trip/presentation/map/map_config.dart`
- Create: `lib/app/modules/business_trip/presentation/map/map_renderer.dart`
- Create: `lib/app/modules/business_trip/presentation/map/map_tile_session_cache.dart`
- Modify: `lib/app/modules/business_trip/presentation/bindings/business_trip_binding.dart`
- Test: `test/business_trip/map_tile_session_cache_test.dart`, `test/business_trip/map_renderer_test.dart`

**Interfaces:**
- Consumes: `MapTileSession`, `BusinessTripRepository.getMapTileSession()` (Task 2)
- Produces:
  - `class MapConfig { static const apiKey = String.fromEnvironment('MAPS_API_KEY'); static const androidCert = String.fromEnvironment('MAPS_ANDROID_CERT'); static String tileUrl(String token); static Future<Map<String, String>> tileHeaders(); }` — `tileUrl` builds the URL in Global Constraints with `{z}/{x}/{y}` left as placeholders for `flutter_map`; `tileHeaders` returns the two Android headers on Android, `{}` elsewhere
  - `enum MapRenderer { google, tiles }`
  - `class MapRendererResolver { MapRendererResolver({Future<bool> Function()? hasGooglePlay, bool? isAndroid}); Future<MapRenderer> resolve(); }` — iOS → `google`; Android → `google` when Google Play services report success (same call as `attendance_controller.dart:220`), else `tiles`; result cached after the first call; a thrown check counts as no Google Play
  - `class MapTileSessionCache { MapTileSessionCache(Future<MapTileSession> Function() fetch, {DateTime Function()? now}); Future<String> token(); void invalidate(); }` — refetches when `expiry - 5 minutes <= now`; concurrent `token()` calls share one fetch; a failed fetch is not cached
  - Bindings: `registerBusinessTripRepository()` also puts `MapRendererResolver()` and `MapTileSessionCache(Get.find<BusinessTripRepository>().getMapTileSession)` permanently

- [ ] **Step 1: Write the failing tests**

```dart
// map_tile_session_cache_test.dart
test('reuses token until 5 minutes before expiry', () async { /* fetch counts 1 at now=expiry-6m, 2 at expiry-5m */ });
test('concurrent calls share one fetch', () async {
  final results = await Future.wait([cache.token(), cache.token(), cache.token()]);
  expect(fetchCount, 1); expect(results.toSet(), {'t1'});
});
test('invalidate forces a refetch', () async { /* token, invalidate, token → fetchCount 2 */ });
test('failed fetch is not cached', () async { /* first throws, second returns 't2' */ });

// map_renderer_test.dart
test('iOS uses google', () async => expect(await MapRendererResolver(isAndroid: false).resolve(), MapRenderer.google));
test('Android without Google Play uses tiles', () async { /* hasGooglePlay: () async => false */ });
test('Android check throwing uses tiles', () async { /* hasGooglePlay throws */ });
test('result is cached', () async { /* hasGooglePlay called once over two resolve() */ });
```

- [ ] **Step 2: Run — expected FAIL** (files missing)

Run: `.fvm/flutter_sdk/bin/flutter test test/business_trip/map_tile_session_cache_test.dart test/business_trip/map_renderer_test.dart`

- [ ] **Step 3: Implement the three files and the binding change**

- [ ] **Step 4: Run — expected PASS**

- [ ] **Step 5: Commit** — `feat(business-trip): map renderer choice and tile session cache`

---

### Task 4: `TripMap` widget

**Files:**
- Create: `lib/app/modules/business_trip/presentation/map/trip_map.dart`
- Create: `lib/app/modules/business_trip/presentation/map/trip_map_google.dart`
- Create: `lib/app/modules/business_trip/presentation/map/trip_map_tiles.dart`
- Test: `test/business_trip/trip_map_test.dart`

**Interfaces:**
- Consumes: Task 1 geo, Task 3 `MapRendererResolver`, `MapTileSessionCache`, `MapConfig`
- Produces:
  - `enum TripMapMode { fit, follow }`
  - `class TripMap extends StatefulWidget { const TripMap({super.key, this.planned = const [], this.driven = const [], this.current, this.anchors = const [], this.mode = TripMapMode.fit, this.height, this.radius = 0, this.onUserMoved, this.recenterSignal, this.resolver, this.sessionCache, this.tileProvider}); }`
    - `planned`: drawn dashed; `driven`: `List<List<GeoPoint>>`, each drawn solid navy; `current`: gold ring marker (05); `anchors`: points used for framing when paths are empty (origin + destinations)
    - `fit`: frame `boundsOf(planned + all driven + anchors + current)` with 32 px padding; a single point → centre at zoom 14. `follow`: centre on `current` at zoom 16, re-centre on each new `current`
    - `onUserMoved`: called once when a user gesture moves the camera in `follow` mode (Task 6 uses it); `recenterSignal`: a `Listenable` — when it fires, return to following
    - `resolver` / `sessionCache` default to `Get.find()`; `tileProvider` is for tests only
  - `class TripMapUnavailable extends StatelessWidget` — grey box, `Icons.map_outlined`, text `Peta tidak dapat dimuat`
- Rules:
  - All paths go through `simplifyPath` before rendering (memoise per input list identity).
  - Show `TripMapUnavailable` when: nothing to frame (all inputs empty); renderer is `tiles` and `MapConfig.apiKey` is empty; session fetch fails; tiles fail with 401/403 twice in a row (first time: `sessionCache.invalidate()` and rebuild the layer once).
  - Start (first point of planned, else of first driven) green dot; end (last driven point) red dot; matches Figma 52:1340.
  - Tiles renderer: `TileLayer(urlTemplate: MapConfig.tileUrl(token), tileProvider: NetworkTileProvider(headers: …))`, `PolylineLayer` (planned with `StrokePattern.dashed`), `MarkerLayer`; bottom-left "Google" wordmark text and the copyright string from `GET https://tile.googleapis.com/tile/v1/viewport?session=…&key=…&zoom=…&north=…&south=…&east=…&west=…` (field `copyright`), fetched with `dio` on camera idle, debounced 500 ms; on failure show `© Google`.
  - Google renderer: `GoogleMap` with `polylines` (planned uses `patterns: [PatternItem.dash(20), PatternItem.gap(12)]`), `markers`, `myLocationEnabled: false`, `zoomControlsEnabled: false`, `mapToolbarEnabled: false`, `EagerGestureRecognizer` only in `follow` mode (screen 05 is full-screen); camera moved in `onMapCreated` and on input changes. No widget test for this branch (platform view); covered by the device check in Task 7.

- [ ] **Step 1: Write the failing widget tests** (resolver forced to `tiles`; `tileProvider` returns a 1×1 transparent `MemoryImage`; fake session cache)

```dart
testWidgets('nothing to frame shows fallback', (t) async {
  await pump(t, const TripMap());
  expect(find.text('Peta tidak dapat dimuat'), findsOneWidget);
});
testWidgets('session fetch failure shows fallback', (t) async { /* cache.token throws */ });
testWidgets('tiles renderer draws planned dashed and driven solid', (t) async {
  await pump(t, TripMap(planned: route, driven: [leg1, leg2]));
  final layer = t.widget<PolylineLayer>(find.byType(PolylineLayer));
  expect(layer.polylines, hasLength(3));
  expect(layer.polylines.first.pattern, isNot(const StrokePattern.solid()));
});
testWidgets('tile URL carries the session token', (t) async {
  expect(t.widget<TileLayer>(find.byType(TileLayer)).urlTemplate, contains('session=t1'));
});
testWidgets('one tile auth error refetches the session, two show fallback', (t) async { /* drive the error callback twice */ });
testWidgets('single anchor point still renders the map', (t) async {
  await pump(t, const TripMap(anchors: [GeoPoint(-6.2, 106.8)]));
  expect(find.byType(FlutterMap), findsOneWidget);
});
```

The empty-`MAPS_API_KEY` rule is enforced by the widget reading `MapConfig.apiKey`; expose `@visibleForTesting static String? debugApiKeyOverride` on `MapConfig` so the tests set a non-empty key, and add one test that sets it to `''` and expects the fallback.

- [ ] **Step 2: Run — expected FAIL**

Run: `.fvm/flutter_sdk/bin/flutter test test/business_trip/trip_map_test.dart`

- [ ] **Step 3: Implement the three files**

- [ ] **Step 4: Run — expected PASS**

- [ ] **Step 5: Commit** — `feat(business-trip): TripMap with Google and tile renderers`

---

### Task 5: Screens 03 and 06, estimate reuse and the straight-line note

**Files:**
- Modify: `presentation/views/route_preview_view.dart`, `presentation/views/trip_summary_view.dart`
- Modify: `presentation/controllers/trip_request_controller.dart`
- Test: `test/business_trip/route_preview_test.dart`, `test/business_trip/trip_request_estimate_test.dart`

**Interfaces:**
- Consumes: `TripMap` (Task 4), `Trip.plannedPath` / `drivenPaths`, `RouteEstimate.path` / `source` (Task 2)
- Produces: nothing new for later tasks.

Changes:
- 03: replace `const BtMap(seed: 7)` with `TripMap(planned: e.path, anchors: [origin.point, ...destinations.map((d) => d.place.point)].whereType<GeoPoint>().toList())`, keeping the existing height. When `e.source == EstimateSource.straightLine`, show `Estimasi kasar, rute tidak tersedia` in `BtBanner(kind: BtBannerKind.warn, …)` (`bt_widgets.dart`) directly above the figures.
- 06: replace `BtMap(height: 190, showPlanned: true, seed: 5)` with `TripMap(height: 190, planned: t.plannedPath, driven: t.drivenPaths, anchors: <origin + destination points>)`.
- `TripRequestController.onPrimaryAction`: compute a key from origin label, destination labels + dates and `localKm`; if `estimate.value != null` and the key equals the last one, navigate without calling `repository.estimate` again.

- [ ] **Step 1: Write the failing tests**

```dart
test('second press with unchanged inputs does not re-estimate', () async {
  await c.onPrimaryAction(); await c.onPrimaryAction();
  expect(fakeRepo.estimateCalls, 1);
});
test('changing local km re-estimates', () async { /* edit localKmCtrl.text between presses → 2 */ });
testWidgets('straight-line estimate shows the rough-estimate note', (t) async {
  /* controller with estimate.source = straightLine */
  expect(find.text('Estimasi kasar, rute tidak tersedia'), findsOneWidget);
});
testWidgets('routes API estimate shows no note', (t) async { /* findsNothing */ });
```

- [ ] **Step 2: Run — expected FAIL**

Run: `.fvm/flutter_sdk/bin/flutter test test/business_trip/route_preview_test.dart test/business_trip/trip_request_estimate_test.dart`

- [ ] **Step 3: Implement**

- [ ] **Step 4: Run all `test/business_trip` — expected PASS**

- [ ] **Step 5: Commit** — `feat(business-trip): real map on route preview and trip summary`

---

### Task 6: Screen 05 — driven path, follow and re-centre

**Files:**
- Modify: `presentation/controllers/active_drive_controller.dart`, `presentation/views/active_drive_view.dart`
- Test: `test/business_trip/active_drive_controller_test.dart`

**Interfaces:**
- Consumes: `TripMap`, `TripMapMode`, `Trip.plannedPath` (Tasks 2, 4)
- Produces (kept for the tracker plan, which will feed real points into the same fields):
  - `final drivenPath = <GeoPoint>[].obs;`
  - `final current = Rxn<GeoPoint>();`
  - `final following = true.obs;`
  - `final recenterSignal = ChangeNotifier();` (disposed in `onClose`)
  - `void onUserMovedMap()` → `following.value = false`
  - `void recenter()` → `following.value = true; recenterSignal.notifyListeners()`

Changes:
- Dummy `_tick` advances `current` along the next leg of `trip.plannedPath` by `_kmPerSecond` (walk segments with `distanceM`) and appends it to `drivenPath`; `km` stays the sum as today. With an empty planned path, `current` stays null and the map shows its fallback while the numbers keep running.
- View: `TripMap(mode: following ? follow : fit, planned: trip.plannedPath, driven: [...trip.drivenPaths, drivenPath], current: current, onUserMoved: c.onUserMovedMap, recenterSignal: c.recenterSignal)`. When `following` is false, show a round white button top-right under the GPS chip with `Icons.my_location_rounded`, semantics label `Pusatkan peta`, calling `c.recenter()`.

- [ ] **Step 1: Write the failing tests**

```dart
test('ticks move current along the planned path', () { /* fakeAsync 60 s → current != null, drivenPath.length == 60, distanceM(start, current) ≈ 1.1 km ±0.1 */ });
test('user pan stops following; recenter resumes and notifies', () {
  c.onUserMovedMap(); expect(c.following.value, isFalse);
  var fired = 0; c.recenterSignal.addListener(() => fired++);
  c.recenter(); expect(c.following.value, isTrue); expect(fired, 1);
});
test('empty planned path keeps km running with no current point', () { /* current null, km > 0 */ });
```

- [ ] **Step 2: Run — expected FAIL**

Run: `.fvm/flutter_sdk/bin/flutter test test/business_trip/active_drive_controller_test.dart`

- [ ] **Step 3: Implement controller and view changes**

- [ ] **Step 4: Run all `test/business_trip` — expected PASS**

- [ ] **Step 5: Remove `BtMap` and `_MapPainter` from `bt_widgets.dart`** (no remaining references: `grep -rn "BtMap(" lib` returns nothing), run `.fvm/flutter_sdk/bin/flutter analyze lib/app/modules/business_trip` — expected no new issues.

- [ ] **Step 6: Commit** — `feat(business-trip): live map on active drive with follow and re-centre`

---

### Task 7: Platform keys and device check

**Files:**
- Modify: `ios/Runner/AppDelegate.swift`, `ios/Runner/Info.plist`
- Create: `docs/BUSINESS_TRIP_MAPS.md` (how to run with the defines, key restrictions, device checklist)

Changes:
- iOS: `import GoogleMaps`; before plugin registration, read `Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String` and call `GMSServices.provideAPIKey` when non-empty. Add `GMSApiKey` to `Info.plist`; its value is provided by the Google Cloud key owner (leave the existing Android manifest key as is).
- `docs/BUSINESS_TRIP_MAPS.md`: the run command
  `.fvm/flutter_sdk/bin/flutter run --flavor dev --dart-define=MAPS_API_KEY=… --dart-define=MAPS_ANDROID_CERT=… --dart-define=MAPS_TILE_SESSION=…`
  (the last one only until the backend `GET myroyaltrip/map-tiles/session` exists); the key restriction list from spec §15.2, including both `com.myroyal` and `com.myroyal.dev` and debug + release SHA-1.

- [ ] **Step 1: Verify the tile key/session pairing** before anything else: with a session created from the server key (`POST https://tile.googleapis.com/v1/createSession?key=<server key>` body `{"mapType":"roadmap","language":"id-ID","region":"ID"}`), request one tile with the app key and the Android headers. Expected: HTTP 200 PNG. If it returns 403, stop and report — the backend endpoint in spec §15.4 must then create the session with a key the app may also use, which is a spec change for the user to decide.
- [ ] **Step 2: Make the iOS and doc changes**
- [ ] **Step 3: Device check on the SM-A336E (Google Play)** — screens 03, 05, 06 show the Google map; route dashed/solid; panning on 05 shows `Pusatkan peta`; airplane mode shows the map from cache or `Peta tidak dapat dimuat`, never a crash.
- [ ] **Step 4: Device check on an Android emulator image without Google Play** (AOSP "Default Android System Image", not "Google APIs") — the same three screens use the tile renderer, show the Google wordmark and copyright; running without `MAPS_TILE_SESSION` shows `Peta tidak dapat dimuat` with all numbers still visible.
- [ ] **Step 5: iOS simulator build** — `.fvm/flutter_sdk/bin/flutter build ios --simulator` succeeds (iOS has only the `Runner` scheme, no flavors) and screen 03 shows the Google map.
- [ ] **Step 6: Full test run** — `.fvm/flutter_sdk/bin/flutter test test/business_trip` PASS.
- [ ] **Step 7: Commit** — `chore(business-trip): Google Maps key on iOS and maps run guide`
