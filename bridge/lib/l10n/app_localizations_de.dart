// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Flightsim Companion Bridge';

  @override
  String simConnected(String sim, String version) {
    return '$sim $version verbunden';
  }

  @override
  String get simWaiting => 'X-Plane läuft – warte auf einen Flug';

  @override
  String get simNone => 'Kein Simulator gefunden';

  @override
  String get simNoneHint =>
      'Starte X-Plane 12 und schalte die Web-API ein (Einstellungen → Netzwerk → „Webserver aktivieren“).';

  @override
  String listening(String address) {
    return 'Erreichbar unter $address';
  }

  @override
  String serverError(int port, String error) {
    return 'Port $port ist nicht nutzbar: $error. Läuft schon eine Bridge?';
  }

  @override
  String get discoveryFailed =>
      'Das Tablet findet die Bridge hier nicht von selbst (kein mDNS); scanne stattdessen den QR-Code.';

  @override
  String get pairTitle => 'Tablet koppeln';

  @override
  String get pairHint =>
      'In der App: Einstellungen → Simulator → Mit Bridge koppeln, dann diesen Code scannen oder die sechs Ziffern eintippen.';

  @override
  String pairExpires(int minutes) {
    return 'Noch $minutes min gültig';
  }

  @override
  String get pairNewCode => 'Neuer Code';

  @override
  String get pairAddress => 'Adresse für das Tablet';

  @override
  String get tabletsTitle => 'Tablets';

  @override
  String get tabletsEmpty => 'Noch kein Tablet gekoppelt.';

  @override
  String tabletConnected(String address) {
    return 'Verbunden · $address';
  }

  @override
  String tabletLastSeen(String date) {
    return 'Zuletzt $date';
  }

  @override
  String get tabletRemove => 'Entfernen';

  @override
  String tabletRemoveConfirm(String name) {
    return '$name entfernen? Zum Verbinden muss es neu gekoppelt werden.';
  }

  @override
  String get cancel => 'Abbrechen';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get xplaneFolder => 'X-Plane-12-Ordner';

  @override
  String get xplaneFolderHint =>
      'Für SID, STAR und Anflüge (CIFP). Custom Data, z. B. von Navigraph, hat Vorrang.';

  @override
  String get xplaneFolderNone => 'Nicht gefunden – Ordner wählen';

  @override
  String get xplaneFolderInvalid =>
      'Keine X-Plane-Navigationsdaten in diesem Ordner';

  @override
  String get xplaneFolderChoose => 'Wählen…';

  @override
  String get bridgePort => 'Port der Bridge';

  @override
  String get xplanePort => 'Port der X-Plane-Web-API';

  @override
  String get apply => 'Übernehmen';

  @override
  String get autostart => 'Mit dem Computer starten';

  @override
  String get autostartHint => 'Startet versteckt im Infobereich.';

  @override
  String get trayHint =>
      'Schließt du das Fenster, läuft die Bridge im Infobereich weiter.';

  @override
  String get trayOpen => 'Öffnen';

  @override
  String get trayQuit => 'Beenden';
}
