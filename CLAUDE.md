# Flightsim Companion

Kneeboard and flight planning app for flight simulators: plan and fly VFR and IFR flights. Slightly playful, but realistic. Covers everything a pilot needs to know, write down or plan during a flight.

The full roadmap (milestones M1–M7) lives in OpenChamber's project knowledge (plan "Flightsim Companion – Projektplan").

**Targets:** Android only, tablet first (portrait *and* landscape, like a real kneeboard), phones must be usable. Web is dropped for now (worldwide navdata is too big for the browser).

**Simulators:** through the desktop bridge (`bridge/`) on the simulator PC: X-Plane 12 now (its web API only listens on localhost), FlightGear and MSFS (SimConnect) later. The tablet pairs with the bridge once (QR code or six-digit code).

## API keys

- Users never enter keys. Public values (OAuth client ids for PKCE, e.g. ChartFox) are built in (`builtInChartFoxClient` in `core/service_credentials.dart`); **secret** app-owned keys (OpenAIP from M6) never go into the app – they stay on the key service (`server/keys`, Hono/TypeScript, Docker on `fsc-api.over-world.org` or Cloudflare Workers), which proxies those calls. `RemoteServiceConfig` (the `ServiceCredentials` implementation) may override public values from `GET /v1/config` and caches the answer. Dev override: `--dart-define=FSC_API_URL=...`. Tests pass `StaticServiceCredentials`.
- ChartFox is a public OAuth client (authorization code + PKCE, no secret), redirect `dev.flightsimcompanion:/oauth/chartfox` (caught by flutter_web_auth_2's `CallbackActivity`). Endpoints `https://api.chartfox.org/oauth/{authorize,token}`, API `/v2/airports/{icao}/charts`, `/v2/charts/{id}` (files: type 0 PDF, 1 image).
- Per-user tokens (ChartFox, bridge pairing) live in `flutter_secure_storage`.
- ChartFox terms: cache to save API calls (we do: index 7 days, files one AIRAC cycle), never pass charts on (no edit/export of `chartfox:` charts), always show "Chart data powered by ChartFox" linked to chartfox.org, nothing for real-world navigation.
- A feature whose service is unavailable is disabled with a hint, never crashes.

## Stack

- Flutter 3.47+, **`package:material_ui`** (decoupled Material) instead of `package:flutter/material.dart`; flex_color_scheme 9 requires it.
- Localizations: `AppLocalizations.delegate` + `GlobalMaterialLocalizations.delegates` from `material_ui`. Strings in `lib/l10n/app_en.arb` (template) and `app_de.arb`; no hardcoded UI text.
- State: provider + `ChangeNotifier`. Navigation: go_router with `StatefulShellRoute.indexedStack` (keeps tab state, e.g. running timers).
- Storage: drift (SQLite) for navdata and user data, shared_preferences for settings.
- Design: Material 3, followed closely. Light/dark, several accent colors. Clean, no decorative styling.

## Layout

- Pub workspace: the app is the root package; `packages/fsc_protocol` (sim data model `SimSnapshot`/`SimRadio`, bridge WebSocket protocol `BridgeMessage`, `PairingInfo` for the QR code) and `packages/fsc_xplane` (X-Plane web API client; `package:fsc_xplane/testing.dart` has `FakeXPlane`) are pure Dart libraries shared with the desktop bridge. Their tests use `flutter_test` (one resolution for the whole workspace, Flutter pins `test_api`)

- `bridge/` – desktop bridge (Flutter desktop, workspace member): `core/` is pure Dart and tested (`BridgeServer`: HTTP+WebSocket on 8090, `PairingStore`: 6-digit codes and hashed per-tablet tokens, `XPlaneAdapter` behind `SimAdapter`, `ProcedureSource`: CIFP + fix positions); `app/` is the window (`BridgeController`, mDNS via bonsoir, autostart). Tray and window use the native APIs of tray_manager 0.8 / window_manager 0.6 (not `legacy.dart`); on Linux the tray reports no clicks, the menu opens the window
- `lib/core/` – nav math (great circle, wind triangle), units, morse, theme, settings, router
- `lib/data/db/` – drift tables and database (`database.g.dart` is generated)
- `lib/data/navdata/` – OurAirports CSV parser and importer
- `lib/core/navlog.dart` – navlog computation; `core/e6b.dart` – flight computer formulas; `core/runways.dart` – runway ends, wind components, suggestion; `core/quantities.dart` – unit conversions; `core/fuel_plan.dart` – fuel plan (VFR/IFR reserves); `core/weight_balance.dart` – loading, CG and envelope check; `core/clearance.dart` – CRAFT clearance and English readback; `core/descent.dart` – live TOD and required vertical speed (VFR/IFR targets); `core/holding.dart` – holding entry sector, wind-corrected headings and outbound time; `core/flight_tracking.dart` – flight events from sim snapshots, waypoint passage, leg progress; `core/wmm/` – magnetic variation (all pure and tested)
- `lib/data/repositories/` – queries used by the UI
- `packages/fsc_xplane/` – X-Plane web API: `XPlaneClient` (REST: capabilities, dataref ids by name), `XPlaneLiveSession` (WebSocket subscribe at 10 Hz, radio writes), `XPlaneDatarefs` (names, units, decoding into `SimSnapshot`). Dataref ids change per X-Plane session; resolve by name on every connect
- `lib/data/sim/` – `BridgeTokenStore` (pairing token in flutter_secure_storage; tests use `MemoryBridgeTokenStore`). The app talks to simulators only through the desktop bridge (`BridgeClient` in fsc_protocol); bridge address/name are in `SettingsController` (`bridgeHost`, `bridgePort`, `bridgeName`, `bridgePairing`). Pairing UI: `features/settings/bridge_pairing_screen.dart` (mDNS discovery, QR via mobile_scanner, manual)
- `lib/data/charts/` – `ChartFileAccess` (file picker + PDF/image rendering via pdfrx), category/name guessing from file names; files live in `<app support>/charts`, rows in `Charts`, ink in `ChartAnnotations` (per page, per flight or general)
- `lib/data/simbrief/` – `SimbriefClient` (latest OFP by username/pilot ID, no key) and `SimbriefOfp` parser (JSON from XML: strings, `{}` for empty, single object instead of list; fuel converted to kg). `FlightRepository.importOfp` builds an IFR flight: waypoints with `via`, own `tasKt`/`fuelFlowLph` per leg (navlog uses them over the aircraft's cruise values), `Flights.ofp` = `OfpSummary` JSON; matches or creates the aircraft profile
- `lib/data/procedures/` – `ProcedureRepository`: an airport's CIFP procedures plus fix positions from the bridge (`GET /v1/procedures/{ICAO}` with the bridge token), cached in `ProcedureCache` for offline use; `procedureWaypoints` turns legs into route waypoints (`via` = procedure ident, constraints in `notes`), `FlightRepository.applyProcedures` replaces them in the route. Parser in `core/cifp.dart` (X-Plane 1101 format; selection in `Flights.procedures`)
- `lib/data/chartfox/` – `ChartFoxAuth` (PKCE login, token refresh, `MemoryChartFoxTokenStore` for tests) and `ChartFoxRepository` (chart index per airport cached in `ChartFoxIndex`; `open` downloads into the normal `Charts` table with `source = chartfox:<id>` and swaps the file after 28 days, keeping ink). UI: `features/charts/chartfox_section.dart`, account in settings
- `lib/data/weather/` – METAR/TAF models and `WeatherRepository` (aviationweather.gov, offline cache table)
- `lib/features/<feature>/` – screens and controllers: `plan` (flights, route editor, navlog table, runway selector, fuel and W&B panels), `e6b` (calculators), `kneeboard` (`KneeboardController`: active flight, times, stopwatch), `fly` (kneeboard UI; `ClearanceCard` for IFR, stored in `Flights.clearance`), `notes` (stylus notepad), `weather` (`WeatherController` shares reports app-wide, `WeatherCard`), `charts` (`ChartsList`, import dialog, `ChartViewerScreen` at `/charts/:id?flight=`), `sim` (`SimController`: connection to the paired bridge with auto-reconnect, states off/connecting/unreachable/unpaired/noSim/waitingForFlight/connected; `SimFlightTracker`: drives the kneeboard from `core/flight_tracking.dart` events, records touchdown and track), `logbook` (entries written on block on by `KneeboardController`), `onboarding`, `settings`, `airports`, `aircraft`, `navdata`
- `lib/widgets/` – shared widgets
- `lib/app_scope.dart` – all providers; used by `main.dart` and widget tests

## Conventions

- Internal units: knots, feet, litres, kilograms. Convert only for display (`core/units.dart`).
- Directions: true internally; convert to magnetic with `magneticVariation()` (WMM2025, `core/wmm/`, valid until 2030 – replace coefficients with WMM2030 then). Never use OurAirports' `magnetic_variation_deg`, it is decades old.
- Navigation destinations: Plan, Fly, E6B, Logbook, Settings (max. 5 for the phone NavigationBar). Aircraft profiles live under Plan (`/plan/aircraft`).
- Layout breakpoint: `width >= 600` → NavigationRail, else NavigationBar. Every screen must work at 360 px wide and in both tablet orientations.
- Stylus input: a stylus always draws (inverted end / button erases); a finger draws only with the "draw with finger" setting, otherwise it scrolls/zooms. Only one pointer is tracked so a palm can't scribble. On charts a finger always pans/zooms; the stylus claims its pointer via an `EagerGestureRecognizer`. Notepad pages and chart ink use 1000-unit-wide page coordinates and palette indices (not ARGB) so ink adapts to dark mode.
- Widget tests never hit the network: pass `httpClient: fakeWeatherClient()` (test/fixtures.dart) to `AppScope`; it also serves a SimBrief OFP for user `pilot` (`test/simbrief/ofp_fixture.dart`) and made-up procedures for EDFE/EDFZ (`test/procedures/cifp_fixture.dart`; never commit real CIFP data, it is licensed); `pumpApp(..., chartFox: FakeChartFox())` adds a made-up ChartFox (`test/chartfox/chartfox_fixture.dart`). Charts: pass `chartFiles: FakeChartFiles()` (no platform picker, no PDFium) and a temp `chartsDirectory`. Simulator: pass `simConnector` returning a `FakeSimSession` and `bridgeTokens: MemoryBridgeTokenStore(...)`; protocol tests use `FakeBridge` (`package:fsc_protocol/testing.dart`) and `FakeXPlane` (`package:fsc_xplane/testing.dart`, bridge side), real HTTP+WebSocket servers on localhost. Spinners that never stop (e.g. bridge search) break `pumpAndSettle`; use fixed pumps there.
- Widget tests with drift: call `unmount` (pump an empty widget + short pumps) at the end, and run DB work inside `tester.runAsync`; see `test/screens_test.dart`.

## Commands

```sh
dart run build_runner build   # after changing drift tables
python3 tool/arb_add.py x.json # add strings to both .arb files (see script header)
flutter gen-l10n              # after changing .arb files
flutter analyze && flutter test
for p in packages/*/; do (cd $p && flutter test); done   # package tests
(cd bridge && flutter test)                               # bridge core
(cd server/keys && npm test)                             # key service
```

## Pitfalls

- Workspace: one dependency resolution for app, bridge and packages. A version conflict (e.g. `win32` via `launch_at_startup` vs `wakelock_plus`) blocks everything – prefer small own code over another package.
- drift_dev skips `database.g.dart` *silently* when `database.dart` contains something it can't handle (e.g. a top-level record-list constant). If the file is missing after `build_runner`, simplify `database.dart`, `rm -rf .dart_tool/build` and rebuild.
- `Radio` is taken by Material; the sim radio type is `SimRadio`.
- `flutter_test` disables shadows and draws them as hard black outlines – not a real styling issue in screenshots.

## Data sources

- OurAirports (public domain): airports, runways, frequencies, navaids – downloaded in-app from `davidmegginson.github.io/ourairports-data`.
- aviationweather.gov (no key): METAR/TAF JSON. Airports without METAR use the nearest station within 40 NM (bbox query). METAR wind is true; only a station within 5 NM counts as local wind for runway choice.
- Later: OpenAIP (airspaces, API key), SimBrief API (IFR OFP), X-Plane CIFP/earth_awy.dat (IFR procedures).
