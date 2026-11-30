// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Flightsim Companion Bridge';

  @override
  String simConnected(String sim, String version) {
    return '$sim $version connected';
  }

  @override
  String get simWaiting => 'X-Plane runs – waiting for a flight';

  @override
  String get simNone => 'No simulator found';

  @override
  String get simNoneHint =>
      'Start X-Plane 12 and switch on its web API (Settings → Network → \"Enable web server\").';

  @override
  String listening(String address) {
    return 'Reachable at $address';
  }

  @override
  String serverError(int port, String error) {
    return 'Port $port can\'t be used: $error. Is another bridge running?';
  }

  @override
  String get discoveryFailed =>
      'The tablet can\'t find the bridge on its own here (no mDNS); scan the QR code instead.';

  @override
  String get pairTitle => 'Pair a tablet';

  @override
  String get pairHint =>
      'In the app: Settings → Simulator → Pair with bridge, then scan this code or type the six digits.';

  @override
  String pairExpires(int minutes) {
    return 'Valid for $minutes min';
  }

  @override
  String get pairNewCode => 'New code';

  @override
  String get pairAddress => 'Address for the tablet';

  @override
  String get tabletsTitle => 'Tablets';

  @override
  String get tabletsEmpty => 'No tablet paired yet.';

  @override
  String tabletConnected(String address) {
    return 'Connected · $address';
  }

  @override
  String tabletLastSeen(String date) {
    return 'Last seen $date';
  }

  @override
  String get tabletRemove => 'Remove';

  @override
  String tabletRemoveConfirm(String name) {
    return 'Remove $name? It has to be paired again to connect.';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get xplaneFolder => 'X-Plane 12 folder';

  @override
  String get xplaneFolderHint =>
      'For SID, STAR and approaches (CIFP). Custom Data, e.g. from Navigraph, is used first.';

  @override
  String get xplaneFolderNone => 'Not found – choose the folder';

  @override
  String get xplaneFolderInvalid => 'No X-Plane navigation data in this folder';

  @override
  String get xplaneFolderChoose => 'Choose…';

  @override
  String get bridgePort => 'Bridge port';

  @override
  String get xplanePort => 'X-Plane web API port';

  @override
  String get apply => 'Apply';

  @override
  String get autostart => 'Start with the computer';

  @override
  String get autostartHint => 'Starts hidden in the tray.';

  @override
  String get trayHint =>
      'Closing the window keeps the bridge running in the tray.';

  @override
  String get trayOpen => 'Open';

  @override
  String get trayQuit => 'Quit';
}
