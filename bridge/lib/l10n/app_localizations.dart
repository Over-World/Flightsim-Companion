import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Flightsim Companion Bridge'**
  String get appTitle;

  /// No description provided for @simConnected.
  ///
  /// In en, this message translates to:
  /// **'{sim} {version} connected'**
  String simConnected(String sim, String version);

  /// No description provided for @simWaiting.
  ///
  /// In en, this message translates to:
  /// **'X-Plane runs – waiting for a flight'**
  String get simWaiting;

  /// No description provided for @simNone.
  ///
  /// In en, this message translates to:
  /// **'No simulator found'**
  String get simNone;

  /// No description provided for @simNoneHint.
  ///
  /// In en, this message translates to:
  /// **'Start X-Plane 12 and switch on its web API (Settings → Network → \"Enable web server\").'**
  String get simNoneHint;

  /// No description provided for @listening.
  ///
  /// In en, this message translates to:
  /// **'Reachable at {address}'**
  String listening(String address);

  /// No description provided for @serverError.
  ///
  /// In en, this message translates to:
  /// **'Port {port} can\'t be used: {error}. Is another bridge running?'**
  String serverError(int port, String error);

  /// No description provided for @discoveryFailed.
  ///
  /// In en, this message translates to:
  /// **'The tablet can\'t find the bridge on its own here (no mDNS); scan the QR code instead.'**
  String get discoveryFailed;

  /// No description provided for @pairTitle.
  ///
  /// In en, this message translates to:
  /// **'Pair a tablet'**
  String get pairTitle;

  /// No description provided for @pairHint.
  ///
  /// In en, this message translates to:
  /// **'In the app: Settings → Simulator → Pair with bridge, then scan this code or type the six digits.'**
  String get pairHint;

  /// No description provided for @pairExpires.
  ///
  /// In en, this message translates to:
  /// **'Valid for {minutes} min'**
  String pairExpires(int minutes);

  /// No description provided for @pairNewCode.
  ///
  /// In en, this message translates to:
  /// **'New code'**
  String get pairNewCode;

  /// No description provided for @pairAddress.
  ///
  /// In en, this message translates to:
  /// **'Address for the tablet'**
  String get pairAddress;

  /// No description provided for @tabletsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tablets'**
  String get tabletsTitle;

  /// No description provided for @tabletsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tablet paired yet.'**
  String get tabletsEmpty;

  /// No description provided for @tabletConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected · {address}'**
  String tabletConnected(String address);

  /// No description provided for @tabletLastSeen.
  ///
  /// In en, this message translates to:
  /// **'Last seen {date}'**
  String tabletLastSeen(String date);

  /// No description provided for @tabletRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get tabletRemove;

  /// No description provided for @tabletRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}? It has to be paired again to connect.'**
  String tabletRemoveConfirm(String name);

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @xplaneFolder.
  ///
  /// In en, this message translates to:
  /// **'X-Plane 12 folder'**
  String get xplaneFolder;

  /// No description provided for @xplaneFolderHint.
  ///
  /// In en, this message translates to:
  /// **'For SID, STAR and approaches (CIFP). Custom Data, e.g. from Navigraph, is used first.'**
  String get xplaneFolderHint;

  /// No description provided for @xplaneFolderNone.
  ///
  /// In en, this message translates to:
  /// **'Not found – choose the folder'**
  String get xplaneFolderNone;

  /// No description provided for @xplaneFolderInvalid.
  ///
  /// In en, this message translates to:
  /// **'No X-Plane navigation data in this folder'**
  String get xplaneFolderInvalid;

  /// No description provided for @xplaneFolderChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose…'**
  String get xplaneFolderChoose;

  /// No description provided for @bridgePort.
  ///
  /// In en, this message translates to:
  /// **'Bridge port'**
  String get bridgePort;

  /// No description provided for @xplanePort.
  ///
  /// In en, this message translates to:
  /// **'X-Plane web API port'**
  String get xplanePort;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @autostart.
  ///
  /// In en, this message translates to:
  /// **'Start with the computer'**
  String get autostart;

  /// No description provided for @autostartHint.
  ///
  /// In en, this message translates to:
  /// **'Starts hidden in the tray.'**
  String get autostartHint;

  /// No description provided for @trayHint.
  ///
  /// In en, this message translates to:
  /// **'Closing the window keeps the bridge running in the tray.'**
  String get trayHint;

  /// No description provided for @trayOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get trayOpen;

  /// No description provided for @trayQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get trayQuit;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
