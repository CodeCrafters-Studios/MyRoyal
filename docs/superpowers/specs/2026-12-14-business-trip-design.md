# Perjalanan Dinas (Business Trip) — Design

Date: 2026-12-14 · Status: draft for approval · App: MyRoyal (Flutter, GetX, clean-architecture modules)
Figma: https://www.figma.com/design/hFikiSdJ7uR0oee5Wlh1e1/MyRoyal (page "Business Trip")

## 1. Intent

Today a business trip runs on two paper/Excel forms:

- **F-HGA-18 Surat Tugas Dinas** (before the trip): who, grade, department, trip type, up to 3 destination cities with dates, task, cash advance (meal, pocket, toll, fuel), signed by the employee, approved by the Department Head, acknowledged by HRD & PGA. HR then numbers it (`…/PGA-ST/…/20…`) and arranges lodging and transport.
- **F-HRD-08 Laporan Biaya Perjalanan Dinas** (after the trip): lodging, meal and pocket money (days × rate), fuel, toll, parking, other; every cost needs a receipt; a visit log per day (customer/city, visit result, fuel fill-ups with odometer start/end, litres, price); approval chain per business unit (ACA / RAS / BM / CAM); advance settlement (spent vs. kas bon).

MyRoyal replaces both forms end to end, in three phases, and adds GPS tracking of driven trips. Fuel is still reimbursed **from receipts** (the current policy); GPS is the **check** that today is missing — it shows whether the litres and odometer readings claimed fit the distance actually driven.

Success: an employee never touches the paper forms; HR receives the same information (and the same two documents as PDF) through the web admin; approvers see flagged claims instead of checking receipts by hand.

## 2. Goals, non-goals, anti-goals

Goals
- Request a trip in advance (Surat Tugas) with cash advance, approved in the app.
- Every trip needs approval before it starts. No urgent / start-before-approval option: it is not on F-HGA-18, F-HRD-08 or HR's rate table (removed 2026-12-14 after Figma review).
- Track each driven leg with GPS (route, km, duration, stops), reliably with the screen locked.
- Log visits (customer, result) during the trip — replaces "Laporan Kunjungan".
- File the expense report with receipt photos; settle the cash advance.
- Flag implausible fuel claims and route deviations for the approver.
- Dashboard: totals this month, trip in progress, history. Strava-like trip summary.
- Backend produces both forms as PDF, in today's layout.

Non-goals (this design)
- HR screens in the app. HR works in the **web admin** (built by the backend team): issue letter numbers, acknowledge, arrange lodging/transport, correct rates, check receipts, mark advances paid/settled.
- Typing allowance rates. Rates are **fixed by HR's "Tabel Perjalanan Dinas" (Rev-2)** — see §7.7; HR maintains the table in the web admin.
- Converting overseas allowances to rupiah. They are shown in USD and HR pays them outside the app (decided 2026-12-14).
- Booking flights/hotels, paying anyone, payroll integration.
- Paying fuel by km × rate (rejected: policy stays receipt-based).
- Live tracking of employees by managers.

Anti-goals (would make this a failure even if it works)
- Tracking that silently stops on Samsung phones → claims flagged unfairly.
- Location tracked outside an active drive (privacy).
- More typing than the paper forms.
- A screen that looks auto-generated and unlike the rest of MyRoyal.

## 3. Roles

| Role | Where | Does |
|---|---|---|
| Employee | App | Requests trip, takes cash advance, starts/ends drives, logs visits, files expenses + receipts, submits report |
| Approver | App (Approval tab, new "Perjalanan Dinas" tab beside Cuti / Izin) | Approves/rejects trip requests and reports; sees flags |
| HR / PGA | Web admin (backend team) | Numbers the letter, acknowledges, arranges lodging/transport, edits rates, reviews receipts, pays advance, settles |

Who approves which step is resolved by the **backend** (it already knows reporting lines for leave approval; the report's chain varies by business unit). The app only shows the steps the backend returns. Report checking by Personalia follows the employee's location (HR table notes 4–7): RAS Pusat, CAM Pusat, CAM Bandung → Personalia Pusat; Tangerang (ACA Foam, ACA Mattress) → Personalia ACA; Surabaya (Bestari Pusat, CAM Surabaya) → Personalia Bestari; branches → the branch's GA/Personalia.

## 4. Approaches considered

Tracking engine (the decision with the most risk):

- **A. `geolocator` (already in the app) + Android foreground service / iOS background location, points buffered on device, uploaded in batches. Free.** Most native work; Samsung battery killers are the risk. **Chosen**, behind one swappable `TripTracker` interface, and **proven first with a spike on the SM-A336E** (2-hour drive, screen locked, app swiped from recents, phone reboot).
  **Spike pass criteria** (builder's calls, recorded): on the SM-A336E, a ≥ 2-hour drive with the screen locked from start to end; (1) no gap > 2 min while moving; (2) GPS km within ±3 % of the car's odometer; (3) the drive keeps recording after the app is swiped from recents; (4) after a phone reboot, the drive **resumes when the app is next opened** and the gap is flagged — automatic restart after reboot is *not* required. Fail on (1)–(3) → next level of the fallback ladder below (B is the last level).
- B. Transistor `flutter_background_geolocation`, ~USD 500 one-time (unconfirmed). Most reliable, least code. **Fallback** if the spike fails — only the tracker implementation changes.

Tracking decisions (stakeholders, 2026-12-15):

| Decision | Status |
|---|---|
| Continue using `geolocator` for the initial phase | Approved |
| 2-hour test drive on the Samsung SM-A336E (Galaxy A33 5G) | Mandatory |
| Android foreground service for tracking | Mandatory |
| `TripTracker` abstraction (tracker swappable without touching screens or backend) | Mandatory |
| Buy the USD 500 library now | No |
| Buy the library if the test fails | Requires approval (approver still to be named) |

**Tracking fallback ladder (decided 2026-12-15, replaces "fail → switch to B").** The USD 500 is a contingency budget, not a planned cost. Every level must pass the same 2-hour spike criteria above on the SM-A336E before the next level is considered:

1. **Level 1 — `geolocator` + foreground service** with the correct Android setup (service type `location`, ongoing notification, background-location permission). Start here.
2. **Level 2 — native Android service**: if level 1 fails, move tracking to Kotlin, a `location` foreground service using the Fused Location Provider, sending points to Flutter over a platform channel. Implemented as a second `TripTracker`.
3. **Level 3 — recovery and battery handling** (built alongside levels 1–2, not only after them): guide the user to set MyRoyal to "Unrestricted" battery use and to Samsung's "Never sleeping apps"; detect that tracking stopped and notify the user; local point store; WorkManager only to sync unsent points and restore trip state — never for continuous GPS sampling; boot receiver plus a trip-status check on app open after a restart.
4. **Level 4 — paid SDK** (`flutter_background_geolocation`): only if levels 1–3 all fail the criteria. The purchase request must include the test results as evidence and needs approval.

Known limits that no level removes: a Force Stop from Settings ends tracking with no guaranteed restart; after a reboot the gap is flagged and the drive resumes when the app is opened (§4 criterion 4). Builder notes: recent Android versions restrict starting a `location` foreground service from a boot receiver, so the boot receiver should only record the gap and post a notification asking the user to open the app; and Google Play restricts direct battery-exemption prompts (`REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`), so prefer opening the battery settings screen with instructions. Level 2 adds roughly 2 weeks of mobile work plus a re-test, which would move the timeline.
- C. OpenStreetMap + self-hosted OSRM. Free per request but a server to run and weaker Indonesian travel times. Rejected.

Fuel payment:
- **Receipts, GPS as check — chosen** (keeps policy).
- GPS km × rate — rejected (policy change).
- Lower of the two — rejected (still needs receipts, strictest UX).

Scope: **whole process in phases — chosen**; mileage-only rejected because employees would still fill the paper forms.

PDFs: generated by the **backend** (HR's web admin needs the same documents); the app only displays them (`flutter_cached_pdfview` is already in the app).

Maps: Google Maps SDK for display (free, already used, key in AndroidManifest). Route estimate via Google Routes API **called by the backend** (key stays off the phone; 10,000 free requests/month, then USD 5 / 1,000). Phones without Google Play (some Huawei) use Google's Map Tiles API in `flutter_map` — see §15 (decided 2026-12-15).

## 5. Phases

1. **Surat Tugas** — request, cash advance, approval, letter number + PDF, dashboard, reminders.
2. **Trip** — Start Business Trip, GPS drives, visits log, trip detail, active drive, trip summary.
3. **Laporan Biaya** — expenses with receipts, fuel fill-ups, flags, settlement, report approval + PDF.

Each phase ships on its own; phase 2 requires the tracking spike to pass first.

**Platforms (decided 2026-12-14):** phases 1 and 3 ship on Android and iOS. Phase 2 GPS tracking ships on **Android first**; on iOS the trip flow works without tracking (Start/End still records times, visits and fuel receipts; no GPS checks) until iOS "Always" location is validated on a device and passes App Store review. The `TripTracker` interface has a no-op iOS implementation until then.

**Still open:** who approves the ≈ USD 500 Transistor licence if the spike fails (needed before phase 2 starts).

## 6. Lifecycle

Trip status (one value, shown in Indonesian):

```
DRAFT ──submit──▶ SUBMITTED ──approve──▶ APPROVED ──start first drive──▶ IN_PROGRESS ──finish──▶ COMPLETED
   │                  │ reject▶ REJECTED                                       (auto-finish: day after end date, after reminder)
   └─cancel▶ CANCELLED (from DRAFT / SUBMITTED / APPROVED)


COMPLETED ──report submitted──▶ REPORT_SUBMITTED ──approved──▶ REPORT_APPROVED ──HR settles──▶ SETTLED
                                        │ reject▶ REPORT_REJECTED (note required; employee fixes and resubmits)
```

Indonesian labels: Draft · Diajukan · Disetujui · Berjalan · Selesai · Laporan diajukan · Laporan ditolak · Laporan disetujui · Lunas · Ditolak · Dibatalkan.

`APPROVED` = all **approval** steps returned by the backend for the request are done (the Department Head). HR's "acknowledged" + letter number happen in parallel and do **not** block Start (decision: builder's call recorded here; see §13 Q1).

## 7. Phase 1 — Surat Tugas

### 7.1 Request form (screen 02)
Fields (maps to F-HGA-18 Rev-1):
- Name, position/grade, department — read-only from profile.
- **Trip type**: Dalam Negeri / Luar Negeri / Datasering.
- **Transport** (changed 2026-12-14 from Figma review, comment #14): three choices: Kendaraan dinas · Kendaraan umum (pesawat/kereta/bus) · Lainnya (free-text input, required when chosen, e.g. "Mobil sewaan"). Picking Kendaraan dinas shows a required sub-choice "Jenis kendaraan dinas": Mobil (default) / Motor. Picking Kendaraan umum shows a required sub-choice "Jenis kendaraan umum": Pesawat / Kereta / Bus / Travel (field `transport_mode`: `PLANE` / `TRAIN` / `BUS`, the main mode HR books). Kendaraan umum has no route estimate: no local-km field, no toll or fuel advance, and the button is "Ajukan ke Atasan" (screen 02c). It maps to the codes `COMPANY_CAR` / `COMPANY_MOTORCYCLE` because the fuel check (§9.2) needs the vehicle type (10 vs 35 km/l). GPS tracking only for Kendaraan dinas. Luar Negeri forces "Kendaraan umum". Cards, detail and PDFs keep the full labels "Mobil dinas" / "Motor dinas".
- **Origin**: Rumah (profile home address) / Kantor (employee's office from the attendance location list) / Lokasi lain (Places search).
- **Destinations**: 1–3 cities/places, each with departure and return date (form allows 3). Ordered.
- **Task** (Tugas, required), **Purpose detail**, **Notes**.
- **Estimated local travel (km)**, optional — driving around the destination.
- **Cash advance** (optional section): Uang Makan and Uang Saku are **computed, not typed** — days × the HR rate for the employee's level and each day's city (§7.7), shown with the breakdown. Uang Tol and Uang Bensin are typed lump amounts; Uang Bensin hidden when the profile says the employee has a fuel allowance (Tunjangan BBM). Total shown. Luar Negeri: no rupiah meal/pocket lines; the form shows the USD allowance per day and total instead ("Dibayar HR dalam USD").
- **Travel class** (Kendaraan umum): under the mode choice the form shows the class the employee's level allows: the `air` class for Pesawat, the `land` class for Kereta and Bus / Travel (on bill, booked by HR).

### 7.2 Route preview (screen 03) — driven trips only
Backend estimate for origin → dest 1 → … → dest n → origin (round trip). Shows map, round-trip km, local km, total estimate, travel time, and the **route-check limit = estimate × 1.2** ("Batas wajar"). No money estimate for fuel (receipts decide). Shows cash-advance total if requested. Button: "Ajukan ke Atasan".

### 7.3 After submit
- Trip detail shows the approval steps from backend (name, role, state, time).
- When HR numbers the letter, the trip shows "No. Surat Tugas" and "Lihat Surat Tugas (PDF)".
- Edit allowed in DRAFT and SUBMITTED-not-yet-acted-on; cancel allowed until IN_PROGRESS.

### 7.4 Approver (screen 07)
The current Approval screen (`approval_view.dart`) has no tabs — one search box and one list of leave approvals. It gets a tab bar: **"Cuti & Izin"** (today's list and controller, unchanged) and **"Perjalanan Dinas"** (new, its own controller) with a count badge. Leave approval behaviour must not change. Card: avatar initials, name, role, status label, route, dates, transport, task, cash advance total, estimate + limit. Approve / Reject (reject needs a note). Same tab later holds reports (phase 3).

### 7.5 Dashboard (screen 01)
Trip in progress (map thumbnail, live km), month picker, total km + trips this month, amount claimed, items waiting, history list (date, route, transport, km, status). Primary button "Ajukan Perjalanan Dinas". Entry point: a new tile on Home, the 8th item in "Semua Fitur" right after Persetujuan: `Menu(id: 9, code: 'ic_business_trip', name: 'Perjalanan Dinas')` in `HomeController.getAllMenu`, routed in `home_menu.dart`. The icon is `assets/icons/ic_business_trip.svg` (90×90, same navy ring + gold style as the other menu icons). A gold "Baru" badge is shown on the tile for the first release. Figma: "00 · Beranda (menu Perjalanan Dinas)".

### 7.6 Reminders (local notifications; app already has `flutter_local_notifications`)
- H-1 and on the morning of departure if not started.
- Drive running > 14 h (forgot to end?).
- Day after end date: "Selesaikan perjalanan" (auto-finish next day).
- 3 days after COMPLETED with no report submitted.
- Push (backend → FCM, already in app) for approval results and approver requests.

### 7.7 Allowance rates (HR "Tabel Perjalanan Dinas", Rev-2)

| Level | Titles | Meal, major city | Meal, other city | Pocket (domestic) | Overseas meal + pocket / day | Lodging cap / night | Land transport | Air |
|---|---|---|---|---|---|---|---|---|
| 1 | Operator / Admin | 30.000 | 30.000 | 20.000 | — | 100.000 | Travel / Bis AC / KA Bisnis | Ekonomi |
| 2 | Staf / GL / Sales / Sales Counter / Unit Leader / Ka. Depo | 50.000 | 40.000 | 30.000 | — | 400.000 | Travel / Bis AC / KA Bisnis | Ekonomi |
| 3 | Unit Head / ASM / Supervisor | 50.000 | 40.000 | 35.000 | — | 400.000 | Travel / Bis AC / KA Eksekutif | Ekonomi |
| 4 | Section Head / BM | 60.000 | 50.000 | 40.000 | USD 50 Asia (excl. Japan) · USD 70 Japan, Europe, USA | 500.000 | Travel / Bis AC / KA Eksekutif | Ekonomi |
| 5 | Department Head / NSM | 60.000 | 50.000 | 45.000 | USD 50 · USD 70 | 550.000 | Travel / Bis AC / KA Eksekutif | Ekonomi |
| 6 | GM / Advisor | 60.000 | 50.000 | 50.000 | USD 50 · USD 70 | 600.000 | Travel / Bis AC / KA Eksekutif | Ekonomi |

Major cities: Jakarta, Tangerang, Medan, Batam, Surabaya, Makassar, Pekanbaru, Bali, Kupang, Balikpapan, Palu, Lombok.

Rules:
- The employee's level comes from the backend (mapped from position); the app never asks.
- Days are counted per calendar date, inclusive. A date shared by two destinations (leave one, arrive at the next) counts once, at the **higher** rate (builder's call).
- Lodging: actual receipt per night, reimbursed up to the cap; above the cap the line shows "Melebihi plafon · dibayar Rp …" (not blocked).
- Same-city trips (destination in the origin's city): branch to branch in the same city → no meal or pocket money (note 2). Supporting/operational staff on a same-city trip over 4 hours → meal Rp 30.000, no pocket money (note 1), claimed in the report when the trip times show > 4 h. Branch to Head Office (Bandung) → normal table (note 3).
- Overseas: per day, USD 50 Asia (excl. Japan) or USD 70 Japan/Europe/USA, levels 4–6 only. Levels 1–3 may still request an overseas trip; the app shows "Tidak ada tunjangan luar negeri untuk level Anda — diatur HR". USD amounts are shown, never converted; HR pays them.
- Backend is authoritative: it recomputes every allowance line from the table on submit; the app's numbers are a preview.

## 8. Phase 2 — Trip

### 8.1 Trip detail (screen 04)
Status + approver, dates, transport, km driven vs. route-check limit (progress bar), drives grouped by day (timeline), visits, buttons: **Mulai Perjalanan** (gold, start a drive), **Catat Kunjungan**, **Selesaikan Perjalanan Dinas**. Start disabled until APPROVED.

### 8.2 Drives
- Start Business Trip = start a drive. One active drive at a time. **Must work with no signal**: the app creates the drive id itself (UUID v4) and queues start, points and end; the server accepts them in order whenever they arrive (§11.4). Start still requires the trip to be startable as of the last sync (`can.start_drive`). A trip has any number of drives (A: one request, many tracked drives).
- While driving: Android foreground service + persistent notification "Perjalanan dinas berjalan · 214,6 km · 3 j 12 m"; iOS "Always" location with background updates.
- Sampling: distance filter 25 m, max interval 10 s while moving; when stationary > 3 min, reduce to one fix per 60 s and record a **stop** (≥ 5 min at < 100 m radius).
- Each point: `seq, t, lat, lng, accuracy_m, speed_mps, heading, is_mock`. Points with accuracy > 50 m are kept but not used for distance.
- Buffered in local storage (survives kill/reboot); uploaded every 60 s or 100 points, idempotent by `seq`. On restart the app resumes the active drive and reports the gap.
- End drive: hold-to-end button (no accidental taps).
- App-side km is a live preview only; **backend computes official km** (filtered points, optionally Snap to Roads; gaps filled with straight-line distance and flagged).
- Mock-location (`isMocked`) points → flag.

### 8.3 Active drive (screen 05)
Full-screen map, planned route dashed, driven route solid, current position, GPS quality chip, navy panel: km, duration, stops, avg speed, km left before limit, note about not closing the app, hold-to-end.

### 8.4 Visits (Laporan Kunjungan)
"Catat Kunjungan" during a drive stop or any time: date (default today), customer / exhibition / city (free text, later a customer list), result/purpose (text), location auto-attached if available. Shown in trip detail and on the report.

### 8.5 Trip summary (screen 06)
Map (planned dashed vs. driven), title, dates, transport, number of drives; figures: GPS km, drive time, stops; route check bar (estimate, limit, actual); flags (GPS gaps, mock location, over limit with "Tambah alasan"); drive list. Entry to phase 3: "Buat Laporan Biaya".

## 9. Phase 3 — Laporan Biaya

### 9.1 Expense lines (maps to F-HRD-08 Rev-1)
| Category | Input |
|---|---|
| Hotel (code `LODGING`) | per night: actual receipt, reimbursed up to the level's cap (§7.7) |
| Makan | computed: days × HR rate by city (no input, no receipt) |
| Uang Saku | computed: days × HR rate (no input, no receipt) |
| Bensin | one line **per fill-up**: date, litres, price total, odometer reading, receipt photo (required) |
| Tol | amount, receipt (e-toll statement screenshot allowed) |
| Parkir | amount, receipt |
| Lain-lain | description, amount, receipt |

Receipt: camera or gallery, using the existing document scanner (`google_mlkit_document_scanner`); text recognition (`google_mlkit_text_recognition`, already used for KTP) pre-fills the amount and litres when it can — always editable. Every line except Makan / Uang Saku needs a receipt (HR's rule: "seluruh pengeluaran harus disertakan dengan bon/bukti"; Makan/Saku are allowances — builder's call, see §13 Q3).

### 9.2 Checks (computed by backend, shown to employee and approver as flags — never blocking)
- **Fuel vs. GPS**: expected litres = GPS km ÷ consumption(vehicle type). Flag when claimed litres > expected × 1.25. Consumption defaults (HR-configurable): company car 10 km/l, company motorcycle 35 km/l.
- **Odometer vs. GPS**: km between first and last odometer reading vs. GPS km of the trip's drives; flag when differing by > 15 %.
- **Route over limit**: GPS km > estimate × 1.2 → employee must give a reason before submitting.
- **GPS gaps** (> 5 min without fixes while driving) and **mock location**.
- **Fuel line for an employee with fuel allowance** → blocked by the form (not a flag).

### 9.3 Settlement
Report shows: total spent, cash advance received (from HR, set in web admin), **Lebih / (Kurang) Kas Bon** = advance − spent (positive: employee returns money; negative: company pays). HR marks SETTLED in web admin.

### 9.4 Report approval
Chain from backend per business unit (e.g. Atasan → ASM/BM/NSM/GM/Direksi), then HRD acknowledges in web admin. Approver may only approve or reject (decided 2026-12-14 from Figma review). Both open a confirmation sheet: approve shows a summary and the approver's signature (drawn once, saved for later approvals) that is stamped on the PDF; reject requires a note and keeps the button disabled until one is typed. Same sheets for trip requests (screens 07a/07b). Reject needs a note and sends the report back to the employee (REPORT_REJECTED), who fixes it and resubmits; a rejected *trip request* stays final. Backend renders F-HRD-08-style PDF.

## 10. Screens (Figma)

Figma is updated by Claude in this design effort; each phase's screens are finished in Figma before that phase is implemented (02–04, 07 before phase 1; 05–06, 08 before phase 2; 09–12 before phase 3). Existing frames 01–07 were drawn before the paper forms were read. Required updates:
- 02 Request form: add trip type, transport (Kendaraan dinas with Mobil/Motor sub-choice, Kendaraan umum, Lainnya), up to 3 destinations with dates, task, cash-advance section; remove "Tarif Rp 1.500/km".
- 03 Route preview: drop "Perkiraan klaim"; show limit as route check; show cash advance total.
- 04 Trip detail: approval steps, letter number + PDF link, visits, "Catat Kunjungan".
- 06 Summary: replace payout card with checks (GPS km / odometer km / litres) and "Buat Laporan Biaya".
- 07 Approval: add cash advance and task to cards; report cards with flags.
- New: 08 Visit log entry, 09 Expense report, 10 Fuel fill-up with receipt, 11 Report review for approver (approve or reject only), 12 PDF viewer, 13 Add expense form (category, fields per category, receipt), 14 Expense detail for receipt categories (Penginapan, Tol, Parkir, Lain-lain: list of items, tap to edit), 15 Expense detail for allowances (Uang makan, Uang saku: days × rate, per-day list, no receipt). Rows on 09 open 14, 15 or 10 (Bensin keeps its fill-up list).
Added 2026-12-14 from Figma review comments (section "Review fixes (komentar)"): 01b empty dashboard (no trip in progress, no history), 02b transport "Lainnya" with text input, 02c transport "Kendaraan umum" with Pesawat / Kereta / Bus / Travel sub-choice and travel class, 16 history detail (settled trip: figures, checks, costs, settlement, approval timeline, PDFs), 07a approve confirmation with signature, 07b reject confirmation with required note. UI label "Penginapan" renamed "Hotel" everywhere (API code stays `LODGING`).
Edge / error / negative screens (section "Edge, Error & Negative cases"):
- Error: E1 GPS off → feature blocked with "Aktifkan GPS"; E2 GPS turned off during a drive (gap flagged); E3 "Allow all the time" location denied; E4 no connection; E5 receipt upload failed (saved as draft, retry); E6 submit rejected by backend (dates overlap another active trip).
- Negative: N1 form validation (return before departure, empty task, empty "Lainnya" text); N2 reject without note; N3 request rejected (employee view, copy to a new request); N4 report rejected (approver note, resubmit); N5 cancel trip with paid advance; N6 start before approval (Mulai disabled); N7 mock location detected; N8 over the route limit and tries to continue without a reason (empty field in error, "Simpan Alasan" disabled, "Buat Laporan Biaya" blocked by `ROUTE_REASON_REQUIRED`) — from Figma comment #15.
- Edge: G1 over route limit → reason required; G2 no signal while driving (points queued); G3 drive running > 14 h (end at last stop); G4 3 destinations reached; G5 employee with Tunjangan BBM (Bensin category locked); G6 overseas trip for a level without USD allowance; G7 drive resumed after phone restart (gap flagged).

Visual rules (match the app, avoid generic AI look): tokens from `lib/base/design/colors.dart`, Montserrat type scale from `styles.dart`, navy gradient app bar, 12 px radius controls, 14 px radius cards with the app's double soft shadow, Material rounded icons, status as dot + text, Bahasa Indonesia copy, realistic data, no emoji, no decorative gradients beyond the app bar.

## 11. API contract

**Status: proposal from the app side, not yet agreed with the backend team.** The app is built mock-first behind its repository interfaces (fake data source returning these shapes); each phase starts with a contract sign-off with the backend team, and changes are written back into this section.

Conventions match the existing API (`HttpService`, base `…/api/v1/`, bearer token, JSON, snake_case, envelope `{ "code": 200, "message": "...", "data": ... }`; `code != 200` = error with message shown to the user). Prefix: `myroyaltrip/`. Times ISO-8601 with offset (`+07:00`). Distances in metres (integer), durations in seconds, money in rupiah (integer). IDs are strings.

### 11.1 Reference data
`GET myroyaltrip/form_data`
```json
{ "employee": { "name": "Budi Santoso", "grade": "Staff 3", "department": "Service", "business_unit": "RAS",
                "has_fuel_allowance": false, "is_operational": true, "home_address": { "label": "Rumah", "address": "…", "lat": -6.2, "lng": 106.8 } },
  "offices": [ { "location_id": 12, "name": "Royal Corp HQ", "address": "…", "lat": -6.22, "lng": 106.82 } ],
  "trip_types": ["DOMESTIC","OVERSEAS","SECONDMENT"],
  "transports": [ { "code": "COMPANY_CAR", "label": "Mobil dinas", "group": "COMPANY", "trackable": true, "km_per_litre": 10 },
                  { "code": "COMPANY_MOTORCYCLE", "label": "Motor dinas", "group": "COMPANY", "trackable": true, "km_per_litre": 35 },
                  { "code": "PUBLIC", "label": "Kendaraan umum", "trackable": false },
                  { "code": "OTHER", "label": "Lainnya", "trackable": false, "needs_text": true } ],
  "public_modes": [ { "code": "PLANE", "label": "Pesawat", "class": "air" }, { "code": "TRAIN", "label": "Kereta", "class": "land" },
                    { "code": "BUS", "label": "Bus / Travel", "class": "land" } ],
  "route_limit_factor": 1.2,
  "allowance": { "level": 2, "level_label": "Staf", "meal_major": 50000, "meal_other": 40000, "pocket": 30000,
                 "lodging_cap": 400000, "overseas_usd": null,
                 "transport_class": { "land": "Travel / Bis AC / KA Bisnis", "air": "Ekonomi" },
                 "major_cities": ["Jakarta","Tangerang","Medan","Batam","Surabaya","Makassar","Pekanbaru","Bali","Kupang","Balikpapan","Palu","Lombok"] } }
```
`overseas_usd` for levels 4–6: `{ "ASIA": 50, "JAPAN_EUROPE_USA": 70 }`. Overseas destinations carry `"region": "ASIA|JAPAN_EUROPE_USA"`. For `MEAL`/`POCKET` advance lines the app sends `days` only; the backend fills `rate` and `amount` from the table. Trip and Report return `overseas_allowance: { "region", "days", "usd_per_day", "usd_total" } | null` (shown, never added to rupiah totals).

### 11.2 Estimate
`POST myroyaltrip/estimate`
```json
{ "origin": { "lat": -6.22, "lng": 106.82 }, "destinations": [ { "lat": -7.32, "lng": 112.77 } ],
  "round_trip": true, "transport": "COMPANY_CAR", "local_distance_m": 40000 }
```
→ `data`: `{ "route_distance_m": 1560000, "local_distance_m": 40000, "estimate_distance_m": 1600000, "limit_distance_m": 1920000, "duration_s": 81600, "polyline": "<encoded>" }`

### 11.3 Trips
`POST myroyaltrip/trips` (create; `"submit": false` saves DRAFT)
```json
{ "trip_type": "DOMESTIC", "transport": "COMPANY_CAR", "transport_mode": null, "transport_other": null,
  "origin": { "kind": "OFFICE", "location_id": 12, "label": "Royal Corp HQ", "address": "…", "lat": -6.22, "lng": 106.82 },
  "destinations": [ { "order": 1, "label": "PT Sinar Rungkut Abadi", "city": "Surabaya", "address": "…", "lat": -7.32, "lng": 112.77,
                      "date_from": "2026-12-15", "date_to": "2026-12-17" } ],
  "task": "Presentasi proposal & survei gudang klien", "notes": "Menginap di Hotel Santika Gubeng",
  "local_distance_m": 40000,
  "advance": [ { "category": "MEAL", "days": 3, "rate": null, "amount": null },
               { "category": "TOLL", "days": null, "rate": null, "amount": 450000 } ],
  "submit": true }
```
→ `data`: Trip (below). Errors: fuel advance with fuel allowance, dates overlapping another active trip.

`PUT myroyaltrip/trips/{id}` (same body; only DRAFT / untouched SUBMITTED) · `POST myroyaltrip/trips/{id}/submit` · `POST myroyaltrip/trips/{id}/cancel {reason}` · `POST myroyaltrip/trips/{id}/finish`

`GET myroyaltrip/trips?month=2026-12&status=IN_PROGRESS&page=1` → `{ items: [TripListItem], page, has_more }`
`GET myroyaltrip/trips/{id}` → Trip
`GET myroyaltrip/summary?month=2026-12` → `{ "trip_count": 6, "distance_m": 1842000, "claimed_amount": 2763000, "waiting_count": 1, "active_trip_id": "T-0193" }`

Trip:
```json
{ "id": "T-0193", "letter_number": "014/PGA-ST/XII/2026", "status": "APPROVED",
  "trip_type": "DOMESTIC", "transport": "COMPANY_CAR", "transport_mode": null, "transport_other": null, "origin": {…}, "destinations": [ … ], "task": "…", "notes": "…",
  "estimate": { "estimate_distance_m": 1600000, "limit_distance_m": 1920000, "duration_s": 81600, "polyline": "…" },
  "advance": { "lines": [ … ], "total": 750000, "paid": true },
  "approvals": [ { "step": 1, "role": "Department Head", "name": "Rina Kartika", "state": "APPROVED", "at": "2026-12-10T09:12:00+07:00", "note": null } ],
  "hr_acknowledged_at": "2026-12-10T13:00:00+07:00",
  "drives": [ Drive ], "visits": [ Visit ],
  "distance_m": 804000, "flags": [ Flag ],
  "letter_pdf_url": "https://…/014-PGA-ST.pdf", "report": Report|null,
  "can": { "edit": false, "cancel": true, "start_drive": true, "finish": true, "create_report": false } }
```
`can` is computed by the backend so the app never re-implements the rules.

### 11.4 Drives & points
`PUT myroyaltrip/trips/{id}/drives/{drive_id}` (drive_id = client UUID; idempotent — repeating it returns the same Drive) `{ "started_at": "…", "lat": …, "lng": …, "device": { "os": "android", "model": "SM-A336E", "app_version": "1.6.2" } }` → Drive. Error if a *different* drive of this employee is still open. Points or end received before the start are held until the start arrives.

`POST myroyaltrip/drives/{drive_id}/points`
```json
{ "points": [ { "seq": 1041, "t": "2026-12-15T08:12:10+07:00", "lat": -6.3011, "lng": 107.1503,
                "accuracy_m": 6.0, "speed_mps": 22.4, "heading": 81, "is_mock": false } ] }
```
→ `{ "accepted_up_to_seq": 1140 }`. Idempotent: duplicates ignored. Max 500 points per call.

`POST myroyaltrip/drives/{drive_id}/end` `{ "ended_at": "…", "lat": …, "lng": …, "client_distance_m": 214600, "last_seq": 1388 }` → Drive with official `distance_m` (may arrive later; `processing: true` until done).

Drive: `{ "id", "trip_id", "started_at", "ended_at", "distance_m", "duration_s", "stops": [ { "lat","lng","from","to" } ], "gaps": [ { "from","to","filled_distance_m" } ], "polyline", "processing": false }`

### 11.5 Visits
`POST myroyaltrip/trips/{id}/visits` `{ "date": "2026-12-15", "place": "PT Sinar Rungkut Abadi", "result": "Presentasi proposal, klien minta revisi harga", "lat": …, "lng": …, "drive_id": "D-77" }` · `PUT …/visits/{visit_id}` · `DELETE …/visits/{visit_id}`

### 11.6 Report (phase 3)
`POST myroyaltrip/uploads` (multipart `file`, `kind=RECEIPT`) → `{ "upload_id": "U-901", "url": "…" }`

`POST myroyaltrip/trips/{id}/expenses`
```json
{ "category": "FUEL", "date": "2026-12-15", "amount": 350000, "description": null,
  "days": null, "rate": null,
  "fuel": { "litres": 35.0, "odometer_km": 48210 },
  "receipt_upload_id": "U-901" }
```
Categories: `LODGING, MEAL, POCKET, FUEL, TOLL, PARKING, OTHER`. `PUT`/`DELETE …/expenses/{expense_id}` while the report is editable.

`POST myroyaltrip/trips/{id}/route_reason` `{ "reason": "Tol Cipali ditutup di km 140, putar lewat Subang." }`

`GET myroyaltrip/trips/{id}/report` → Report
```json
{ "status": "DRAFT", "lines": [ Expense ], "totals": { "LODGING": 1200000, "FUEL": 1450000, "…": 0, "total": 3420000 },
  "advance_total": 750000, "balance": -2670000,
  "checks": { "gps_distance_m": 1968000, "odometer_distance_km": 1990, "claimed_litres": 210.5, "expected_litres": 196.8 },
  "flags": [ Flag ], "approvals": [ … ], "report_pdf_url": null,
  "can": { "edit": true, "submit": false }, "blocking": [ "ROUTE_REASON_REQUIRED" ] }
```
`POST myroyaltrip/trips/{id}/report/submit`

Flag: `{ "code": "FUEL_OVER_EXPECTED|ODOMETER_MISMATCH|ROUTE_OVER_LIMIT|GPS_GAP|MOCK_LOCATION", "severity": "WARN|INFO", "message": "Liter BBM 210,5 l, perkiraan dari GPS 196,8 l (+7%)", "data": { … } }` — message in Indonesian, ready to show.

### 11.7 Approvals (approver)
`GET myroyaltrip/approvals?kind=TRIP|REPORT&status=PENDING&page=1` → items with employee `{name, role, initials}`, trip summary, advance total, estimate, flags.
`POST myroyaltrip/approvals/{approval_id}` `{ "action": "APPROVE|REJECT", "note": "…" }` (REJECT needs a note).
Count for the tab badge: `GET myroyaltrip/approvals/count`.

### 11.8 Push notifications (FCM)
Uses the existing handler (`firebase_messaging_callbacks.dart`, which routes on `data.route`). Data payload:
```json
{ "route": "/business-trip/detail", "type": "TRIP_APPROVED|TRIP_REJECTED|REPORT_REJECTED|REPORT_APPROVED|SETTLED|APPROVAL_REQUEST",
  "trip_id": "T-0193", "approval_id": "A-551" }
```
`APPROVAL_REQUEST` uses `"route": "/approval"` and opens the Perjalanan Dinas tab. Title/body in Indonesian, set by backend.

### 11.9 Web admin (backend team, not the app)
Maintain the rate table (§7.7) and major-city list, number letters, acknowledge, edit advance/expense rates (keep original + edited + editor), record advance paid, review receipts, settle, km per litre, flag thresholds, route limit factor.

## 12. App architecture notes

- New module `lib/app/modules/business_trip/` with `data / domain / presentation` like `attendance` and `leave_summary`; approver tab added to `approval` module.
- `TripTracker` interface (start, stop, stream of points, resume) with `GeolocatorTripTracker` now; `TransistorTripTracker` if the spike fails.
- Local buffer: a small SQLite/Hive store for unsent points and the active drive (pick what the project already uses; builder's call).
- Android: foreground service type `location`, `ACCESS_BACKGROUND_LOCATION` requested only when the first drive starts, with an in-app explanation screen; battery-optimisation exemption prompt on Samsung.
- iOS: `NSLocationAlwaysAndWhenInUseUsageDescription`, `UIBackgroundModes: location`; App Store review note + demo video.
- Home widget: out of scope here (possible later: active drive card).
- Tests: unit tests for status rules UI mapping, buffer/upload idempotency, resume after kill; widget tests for form validation (dates, max 3 destinations, fuel advance hidden with allowance).

## 13. Open points left to the builder / backend (decided here unless changed)

- Q1 Start unlocked by Department Head approval alone; HR acknowledgment does not block. (My call.)
- Q2 Overseas / non-trackable trips skip phases' GPS parts entirely; report has no fuel checks.
- Q3 Makan and Uang Saku need no receipt (allowances); everything else does.
- Q4 Thresholds (fuel +25 %, odometer 15 %, gap 5 min, limit ×1.2) are backend settings.
- Q5 Datasering (long secondment) uses the same flow; tracking only for drives the employee starts.
- Q6 Foreign-currency receipts (Luar Negeri): the employee enters the rupiah amount (as charged or converted) and keeps the receipt photo; HR corrects in web admin if needed. The overseas meal + pocket allowance is shown in USD only and paid by HR (decided 2026-12-14).
- Q7 Offline drive start is supported (client UUID, §8.2 / §11.4).

## 14. Cost (approx., 400 trips / month)

Map display free; route estimates within Google's free 10,000 / month; Snap to Roads optional (≈ USD 0–100 / month; can be replaced by backend filtering); point storage < 100 MB / month; optional Transistor licence ≈ USD 500 one-time only if the spike fails.

## 15. Maps and team handoff (screens 03, 05, 06)

Added 2026-12-15. Figma: frames "03 · Route preview", "05 · Active drive", "06 · Trip summary" (group 52:1340 on page "Business Trip"). The Flutter screens exist; their map is still the drawn placeholder (`_MapPainter` in `bt_widgets.dart`) and data comes from `business_trip_dummy_repository.dart`. This section is what replaces both.

### 15.1 Map provider (decided)

Some employees use phones without Google Play (Huawei). The Google Maps SDK does not run there, and the attendance screen's current fallback (`tile.openstreetmap.org`) breaks OSM's tile usage policy for app traffic, so it is not used here.

Approaches considered:
- **A. Google Maps SDK on phones with Google Play; Google Map Tiles API (2D tiles) drawn by `flutter_map` on phones without. Chosen.** One vendor, one billing account, near-identical look. Costs a small backend endpoint and the required Google attribution.
- B. Self-hosted Indonesia vector tiles (Protomaps file on own storage) in `flutter_map`. No per-use cost, but hosting, periodic refresh and a vector-tile plugin; look differs from Google.
- C. No live map without Google Play: static map image (Maps Static API) on 03/06, drawn route on a plain background on 05. Least work; Huawei users cannot pan/zoom during a drive.
- Rejected outright: Huawei Map Kit (poorly maintained Flutter plugin); other vendors' free plans (most forbid business use).

Rules:
- The app picks the renderer once per screen using the same check attendance uses (`isGmsAvailable`, via `google_api_availability`). Both renderers take the same inputs: planned polyline (dashed), driven polyline (solid), start/end markers, current position, camera bounds. Put this behind one widget, e.g. `TripMap`, so screens don't know which renderer is in use.
- If the map cannot load at all (bad key, quota, no internet), screens 03/05/06 still show every number, the route title and the buttons; the map area shows a plain placeholder with "Peta tidak dapat dimuat". The map is never required to submit, drive or report.

### 15.2 Google Maps Platform setup (free tier)

Free tier is enough at ~400 trips/month (pricing as of 2026-12; re-check https://developers.google.com/maps/billing-and-pricing/pricing before go-live):

| Product | Called from | Free / month | Expected use |
|---|---|---|---|
| Maps SDK for Android / iOS (map display) | app | unlimited | — |
| Routes API — Compute Routes (estimate, §11.2) | backend only | 10,000 | ~400–1,500 |
| Places Autocomplete + Place Details ("Lokasi lain") | backend (proxy) | 10,000 each | low (session tokens) |
| Map Tiles API — 2D tiles (no-Google-Play phones) | app, session from backend | 100,000 | small: few users |
| Roads API — Snap to Roads | not used | — | backend filtering instead (§8.2) |

Setup (whoever owns the Google Cloud project):
- A billing account with a card is required even for free use. Set a **budget alert at USD 1** and a **daily quota per API** so usage cannot run past the free amount (when a quota is hit the API returns an error; §15.3/§15.4 cover that).
- **App key**: restricted to Android package + release/debug SHA-1 and the iOS bundle id; APIs: Maps SDK for Android, Maps SDK for iOS, Map Tiles API. The tile requests from `flutter_map` must send the Android restriction headers (`X-Android-Package`, `X-Android-Cert`) or the restricted key is refused.
- **Server key**: restricted to the backend's IP(s); APIs: Routes, Places, Geocoding. Never shipped in the app.
- iOS: no Maps key is set in the iOS app today (`AppDelegate` has no `GMSServices.provideAPIKey`). Add it before the iOS release.
- Attribution: on the `flutter_map` renderer, show the Google logo and the copyright text returned by the tile session/viewport call, as Google requires.

### 15.3 Mobile team (Flutter)

To build:
- `TripMap` widget (§15.1) with `GoogleMap` and `flutter_map` + Google 2D tiles. Decode the backend's encoded polylines (`google_polyline_algorithm` or equivalent); simplify long polylines (Douglas–Peucker, ~5 m tolerance) before drawing.
- Screen 03: map fitted to the whole route; numbers from `POST myroyaltrip/estimate`. Re-request only when origin, destinations, transport or local km change (debounced), not on every rebuild.
- Screen 05: camera follows the current position, and stops following once the user pans; a button re-centres. Driven polyline grows from the live point stream; planned route dashed.
- Screen 06: planned dashed vs. driven solid for all drives of the trip; figures and flags from the backend.
- `TripTracker` (`GeolocatorTripTracker`), local point buffer and uploader per §8.2 and §11.4.
- Android: foreground service (type `location`) with ongoing notification; background-location permission asked only at the first drive, after an in-app explanation; Samsung battery-optimisation exemption prompt.
- Tile session: ask the backend for a Map Tiles session token (§15.4), cache it until it expires, refresh on 401/403 once.

Edge and error cases:
- Location services off; permission denied; "while using the app" only (drive can start, but warn that tracking stops when the screen locks); Android "approximate location" chosen (block start, explain).
- App swiped from recents, phone reboot, app update during a drive → resume the active drive on next open and report the gap.
- No signal at drive start (client UUID), during the drive (buffer), or at end (queue the end call).
- Mock location → keep the points, mark `is_mock`.
- Points with accuracy > 50 m kept but excluded from the live km; ignore jumps implying > 200 km/h.
- Device clock changed during a drive → durations from a monotonic clock; timestamps still sent as recorded, backend decides.
- Drive crosses midnight or a time-zone line (WIB/WITA/WIT): show local time of the device, keep offsets in payloads.
- Logout during an active drive → block it with a message, or flush the buffer first (builder's call: block).
- Same employee on two phones → backend rejects a second open drive; show its message.
- Map failure, missing Google Play, expired tile session, quota exceeded → §15.1 fallback; never block the flow.
- Long trips (1,700+ km, thousands of points) → simplify before drawing; don't keep every point in widget state.
- Official km still processing (`processing: true`) → show "Sedang dihitung" and the app's preview km, refresh on open.
- Estimate failed or returned a fallback (`estimate_source: "STRAIGHT_LINE"`, §15.4) → show the figure with a note "Estimasi kasar, rute tidak tersedia".

### 15.4 Backend team (Laravel)

To build:
- Endpoints in §11 plus:
  - `GET myroyaltrip/places/autocomplete?q=&session=` and `GET myroyaltrip/places/{place_id}?session=` — proxy to Places with the server key; return `{ place_id, name, address, lat, lng }`.
  - `GET myroyaltrip/map-tiles/session` — creates a Map Tiles 2D session (roadmap, `id-ID`, region `ID`) and returns `{ session, expiry }`; cache it server-side and reuse it until shortly before expiry.
- Routes API via Laravel's HTTP client: timeout ~10 s, 1 retry on 5xx/timeout, field mask limited to distance, duration and polyline. Cache estimates (key: rounded coordinates + transport + round trip) for 30 days.
- Estimate response gains `estimate_source: "ROUTES_API" | "STRAIGHT_LINE"`.
- Drive processing as a queued job after `end` (and again if late points arrive): drop points with accuracy > 50 m and speed jumps > 200 km/h, sum distance (haversine), detect stops, fill gaps > 5 min with straight-line distance and flag them, build the simplified polyline, set `processing: false`.
- Points table: unique (`drive_id`, `seq`); insert with `insertOrIgnore` in chunks; index on `drive_id`. Expect < 100 MB / month.
- Home address geocoded once when HR sets it (Geocoding API), not on every request.
- Scheduled job: close drives with no points for 24 h (`ended_at` = last point time) and flag them.
- Thresholds (limit factor, gap minutes, accuracy, max speed, fuel and odometer tolerances) in config, not code (§13 Q4).
- Store times in UTC; return with the employee's offset.

Edge and error cases:
- Routes API error, timeout or quota exceeded → don't fail the submit: return straight-line distance × 1.3 with `estimate_source: "STRAIGHT_LINE"` and flag the trip for HR.
- No driving route (e.g. destination on another island) → return a clear message suggesting Kendaraan umum; don't fall back silently.
- Points batch arrives before the drive start, out of order, or twice → hold/merge by `seq`; respond with `accepted_up_to_seq`.
- `end` called twice → return the same drive. Late points after `end` → accept, re-run processing.
- A second open drive for the same employee → error with a message the app can show.
- More than 500 points in a call → 422.
- Rate-limit `estimate` and `places/*` per user (e.g. 30 / minute) so a bug in the app cannot burn the free quota.
- Places and Map Tiles quota exceeded → return an error with a user-readable message; the app keeps working without them (the user can still pick Rumah/Kantor).
