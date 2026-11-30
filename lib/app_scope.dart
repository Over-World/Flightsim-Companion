import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/service_credentials.dart';
import 'data/chartfox/chartfox_auth.dart';
import 'data/chartfox/chartfox_repository.dart';
import 'core/settings.dart';
import 'data/charts/chart_document.dart';
import 'data/db/database.dart';
import 'data/navdata/navdata_importer.dart';
import 'data/repositories/aircraft_repository.dart';
import 'data/repositories/charts_repository.dart';
import 'data/repositories/flight_repository.dart';
import 'data/repositories/logbook_repository.dart';
import 'data/repositories/navdata_repository.dart';
import 'data/repositories/notes_repository.dart';
import 'features/kneeboard/kneeboard_controller.dart';
import 'features/kneeboard/screen_awake_keeper.dart';
import 'data/weather/weather_repository.dart';
import 'data/procedures/procedure_repository.dart';
import 'data/sim/bridge_token_store.dart';
import 'data/simbrief/simbrief_client.dart';
import 'features/navdata/navdata_controller.dart';
import 'features/sim/sim_controller.dart';
import 'features/sim/sim_flight_tracker.dart';
import 'features/weather/weather_controller.dart';

/// All app-wide services and controllers, shared by `main` and tests.
class AppScope extends StatelessWidget {
  AppScope({
    super.key,
    required this.db,
    required this.prefs,
    required this.settings,
    required this.child,

    /// Service configuration; by default from the key service.
    ServiceCredentials? credentials,

    /// Where the ChartFox login lives; tests pass a memory store.
    ChartFoxTokenStore chartFoxTokens = const SecureChartFoxTokenStore(),

    /// Opens the ChartFox login; tests pass a fake.
    WebAuthenticate? chartFoxLogin,

    /// Shared HTTP client for online services; tests pass a fake.
    http.Client? httpClient,

    /// Where imported charts are stored; tests pass a temp directory.
    Future<Directory> Function()? chartsDirectory,
    this.chartFiles = const ChartFileAccess(),

    /// Opens simulator sessions through the bridge; tests pass a fake.
    this.simConnector = connectBridge,

    /// Where the bridge token lives; tests pass a `MemoryBridgeTokenStore`.
    this.bridgeTokens = const SecureBridgeTokenStore(),

    /// Turns "keep the screen on" on or off; tests pass a fake.
    this.setScreenAwake,
  }) : aircraft = AircraftRepository(db),
       navdata = NavdataRepository(db),
       flights = FlightRepository(db),
       notes = NotesRepository(db),
       logbook = LogbookRepository(db),
       charts = ChartsRepository(db, directory: chartsDirectory),
       weather = WeatherRepository(db, client: httpClient),
       simbrief = SimbriefClient(client: httpClient),
       procedures = ProcedureRepository(db, client: httpClient),
       credentials =
           credentials ?? RemoteServiceConfig(prefs, client: httpClient) {
    chartFoxAuth = ChartFoxAuth(
      config: this.credentials,
      store: chartFoxTokens,
      client: httpClient,
      authenticate: chartFoxLogin,
    );
    chartFox = ChartFoxRepository(db, chartFoxAuth, charts, client: httpClient);
  }

  final AppDatabase db;
  final SharedPreferences prefs;
  final SettingsController settings;
  final ServiceCredentials credentials;
  late final ChartFoxAuth chartFoxAuth;
  late final ChartFoxRepository chartFox;
  final AircraftRepository aircraft;
  final NavdataRepository navdata;
  final FlightRepository flights;
  final NotesRepository notes;
  final LogbookRepository logbook;
  final SimConnector simConnector;
  final BridgeTokenStore bridgeTokens;
  final Future<void> Function(bool on)? setScreenAwake;
  final ChartsRepository charts;
  final ChartFileAccess chartFiles;
  final WeatherRepository weather;
  final SimbriefClient simbrief;
  final ProcedureRepository procedures;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: db),
        ListenableProvider<ServiceCredentials>.value(value: credentials),
        ChangeNotifierProvider.value(value: chartFoxAuth),
        Provider.value(value: chartFox),
        Provider.value(value: aircraft),
        Provider.value(value: navdata),
        Provider.value(value: flights),
        Provider.value(value: notes),
        Provider.value(value: logbook),
        Provider.value(value: charts),
        Provider.value(value: chartFiles),
        Provider.value(value: simbrief),
        Provider.value(value: procedures),
        Provider<BridgeTokenStore>.value(value: bridgeTokens),
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider(
          create: (_) => NavdataController(
            importerFactory: () => NavdataImporter(db),
            repository: navdata,
            settings: settings,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              WeatherController(repository: weather, navdata: navdata),
        ),
        ChangeNotifierProvider(
          create: (_) => KneeboardController(
            prefs: prefs,
            flights: flights,
            navdata: navdata,
            logbook: logbook,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => SimController(
            settings: settings,
            tokens: bridgeTokens,
            connector: simConnector,
          ),
        ),
        Provider(
          lazy: false,
          create: (context) => SimFlightTracker(
            sim: context.read<SimController>(),
            kneeboard: context.read<KneeboardController>(),
            settings: settings,
          ),
          dispose: (_, tracker) => tracker.dispose(),
        ),
        Provider(
          lazy: false,
          create: (context) {
            final kneeboard = context.read<KneeboardController>();
            return switch (setScreenAwake) {
              final set? => ScreenAwakeKeeper(
                settings: settings,
                kneeboard: kneeboard,
                setAwake: set,
              ),
              null => ScreenAwakeKeeper(
                settings: settings,
                kneeboard: kneeboard,
              ),
            };
          },
          dispose: (_, keeper) => keeper.dispose(),
        ),
      ],
      child: child,
    );
  }
}
