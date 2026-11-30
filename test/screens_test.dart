import 'dart:io';

import 'package:drift/native.dart';
import 'package:flightsim_companion/app.dart';
import 'package:flightsim_companion/app_scope.dart';
import 'package:flightsim_companion/core/router.dart';
import 'package:flightsim_companion/core/settings.dart';
import 'package:flightsim_companion/data/charts/chart_document.dart';
import 'package:flightsim_companion/data/db/database.dart';
import 'package:flightsim_companion/data/repositories/aircraft_repository.dart';
import 'package:flightsim_companion/data/sim/bridge_token_store.dart';
import 'package:flightsim_companion/data/repositories/charts_repository.dart';
import 'package:flightsim_companion/data/repositories/flight_repository.dart';
import 'package:flightsim_companion/features/charts/chart_ink_layer.dart';
import 'package:flightsim_companion/features/charts/charts_list.dart';
import 'package:flightsim_companion/features/notes/stroke.dart';
import 'package:flightsim_companion/features/sim/sim_widgets.dart';
import 'package:flightsim_companion/features/kneeboard/kneeboard_controller.dart';
import 'package:flightsim_companion/core/service_credentials.dart';
import 'package:flightsim_companion/data/chartfox/chartfox_auth.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fsc_protocol/testing.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fsc_protocol/fsc_protocol.dart';

import 'chartfox/chartfox_fixture.dart';
import 'fixtures.dart';

const sizes = {
  'phone': Size(360, 740),
  'tablet portrait': Size(800, 1280),
  'tablet landscape': Size(1280, 800),
};

void main() {
  late AppDatabase db;
  late int flightId;
  late Directory chartsDir;
  late FakeChartFiles chartFiles;
  late FakeSimSession simSession;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'language': 'en',
      'onboardingCompleted': true,
    });
    db = AppDatabase(NativeDatabase.memory());
    chartsDir = Directory.systemTemp.createTempSync('fsc_charts');
    chartFiles = FakeChartFiles();
    simSession = FakeSimSession();
  });

  tearDown(() async {
    await db.close();
    chartsDir.deleteSync(recursive: true);
  });

  Future<GoRouter> pumpApp(
    WidgetTester tester,
    Size size, {
    FakeChartFox? chartFox,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await AircraftRepository(db).seedDefaults();
      await insertNavdataFixtures(db);
      flightId = await createFixtureFlight(FlightRepository(db));
    });
    final prefs = await SharedPreferences.getInstance();
    final settings = SettingsController(prefs);
    final router = createRouter(settings);
    await tester.pumpWidget(
      AppScope(
        db: db,
        prefs: prefs,
        settings: settings,
        httpClient: fakeWeatherClient(chartFox: chartFox),
        credentials: chartFox == null
            ? StaticServiceCredentials()
            : StaticServiceCredentials(chartFox: chartFoxClient),
        chartFoxTokens: MemoryChartFoxTokenStore(),
        chartFoxLogin: chartFox?.login,
        chartsDirectory: () async => chartsDir,
        chartFiles: chartFiles,
        simConnector: (_) async => simSession,
        bridgeTokens: MemoryBridgeTokenStore('token'),
        child: FlightsimCompanionApp(router: router),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump(const Duration(milliseconds: 10));
  }

  /// Lets drift queries complete on the real event loop.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  for (final MapEntry(key: name, value: size) in sizes.entries) {
    testWidgets('flight list and editor on $name', (tester) async {
      final router = await pumpApp(tester, size);
      await settle(tester);
      expect(find.text('EDFE → EDFZ'), findsOneWidget);

      router.go('/plan/flights/$flightId');
      await settle(tester);
      Finder inRoute(String text) => find.descendant(
        of: find.byType(ReorderableListView),
        matching: find.text(text),
      );
      expect(inRoute('FFM'), findsNWidgets(1));

      // Add a second FFM via the waypoint dialog.
      await tester.tap(find.text('Add waypoint'));
      await tester.pumpAndSettle();
      expect(find.text('Radial/DME'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'FFM');
      await tester.pump(const Duration(milliseconds: 300));
      await settle(tester);
      await tester.tap(find.text('Frankfurt · VOR-DME'));
      await tester.pumpAndSettle();
      await settle(tester);
      final route = await tester.runAsync(
        () => FlightRepository(db).loadFlight(flightId),
      );
      expect(route!.waypoints.where((w) => w.ident == 'FFM'), hasLength(2));
      expect(tester.takeException(), isNull);
      if (size.width < 1000) {
        await tester.tap(find.text('Navlog'));
        await settle(tester);
      }
      expect(find.text('Total'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('SimBrief import on $name', (tester) async {
      final router = await pumpApp(tester, size);
      await settle(tester);
      final settings = tester
          .element(find.byType(Scaffold).first)
          .read<SettingsController>();

      // Without a username the dialog points to the settings.
      await tester.tap(find.byTooltip('Import from SimBrief'));
      await tester.pumpAndSettle();
      expect(find.textContaining('SimBrief username'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await settings.setSimbriefUsername('nobody');
      await tester.tap(find.byTooltip('Import from SimBrief'));
      await settle(tester);
      expect(find.text('SimBrief reports: Error: Unknown UserID'), findsOne);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await settings.setSimbriefUsername('pilot');
      await tester.tap(find.byTooltip('Import from SimBrief'));
      await settle(tester);
      expect(find.text('DLH100'), findsOneWidget);
      expect(find.text('EDDF (25C) → EDDM (26R)'), findsOneWidget);
      expect(find.text('FL260'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Import'));
      await settle(tester);
      await settle(tester);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        startsWith('/plan/flights/'),
      );
      await tester.scrollUntilVisible(
        find.textContaining('T163 · DINKELSBUHL'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ReorderableListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.textContaining('T163 · DINKELSBUHL'), findsOneWidget);
      if (size.width < 1000) {
        await tester.tap(find.text('Navlog'));
        await settle(tester);
      }
      expect(find.text('VIA'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // A second import of the same OFP offers the existing flight.
      router.go('/plan');
      await settle(tester);
      await tester.tap(find.byTooltip('Import from SimBrief'));
      await settle(tester);
      expect(find.text('Open flight'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await unmount(tester);
    });

    testWidgets('kneeboard on $name', (tester) async {
      final router = await pumpApp(tester, size);
      final context = tester.element(find.byType(Scaffold).first);
      await tester.runAsync(
        () => context.read<KneeboardController>().open(flightId),
      );
      router.go('/fly');
      await settle(tester);
      expect(find.text('Off block'), findsWidgets);

      await tester.tap(find.widgetWithText(FilledButton, 'Off block'));
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Takeoff'));
      await settle(tester);
      expect(find.text('Over FFM'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('114.20'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView).first,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('114.20'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('E6B on $name', (tester) async {
      final router = await pumpApp(tester, size);
      router.go('/e6b');
      await settle(tester);
      if (size.width < 840) {
        await tester.tap(find.text('Wind triangle'));
        await tester.pumpAndSettle();
      }
      // Wind triangle: TC 090, TAS 100, wind 360/20 → WCA -12, GS 98.
      final fields = find.descendant(
        of: find.byType(Card).first,
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.at(0), '90');
      await tester.enterText(fields.at(1), '100');
      await tester.enterText(fields.at(2), '360');
      await tester.enterText(fields.at(3), '20');
      await tester.pump();
      expect(find.text('-12°'), findsOneWidget);
      expect(find.text('078°'), findsWidgets);
      expect(find.text('98 kt'), findsOneWidget);

      // Search narrows the index; values survive switching calculators.
      if (size.width < 840) {
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }
      await tester.enterText(find.byType(TextField).first, 'TOD');
      await tester.pumpAndSettle();
      expect(find.text('Descent planning'), findsOneWidget);
      expect(find.text('Fuel'), findsNothing);
      await tester.tap(find.text('Descent planning'));
      await tester.pumpAndSettle();
      expect(find.text('Top of descent before'), findsOneWidget);
      if (size.width < 840) {
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }
      await tester.enterText(find.byType(TextField).first, '');
      await tester.pumpAndSettle();
      expect(find.text('Recently used'), findsOneWidget);
      await tester.tap(find.text('Wind triangle').last);
      await tester.pumpAndSettle();
      expect(find.text('98 kt'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('E6B holding on $name', (tester) async {
      final router = await pumpApp(tester, size);
      router.go('/e6b');
      await settle(tester);
      await tester.enterText(find.byType(TextField).first, 'teardrop');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Holding'));
      await tester.pumpAndSettle();
      final card = find.ancestor(
        of: find.text('Inbound course'),
        matching: find.byType(Card),
      );
      final fields = find.descendant(
        of: card,
        matching: find.byType(TextField),
      );
      // Inbound 360, right turns, arriving on 145 from the north-west.
      await tester.enterText(fields.at(0), '360');
      await tester.enterText(fields.at(1), '145');
      await tester.enterText(fields.at(2), '120');
      await tester.pump();
      expect(find.text('Teardrop'), findsOneWidget);
      expect(find.text('150°'), findsOneWidget);
      expect(find.text('1:00'), findsNWidgets(2));
      await tester.tap(find.text('Left turns'));
      await tester.pump();
      expect(find.text('Parallel'), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('E6B takes values from the active flight on $name', (
      tester,
    ) async {
      final router = await pumpApp(tester, size);
      final context = tester.element(find.byType(Scaffold).first);
      await tester.runAsync(
        () => context.read<KneeboardController>().open(flightId),
      );
      router.go('/e6b');
      await settle(tester);
      await tester.tap(find.text('From flight'));
      await settle(tester);
      if (size.width < 840) {
        await tester.tap(find.text('Wind triangle'));
        await tester.pumpAndSettle();
      }
      // C172 cruise TAS lands in the wind triangle.
      expect(find.widgetWithText(TextField, '115'), findsWidgets);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('aircraft profiles live under Plan on $name', (tester) async {
      await pumpApp(tester, size);
      await tester.tap(find.byTooltip('Aircraft'));
      await settle(tester);
      expect(find.text('Cessna 172 SP'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('runway selection on $name', (tester) async {
      final router = await pumpApp(tester, size);
      await tester.runAsync(
        () => FlightRepository(db).updateFlight(
          flightId,
          const FlightsCompanion(
            windDirection: Value(300),
            windSpeedKt: Value(20),
          ),
        ),
      );
      router.go('/plan/flights/$flightId');
      await settle(tester);
      expect(find.text('Expected runways'), findsOneWidget);
      expect(find.text('Most headwind: 26'), findsNWidgets(2));

      await tester.tap(find.widgetWithText(ChoiceChip, '26').first);
      await settle(tester);
      expect(find.textContaining('Pattern 1380 ft'), findsOneWidget);
      // C172: 15 kt demonstrated; 20 kt at 36° gives 12 kt – no warning.
      expect(find.textContaining('Crosswind above'), findsNothing);

      await tester.tap(find.widgetWithText(ChoiceChip, '08').first);
      await settle(tester);
      expect(find.textContaining('Tailwind –'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('weather tab and use wind on $name', (tester) async {
      final router = await pumpApp(tester, size);
      router.go('/plan/flights/$flightId');
      await settle(tester);
      await tester.ensureVisible(find.text('Weather'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weather'));
      await settle(tester);
      await settle(tester);
      // EDFE has no METAR of its own: nearest station EDDF.
      expect(find.textContaining('Nearest report EDDF'), findsWidgets);
      expect(find.text('989'), findsWidgets);
      await tester.tap(find.text('Use wind 220° / 17 kt').first);
      await settle(tester);
      final flight = await tester.runAsync(
        () => FlightRepository(db).loadFlight(flightId),
      );
      expect(flight!.flight.windDirection, 220);
      expect(flight.flight.windSpeedKt, 17);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('fuel plan and weight & balance on $name', (tester) async {
      final router = await pumpApp(tester, size);
      router.go('/plan/flights/$flightId');
      await settle(tester);
      Future<void> openTab(String label) async {
        await tester.ensureVisible(find.text(label).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).first);
        await settle(tester);
      }

      await openTab('Fuel');
      // The breakdown is built below the inputs; bring rows into view
      // directly instead of dragging (the drag point can hit a text field).
      Future<void> reveal(String text) async {
        await tester.ensureVisible(find.text(text, skipOffstage: false));
        await tester.pumpAndSettle();
        expect(find.text(text), findsOneWidget);
      }

      await reveal('Fuel plan');
      await reveal('Final reserve 30 min');
      // C172: 4 L taxi + trip + 17 L reserve, planned as required.
      await reveal('+0.0 L');

      await openTab('W&B');
      expect(find.text('Loading'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Pilot & front passenger'),
        '160',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      final f = await tester.runAsync(
        () => FlightRepository(db).loadFlight(flightId),
      );
      expect(f!.loadsKg[0], 160);
      expect(f.weightBalance!.ok, isTrue);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('ChartFox charts on $name', (tester) async {
      final fox = FakeChartFox();
      final router = await pumpApp(tester, size, chartFox: fox);
      chartFiles.image = await tester.runAsync(
        () => createTestImage(width: 60, height: 80),
      );
      router.go('/plan/flights/$flightId');
      await settle(tester);
      await tester.ensureVisible(find.text('Charts').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Charts').first);
      await settle(tester);

      // One sign-in button per airport.
      final signIn = find.widgetWithText(TextButton, 'Sign in');
      expect(signIn, findsNWidgets(2));
      await tester.ensureVisible(signIn.first);
      await tester.pumpAndSettle();
      await tester.tap(signIn.first);
      await settle(tester);
      await settle(tester);
      expect(find.text('Chart data powered by ChartFox'), findsWidgets);
      // EDFE: two airport charts and one ground chart; EDFZ unknown.
      expect(find.textContaining('ChartFox has no charts for EDFZ'), findsOne);
      final ground = find.textContaining('Ground & parking (1)');
      await tester.ensureVisible(ground);
      await tester.pumpAndSettle();
      await tester.tap(ground);
      await tester.pumpAndSettle();
      expect(find.text('AD 2 EDFE 2-1'), findsOneWidget);
      await tester.tap(find.text('Aerodrome Chart'));
      for (var i = 0; i < 6; i++) {
        await settle(tester);
      }
      // The viewer, with ChartFox's credit instead of the category.
      expect(find.textContaining('Page 1 of'), findsOneWidget);
      expect(find.text('Aerodrome Chart'), findsWidgets);
      expect(find.text('Chart data powered by ChartFox'), findsOneWidget);
      expect(tester.takeException(), isNull);

      router.go('/settings');
      await settle(tester);
      await tester.pumpAndSettle();
      final account = find.text('Signed in as Test Pilot');
      await tester.scrollUntilVisible(
        account,
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(account, findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('chart import, viewer and ink on $name', (tester) async {
      final router = await pumpApp(tester, size);
      chartFiles.image = await tester.runAsync(
        () => createTestImage(width: 60, height: 80),
      );
      chartFiles.next = [
        PickedChartFile('EDFE_VFR.png', () => Stream.value([1, 2, 3])),
        PickedChartFile('EDFZ ILS 26.pdf', () => Stream.value([4, 5])),
      ];
      router.go('/plan/flights/$flightId');
      await settle(tester);
      await tester.ensureVisible(find.text('Charts').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Charts').first);
      await settle(tester);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(ChartsList),
          matching: find.text('Departure · EDFE'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(TextButton, 'Import').first);
      await tester.pumpAndSettle();
      expect(find.text('Import charts (2)'), findsOneWidget);
      // Category and airport guessed from the file names.
      expect(find.text('VFR chart'), findsOneWidget);
      expect(find.text('Approach'), findsOneWidget);
      expect(find.text('EDFZ'), findsWidgets);
      await tester.tap(find.widgetWithText(FilledButton, 'Import'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        await settle(tester);
      }
      expect(find.text('2 of 2 charts imported'), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
          .removeCurrentSnackBar();
      final charts = await tester.runAsync(() => db.select(db.charts).get());
      expect(
        {for (final c in charts!) c.name: (c.airportIdent, c.category)},
        {
          'EDFE VFR': ('EDFE', ChartCategory.vfr),
          'EDFZ ILS 26': ('EDFZ', ChartCategory.approach),
        },
      );
      expect(find.text('EDFE VFR'), findsOneWidget);

      await tester.tap(find.text('EDFE VFR'));
      for (var i = 0; i < 4; i++) {
        await settle(tester);
      }
      expect(find.byType(RawImage), findsOneWidget);
      expect(find.text('Page 1 of 2'), findsOneWidget);

      // A stylus draws, a finger only pans.
      final page = tester.getCenter(find.byType(ChartInkLayer));
      final pen = await tester.startGesture(
        page,
        kind: PointerDeviceKind.stylus,
      );
      for (var i = 0; i < 5; i++) {
        await pen.moveBy(const Offset(10, 6));
        await tester.pump();
      }
      await pen.up();
      await tester.drag(find.byType(ChartInkLayer), const Offset(-40, 30));
      await settle(tester);
      final chartId = charts.firstWhere((c) => c.name == 'EDFE VFR').id;
      final ink = await tester.runAsync(
        () => ChartsRepository(db).annotations(chartId, flightId),
      );
      expect(Stroke.decodeAll(ink![0]!), hasLength(1));

      await tester.tap(find.byTooltip('Night mode'));
      await tester.tap(find.byTooltip('Next page'));
      await settle(tester);
      expect(find.text('Page 2 of 2'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // The kneeboard links the flight's charts.
      final context = tester.element(find.byType(Scaffold).first);
      await tester.runAsync(
        () => context.read<KneeboardController>().open(flightId),
      );
      router.go('/fly');
      await settle(tester);
      await tester.scrollUntilVisible(
        find.widgetWithText(ActionChip, 'EDFZ ILS 26'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.widgetWithText(ActionChip, 'EDFE VFR'), findsOneWidget);
      await settle(tester);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('pairing with the bridge on $name', (tester) async {
      final bridge = (await tester.runAsync(FakeBridge.start))!;
      final router = await pumpApp(tester, size);
      router.go('/settings');
      await settle(tester);
      final settings = tester
          .element(find.byType(Scaffold).first)
          .read<SettingsController>();
      expect(settings.isPaired, isFalse);
      final pairButton = find.text('Pair with bridge');
      await tester.scrollUntilVisible(
        pairButton,
        200,
        scrollable: find
            .ancestor(
              of: find.text('General'),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.ensureVisible(pairButton);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(pairButton);
      // The search spinner never settles.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Scan QR code'), findsOneWidget);

      Future<void> pair(String code) async {
        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), '127.0.0.1');
        await tester.enterText(fields.at(1), '${bridge.port}');
        await tester.enterText(fields.at(2), code);
        await tester.dragUntilVisible(
          find.text('Pair'),
          find.byType(ListView).last,
          const Offset(0, -150),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('Pair'));
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump(const Duration(milliseconds: 30));
        }
      }

      await pair('000000');
      expect(find.textContaining('Wrong or expired code'), findsOneWidget);
      await pair('123 456');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(settings.isPaired, isTrue);
      expect(settings.bridgeName, 'Simpit');
      expect(settings.bridgePort, bridge.port);
      final tokens = tester
          .element(find.byType(Scaffold).first)
          .read<BridgeTokenStore>();
      expect(await tester.runAsync(tokens.read), FakeBridge.newToken);
      expect(bridge.paired, ['Flightsim Companion']);
      expect(find.text('Paired with Simpit'), findsOneWidget);
      expect(find.text('Pair again'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmount(tester);
      await tester.runAsync(bridge.stop);
    });

    testWidgets('IFR procedures on $name', (tester) async {
      SharedPreferences.setMockInitialValues({
        'language': 'en',
        'onboardingCompleted': true,
        'bridgeHost': '127.0.0.1',
      });
      final router = await pumpApp(tester, size);
      await tester.runAsync(
        () => FlightRepository(db).updateFlight(
          flightId,
          const FlightsCompanion(
            rules: Value(FlightRules.ifr),
            departureRunway: Value('26'),
            arrivalRunway: Value('26'),
          ),
        ),
      );
      router.go('/plan/flights/$flightId');
      await settle(tester);
      await tester.tap(find.text('Procedures'));
      await settle(tester);
      await settle(tester);

      Future<void> choose(String label, String item) async {
        final field = find.widgetWithText(
          DropdownButtonFormField<String?>,
          label,
        );
        await tester.ensureVisible(field);
        await tester.pumpAndSettle();
        await tester.tap(field);
        await tester.pumpAndSettle();
        await tester.tap(find.text(item).last);
        await settle(tester);
      }

      // Only the SID for runway 26 is offered.
      await choose('SID', 'TESTD1E');
      expect(find.text('TESTE1E'), findsNothing);
      expect(find.text('≤180 kt  ↻'), findsOneWidget);
      await choose('Approach', 'ILS Z 26  (I26Z)');
      await choose('Transition', 'ZF500');
      expect(find.text('Missed approach'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final apply = find.text('Insert into route');
      await tester.scrollUntilVisible(
        find.textContaining('AIRAC 2611'),
        200,
        scrollable: find
            .ancestor(
              of: find.text('Missed approach'),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.ensureVisible(apply);
      await tester.pumpAndSettle();
      await tester.tap(apply);
      await settle(tester);
      final route = await tester.runAsync(
        () => FlightRepository(db).loadFlight(flightId),
      );
      expect(
        [for (final w in route!.waypoints) w.ident],
        ['EDFE', 'EF100', 'FFM', 'ZF500', 'ZF510', 'ZF520', 'EDFZ'],
      );

      // The kneeboard shows the SID until takeoff.
      final context = tester.element(find.byType(Scaffold).first);
      await tester.runAsync(
        () => context.read<KneeboardController>().open(flightId),
      );
      router.go('/fly');
      await settle(tester);
      await settle(tester);
      expect(find.text('Procedures · EDFE'), findsOneWidget);
      expect(
        find.descendant(
          of: find.ancestor(
            of: find.text('Procedures · EDFE'),
            matching: find.byType(Card),
          ),
          matching: find.text('TESTD1E'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('IFR clearance on $name', (tester) async {
      SharedPreferences.setMockInitialValues({
        'language': 'en',
        'onboardingCompleted': true,
        'bridgeHost': '127.0.0.1',
      });
      final router = await pumpApp(tester, size);
      final context = tester.element(find.byType(Scaffold).first);
      final kb = context.read<KneeboardController>();
      await tester.runAsync(() => kb.open(flightId));
      router.go('/fly');
      await settle(tester);
      // VFR flights have no clearance card.
      expect(find.text('Clearance (CRAFT)'), findsNothing);

      await tester.runAsync(
        () => FlightRepository(db).updateFlight(
          flightId,
          const FlightsCompanion(rules: Value(FlightRules.ifr)),
        ),
      );
      await settle(tester);
      simSession.send(simAt(49.96, 8.6458, parkingBrake: true));
      await tester.pump(const Duration(milliseconds: 300));
      final card = find.ancestor(
        of: find.text('Clearance (CRAFT)'),
        matching: find.byType(Card),
      );
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: card,
        matching: find.byType(TextField),
      );
      // Clearance limit prefilled with the destination.
      expect(tester.widget<TextField>(fields.at(0)).controller!.text, 'EDFZ');
      await tester.enterText(fields.at(1), 'as filed');
      await tester.enterText(fields.at(2), '3000');
      await tester.enterText(fields.at(3), '119.150');
      await tester.enterText(fields.at(4), '4791');
      await settle(tester);
      // 8 and 9 are no transponder digits.
      expect(tester.widget<TextField>(fields.at(4)).controller!.text, '471');
      await tester.enterText(fields.at(4), '4711');
      await settle(tester);
      expect(
        find.text(
          'Cleared to EDFZ, as filed, climb 3000 ft, departure 119.150, '
          'squawk 4711',
        ),
        findsOneWidget,
      );
      final button = find.text('Squawk 4711');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pump();
      expect(simSession.squawks, ['4711']);

      final saved = await tester.runAsync(
        () => FlightRepository(db).loadFlight(flightId),
      );
      expect(saved!.flight.clearance, contains('"squawk":"4711"'));
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('kneeboard with X-Plane on $name', (tester) async {
      SharedPreferences.setMockInitialValues({
        'language': 'en',
        'onboardingCompleted': true,
        'bridgeHost': '127.0.0.1',
      });
      final router = await pumpApp(tester, size);
      final context = tester.element(find.byType(Scaffold).first);
      await tester.runAsync(
        () => context.read<KneeboardController>().open(flightId),
      );
      router.go('/fly');
      await settle(tester);
      simSession.send(simAt(49.96, 8.6458, parkingBrake: true));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byTooltip('Connected · X-Plane 12.1.4'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Off block'));
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Takeoff'));
      await settle(tester);
      simSession.send(simAt(50.0, 8.62, onGround: false, gs: 98));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('DTG'), findsOneWidget);
      expect(find.text('XTK'), findsOneWidget);
      expect(find.text('X-Plane records this automatically'), findsOneWidget);
      // 3500 ft, ~22 NM to go: pattern altitude 1525 ft needs ~6 NM.
      expect(find.text('Descent'), findsOneWidget);
      expect(find.text('TOD'), findsOneWidget);
      expect(find.text('1500 ft'), findsOneWidget);

      final list = find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('119.150'),
        200,
        scrollable: list,
      );
      expect(find.text('COM1'), findsOneWidget);

      // Tap the FFM frequency and tune NAV1 standby.
      final ffm = find.descendant(
        of: find.byType(TunableFrequency),
        matching: find.text('114.20'),
      );
      // In landscape the frequencies are in the left column.
      final landscape = size.width >= 960 && size.width > size.height;
      await tester.scrollUntilVisible(
        ffm,
        200,
        scrollable: find
            .descendant(
              of: landscape
                  ? find.byType(ListView).first
                  : find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.ensureVisible(ffm);
      await tester.pumpAndSettle();
      await tester.tap(ffm);
      await tester.pumpAndSettle();
      await tester.tap(find.text('NAV1 standby'));
      await tester.pumpAndSettle();
      expect(simSession.tuned.last, (SimRadio.nav1, 114200, true));
      expect(find.text('NAV1 standby set to 114.20'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('logbook on $name', (tester) async {
      final router = await pumpApp(tester, size);
      await tester.runAsync(() async {
        final off = DateTime(2026, 11, 21, 14, 2);
        await db
            .into(db.logbookEntries)
            .insert(
              LogbookEntriesCompanion.insert(
                rules: FlightRules.vfr,
                departureIdent: 'EDFE',
                destinationIdent: 'EDFZ',
                aircraftName: const Value('Cessna 172 SP'),
                blockOffAt: off,
                takeoffAt: Value(off.add(const Duration(minutes: 8))),
                landingAt: Value(off.add(const Duration(minutes: 31))),
                blockOnAt: off.add(const Duration(minutes: 37)),
                distanceNm: const Value(24.6),
                touchdownFpm: const Value(-96),
                touchdownG: const Value(1.12),
              ),
            );
      });
      router.go('/logbook');
      await settle(tester);
      expect(find.text('EDFE → EDFZ'), findsOneWidget);
      expect(find.text('0:37'), findsOneWidget);
      expect(find.text('0:23'), findsOneWidget);
      expect(find.text('96 fpm'), findsOneWidget);

      await tester.tap(find.text('EDFE → EDFZ'));
      await tester.pumpAndSettle();
      expect(find.text('Butter · 96 fpm'), findsOneWidget);
      expect(find.text('25 NM'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });
  }
}
