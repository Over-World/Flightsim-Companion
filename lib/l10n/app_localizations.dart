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
  /// **'Flightsim Companion'**
  String get appTitle;

  /// No description provided for @navPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get navPlan;

  /// No description provided for @navFly.
  ///
  /// In en, this message translates to:
  /// **'Fly'**
  String get navFly;

  /// No description provided for @navAircraft.
  ///
  /// In en, this message translates to:
  /// **'Aircraft'**
  String get navAircraft;

  /// No description provided for @navLogbook.
  ///
  /// In en, this message translates to:
  /// **'Logbook'**
  String get navLogbook;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get fieldRequired;

  /// No description provided for @fieldInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive number'**
  String get fieldInvalidNumber;

  /// No description provided for @navdataMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'No navigation data yet'**
  String get navdataMissingTitle;

  /// No description provided for @navdataMissingMessage.
  ///
  /// In en, this message translates to:
  /// **'Download airports, runways, frequencies and navaids once to use the app offline.'**
  String get navdataMissingMessage;

  /// No description provided for @navdataMissingAction.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get navdataMissingAction;

  /// No description provided for @flightsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No flights planned'**
  String get flightsEmptyTitle;

  /// No description provided for @flyNoActiveFlightTitle.
  ///
  /// In en, this message translates to:
  /// **'No active flight'**
  String get flyNoActiveFlightTitle;

  /// No description provided for @flyNoActiveFlightMessage.
  ///
  /// In en, this message translates to:
  /// **'Start a planned flight to open the kneeboard with navlog, stopwatch and frequencies.'**
  String get flyNoActiveFlightMessage;

  /// No description provided for @logbookEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Logbook is empty'**
  String get logbookEmptyTitle;

  /// No description provided for @logbookEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Completed flights are logged here with times and landing ratings.'**
  String get logbookEmptyMessage;

  /// No description provided for @airportSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Find airport'**
  String get airportSearchTitle;

  /// No description provided for @airportSearchHint.
  ///
  /// In en, this message translates to:
  /// **'ICAO, IATA, name or city'**
  String get airportSearchHint;

  /// No description provided for @airportSearchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No airport found for \"{query}\"'**
  String airportSearchNoResults(String query);

  /// No description provided for @airportTypeLarge.
  ///
  /// In en, this message translates to:
  /// **'Large airport'**
  String get airportTypeLarge;

  /// No description provided for @airportTypeMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium airport'**
  String get airportTypeMedium;

  /// No description provided for @airportTypeSmall.
  ///
  /// In en, this message translates to:
  /// **'Small airfield'**
  String get airportTypeSmall;

  /// No description provided for @airportTypeHeliport.
  ///
  /// In en, this message translates to:
  /// **'Heliport'**
  String get airportTypeHeliport;

  /// No description provided for @airportTypeSeaplane.
  ///
  /// In en, this message translates to:
  /// **'Seaplane base'**
  String get airportTypeSeaplane;

  /// No description provided for @elevationFt.
  ///
  /// In en, this message translates to:
  /// **'{ft} ft'**
  String elevationFt(int ft);

  /// No description provided for @frequencies.
  ///
  /// In en, this message translates to:
  /// **'Frequencies'**
  String get frequencies;

  /// No description provided for @noFrequencies.
  ///
  /// In en, this message translates to:
  /// **'No frequencies known'**
  String get noFrequencies;

  /// No description provided for @runways.
  ///
  /// In en, this message translates to:
  /// **'Runways'**
  String get runways;

  /// No description provided for @noRunways.
  ///
  /// In en, this message translates to:
  /// **'No runways known'**
  String get noRunways;

  /// No description provided for @runwayDimensions.
  ///
  /// In en, this message translates to:
  /// **'{lengthFt} ft ({lengthM} m) × {widthFt} ft'**
  String runwayDimensions(int lengthFt, int lengthM, int widthFt);

  /// No description provided for @runwayLighted.
  ///
  /// In en, this message translates to:
  /// **'lighted'**
  String get runwayLighted;

  /// No description provided for @navaidsNearby.
  ///
  /// In en, this message translates to:
  /// **'Navaids nearby'**
  String get navaidsNearby;

  /// No description provided for @noNavaids.
  ///
  /// In en, this message translates to:
  /// **'No navaids within 40 NM'**
  String get noNavaids;

  /// No description provided for @radialDistance.
  ///
  /// In en, this message translates to:
  /// **'Airport on R{radial} · {distance} NM'**
  String radialDistance(String radial, String distance);

  /// No description provided for @aircraftAdd.
  ///
  /// In en, this message translates to:
  /// **'Add aircraft'**
  String get aircraftAdd;

  /// No description provided for @aircraftEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit aircraft'**
  String get aircraftEdit;

  /// No description provided for @aircraftEmpty.
  ///
  /// In en, this message translates to:
  /// **'No aircraft profiles'**
  String get aircraftEmpty;

  /// No description provided for @aircraftSummary.
  ///
  /// In en, this message translates to:
  /// **'{tas} kt TAS · {burn} {unit}/h'**
  String aircraftSummary(int tas, String burn, String unit);

  /// No description provided for @aircraftDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete aircraft?'**
  String get aircraftDeleteTitle;

  /// No description provided for @aircraftDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" will be removed permanently.'**
  String aircraftDeleteMessage(String name);

  /// No description provided for @aircraftSectionGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get aircraftSectionGeneral;

  /// No description provided for @aircraftName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get aircraftName;

  /// No description provided for @aircraftIcaoType.
  ///
  /// In en, this message translates to:
  /// **'ICAO type'**
  String get aircraftIcaoType;

  /// No description provided for @aircraftRegistration.
  ///
  /// In en, this message translates to:
  /// **'Registration'**
  String get aircraftRegistration;

  /// No description provided for @aircraftSectionPerformance.
  ///
  /// In en, this message translates to:
  /// **'Performance'**
  String get aircraftSectionPerformance;

  /// No description provided for @aircraftCruiseTas.
  ///
  /// In en, this message translates to:
  /// **'Cruise TAS'**
  String get aircraftCruiseTas;

  /// No description provided for @aircraftClimbTas.
  ///
  /// In en, this message translates to:
  /// **'Climb TAS'**
  String get aircraftClimbTas;

  /// No description provided for @aircraftClimbRate.
  ///
  /// In en, this message translates to:
  /// **'Climb rate'**
  String get aircraftClimbRate;

  /// No description provided for @aircraftDescentRate.
  ///
  /// In en, this message translates to:
  /// **'Descent rate'**
  String get aircraftDescentRate;

  /// No description provided for @aircraftSectionFuel.
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get aircraftSectionFuel;

  /// No description provided for @aircraftFuelBurn.
  ///
  /// In en, this message translates to:
  /// **'Fuel burn (cruise)'**
  String get aircraftFuelBurn;

  /// No description provided for @aircraftUsableFuel.
  ///
  /// In en, this message translates to:
  /// **'Usable fuel'**
  String get aircraftUsableFuel;

  /// No description provided for @aircraftFuelType.
  ///
  /// In en, this message translates to:
  /// **'Fuel type'**
  String get aircraftFuelType;

  /// No description provided for @aircraftSectionWeights.
  ///
  /// In en, this message translates to:
  /// **'Weights'**
  String get aircraftSectionWeights;

  /// No description provided for @aircraftEmptyWeight.
  ///
  /// In en, this message translates to:
  /// **'Empty weight'**
  String get aircraftEmptyWeight;

  /// No description provided for @aircraftMtow.
  ///
  /// In en, this message translates to:
  /// **'Max. takeoff weight'**
  String get aircraftMtow;

  /// No description provided for @aircraftNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get aircraftNotes;

  /// No description provided for @aircraftNotesHint.
  ///
  /// In en, this message translates to:
  /// **'V-speeds, procedures, peculiarities…'**
  String get aircraftNotesHint;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @settingsAccent.
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get settingsAccent;

  /// No description provided for @settingsUnits.
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get settingsUnits;

  /// No description provided for @settingsFuelUnit.
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get settingsFuelUnit;

  /// No description provided for @unitLiters.
  ///
  /// In en, this message translates to:
  /// **'Litres'**
  String get unitLiters;

  /// No description provided for @unitUsGallons.
  ///
  /// In en, this message translates to:
  /// **'US gallons'**
  String get unitUsGallons;

  /// No description provided for @settingsWeightUnit.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get settingsWeightUnit;

  /// No description provided for @unitKilograms.
  ///
  /// In en, this message translates to:
  /// **'Kilograms'**
  String get unitKilograms;

  /// No description provided for @unitPounds.
  ///
  /// In en, this message translates to:
  /// **'Pounds'**
  String get unitPounds;

  /// No description provided for @settingsSimulator.
  ///
  /// In en, this message translates to:
  /// **'Simulator'**
  String get settingsSimulator;

  /// No description provided for @settingsNavdata.
  ///
  /// In en, this message translates to:
  /// **'Navigation data'**
  String get settingsNavdata;

  /// No description provided for @navdataNeverImported.
  ///
  /// In en, this message translates to:
  /// **'Not downloaded yet'**
  String get navdataNeverImported;

  /// No description provided for @navdataImportedAt.
  ///
  /// In en, this message translates to:
  /// **'Last updated {date}'**
  String navdataImportedAt(String date);

  /// No description provided for @navdataCounts.
  ///
  /// In en, this message translates to:
  /// **'{airports} airports · {runways} runways · {frequencies} frequencies · {navaids} navaids'**
  String navdataCounts(
    String airports,
    String runways,
    String frequencies,
    String navaids,
  );

  /// No description provided for @navdataImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed: {error}'**
  String navdataImportFailed(String error);

  /// No description provided for @navdataSource.
  ///
  /// In en, this message translates to:
  /// **'Source: OurAirports (public domain), worldwide, about 20 MB.'**
  String get navdataSource;

  /// No description provided for @navdataDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get navdataDownload;

  /// No description provided for @navdataUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get navdataUpdate;

  /// No description provided for @navdataStageDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading {file}…'**
  String navdataStageDownloading(String file);

  /// No description provided for @navdataStageParsing.
  ///
  /// In en, this message translates to:
  /// **'Processing data…'**
  String get navdataStageParsing;

  /// No description provided for @navdataStageWriting.
  ///
  /// In en, this message translates to:
  /// **'Saving to database…'**
  String get navdataStageWriting;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @settingsGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsGeneral;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// No description provided for @settingsHomeAirport.
  ///
  /// In en, this message translates to:
  /// **'Home airport'**
  String get settingsHomeAirport;

  /// No description provided for @settingsDefaultAircraft.
  ///
  /// In en, this message translates to:
  /// **'Default aircraft'**
  String get settingsDefaultAircraft;

  /// No description provided for @settingsAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get settingsAccounts;

  /// No description provided for @settingsSimbriefUser.
  ///
  /// In en, this message translates to:
  /// **'SimBrief username or pilot ID'**
  String get settingsSimbriefUser;

  /// No description provided for @settingsSimbriefHint.
  ///
  /// In en, this message translates to:
  /// **'Used to import your latest OFP for IFR flights.'**
  String get settingsSimbriefHint;

  /// No description provided for @settingsNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get settingsNotes;

  /// No description provided for @settingsFingerDrawing.
  ///
  /// In en, this message translates to:
  /// **'Draw with finger'**
  String get settingsFingerDrawing;

  /// No description provided for @settingsFingerDrawingHint.
  ///
  /// In en, this message translates to:
  /// **'When off, only a stylus draws and a finger just scrolls.'**
  String get settingsFingerDrawingHint;

  /// No description provided for @settingsRestartOnboarding.
  ///
  /// In en, this message translates to:
  /// **'Run setup again'**
  String get settingsRestartOnboarding;

  /// No description provided for @onboardingStep.
  ///
  /// In en, this message translates to:
  /// **'{current} / {total}'**
  String onboardingStep(int current, int total);

  /// No description provided for @onboardingFinish.
  ///
  /// In en, this message translates to:
  /// **'Let\'s fly'**
  String get onboardingFinish;

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome aboard'**
  String get onboardingWelcomeTitle;

  /// No description provided for @onboardingWelcomeText.
  ///
  /// In en, this message translates to:
  /// **'Flightsim Companion is your kneeboard for X-Plane and MSFS: plan VFR and IFR flights, fly them with navlog, stopwatch and frequencies, and keep notes like on real paper. A few quick steps and you\'re ready.'**
  String get onboardingWelcomeText;

  /// No description provided for @onboardingNavdataTitle.
  ///
  /// In en, this message translates to:
  /// **'Navigation data'**
  String get onboardingNavdataTitle;

  /// No description provided for @onboardingNavdataText.
  ///
  /// In en, this message translates to:
  /// **'Airports, runways, frequencies and navaids worldwide. Downloaded once, then everything works offline.'**
  String get onboardingNavdataText;

  /// No description provided for @onboardingSimTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect the simulator'**
  String get onboardingSimTitle;

  /// No description provided for @onboardingSimText.
  ///
  /// In en, this message translates to:
  /// **'Optional. Install the Flightsim Companion Bridge on the PC with the simulator, then pair it with this app. You can skip this and fly without a live connection.'**
  String get onboardingSimText;

  /// No description provided for @onboardingAccountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get onboardingAccountsTitle;

  /// No description provided for @onboardingAccountsText.
  ///
  /// In en, this message translates to:
  /// **'Optional. With your SimBrief username the app can import your latest flight plan later.'**
  String get onboardingAccountsText;

  /// No description provided for @onboardingHomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Home base'**
  String get onboardingHomeTitle;

  /// No description provided for @onboardingHomeText.
  ///
  /// In en, this message translates to:
  /// **'Your home airport is suggested as departure for new flights, your default aircraft is preselected.'**
  String get onboardingHomeText;

  /// No description provided for @onboardingHomeNeedsNavdata.
  ///
  /// In en, this message translates to:
  /// **'Download the navigation data first to pick a home airport – you can set it later in the settings.'**
  String get onboardingHomeNeedsNavdata;

  /// No description provided for @flightsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Plan your first VFR or IFR flight: departure, destination, waypoints – the navlog is calculated for you.'**
  String get flightsEmptyMessage;

  /// No description provided for @flightNew.
  ///
  /// In en, this message translates to:
  /// **'New flight'**
  String get flightNew;

  /// No description provided for @flightCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get flightCreate;

  /// No description provided for @flightEdit.
  ///
  /// In en, this message translates to:
  /// **'Flight data'**
  String get flightEdit;

  /// No description provided for @flightTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get flightTitle;

  /// No description provided for @flightDeparture.
  ///
  /// In en, this message translates to:
  /// **'Departure'**
  String get flightDeparture;

  /// No description provided for @flightDestination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get flightDestination;

  /// No description provided for @flightAlternate.
  ///
  /// In en, this message translates to:
  /// **'Alternate'**
  String get flightAlternate;

  /// No description provided for @flightAlternateShort.
  ///
  /// In en, this message translates to:
  /// **'Altn {ident}'**
  String flightAlternateShort(String ident);

  /// No description provided for @flightAircraft.
  ///
  /// In en, this message translates to:
  /// **'Aircraft'**
  String get flightAircraft;

  /// No description provided for @flightCruiseAltitude.
  ///
  /// In en, this message translates to:
  /// **'Cruise altitude'**
  String get flightCruiseAltitude;

  /// No description provided for @flightPlannedDeparture.
  ///
  /// In en, this message translates to:
  /// **'Planned departure (off-block)'**
  String get flightPlannedDeparture;

  /// No description provided for @flightWindHint.
  ///
  /// In en, this message translates to:
  /// **'Wind for all legs without their own wind (true direction, from).'**
  String get flightWindHint;

  /// No description provided for @flightNoAircraft.
  ///
  /// In en, this message translates to:
  /// **'No aircraft selected'**
  String get flightNoAircraft;

  /// No description provided for @flightChooseAircraft.
  ///
  /// In en, this message translates to:
  /// **'Choose aircraft'**
  String get flightChooseAircraft;

  /// No description provided for @flightFly.
  ///
  /// In en, this message translates to:
  /// **'Fly'**
  String get flightFly;

  /// No description provided for @flightTabRoute.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get flightTabRoute;

  /// No description provided for @flightTabNavlog.
  ///
  /// In en, this message translates to:
  /// **'Navlog'**
  String get flightTabNavlog;

  /// No description provided for @flightStatusPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get flightStatusPlanned;

  /// No description provided for @flightStatusActive.
  ///
  /// In en, this message translates to:
  /// **'In flight'**
  String get flightStatusActive;

  /// No description provided for @flightStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get flightStatusCompleted;

  /// No description provided for @flightDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete flight?'**
  String get flightDeleteTitle;

  /// No description provided for @flightDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" and all its notes will be removed permanently.'**
  String flightDeleteMessage(String title);

  /// No description provided for @windDirection.
  ///
  /// In en, this message translates to:
  /// **'Wind from'**
  String get windDirection;

  /// No description provided for @windSpeed.
  ///
  /// In en, this message translates to:
  /// **'Wind speed'**
  String get windSpeed;

  /// No description provided for @legTo.
  ///
  /// In en, this message translates to:
  /// **'Leg to {ident}'**
  String legTo(String ident);

  /// No description provided for @legEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit leg'**
  String get legEdit;

  /// No description provided for @legAltitude.
  ///
  /// In en, this message translates to:
  /// **'Altitude'**
  String get legAltitude;

  /// No description provided for @legWindHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to use the flight\'s wind.'**
  String get legWindHint;

  /// No description provided for @legNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes for this leg'**
  String get legNotes;

  /// No description provided for @waypointAdd.
  ///
  /// In en, this message translates to:
  /// **'Add waypoint'**
  String get waypointAdd;

  /// No description provided for @waypointTabSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get waypointTabSearch;

  /// No description provided for @waypointTabRadial.
  ///
  /// In en, this message translates to:
  /// **'Radial/DME'**
  String get waypointTabRadial;

  /// No description provided for @waypointTabCoordinates.
  ///
  /// In en, this message translates to:
  /// **'Coordinates'**
  String get waypointTabCoordinates;

  /// No description provided for @waypointSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Navaid or airport: ident or name'**
  String get waypointSearchHint;

  /// No description provided for @waypointNavaidIdent.
  ///
  /// In en, this message translates to:
  /// **'Navaid ident (e.g. FFM)'**
  String get waypointNavaidIdent;

  /// No description provided for @waypointRadial.
  ///
  /// In en, this message translates to:
  /// **'Radial'**
  String get waypointRadial;

  /// No description provided for @waypointDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get waypointDistance;

  /// No description provided for @waypointName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get waypointName;

  /// No description provided for @waypointNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. lake, motorway junction, reporting point'**
  String get waypointNameHint;

  /// No description provided for @waypointLatitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get waypointLatitude;

  /// No description provided for @waypointLongitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get waypointLongitude;

  /// No description provided for @waypointCoordinatesHint.
  ///
  /// In en, this message translates to:
  /// **'Decimal degrees, south and west negative.'**
  String get waypointCoordinatesHint;

  /// No description provided for @navlogWaypoint.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get navlogWaypoint;

  /// No description provided for @navlogWind.
  ///
  /// In en, this message translates to:
  /// **'Wind'**
  String get navlogWind;

  /// No description provided for @navlogCalm.
  ///
  /// In en, this message translates to:
  /// **'calm'**
  String get navlogCalm;

  /// No description provided for @navlogTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get navlogTotal;

  /// No description provided for @navlogDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get navlogDistance;

  /// No description provided for @navlogTime.
  ///
  /// In en, this message translates to:
  /// **'Flight time'**
  String get navlogTime;

  /// No description provided for @navlogFuel.
  ///
  /// In en, this message translates to:
  /// **'Trip fuel'**
  String get navlogFuel;

  /// No description provided for @navlogNeedsAircraft.
  ///
  /// In en, this message translates to:
  /// **'Choose an aircraft to calculate headings, times and fuel.'**
  String get navlogNeedsAircraft;

  /// No description provided for @navlogUnsolvable.
  ///
  /// In en, this message translates to:
  /// **'! The wind is too strong for at least one leg at this airspeed.'**
  String get navlogUnsolvable;

  /// No description provided for @navlogFootnote.
  ///
  /// In en, this message translates to:
  /// **'Constant cruise TAS, no climb or descent. MH = magnetic heading with WMM variation. Tap a leg to set its altitude and wind.'**
  String get navlogFootnote;

  /// No description provided for @kneeboardCurrentLeg.
  ///
  /// In en, this message translates to:
  /// **'Current leg'**
  String get kneeboardCurrentLeg;

  /// No description provided for @kneeboardTimes.
  ///
  /// In en, this message translates to:
  /// **'Times'**
  String get kneeboardTimes;

  /// No description provided for @kneeboardEditPlan.
  ///
  /// In en, this message translates to:
  /// **'Edit plan'**
  String get kneeboardEditPlan;

  /// No description provided for @kneeboardReset.
  ///
  /// In en, this message translates to:
  /// **'Reset times'**
  String get kneeboardReset;

  /// No description provided for @kneeboardResetMessage.
  ///
  /// In en, this message translates to:
  /// **'All recorded times of this flight are cleared.'**
  String get kneeboardResetMessage;

  /// No description provided for @kneeboardClose.
  ///
  /// In en, this message translates to:
  /// **'Close kneeboard'**
  String get kneeboardClose;

  /// No description provided for @actionBlockOff.
  ///
  /// In en, this message translates to:
  /// **'Off block'**
  String get actionBlockOff;

  /// No description provided for @actionTakeoff.
  ///
  /// In en, this message translates to:
  /// **'Takeoff'**
  String get actionTakeoff;

  /// No description provided for @actionPassed.
  ///
  /// In en, this message translates to:
  /// **'Over {ident}'**
  String actionPassed(String ident);

  /// No description provided for @actionLanding.
  ///
  /// In en, this message translates to:
  /// **'Landing'**
  String get actionLanding;

  /// No description provided for @actionBlockOn.
  ///
  /// In en, this message translates to:
  /// **'On block'**
  String get actionBlockOn;

  /// No description provided for @actionCompleted.
  ///
  /// In en, this message translates to:
  /// **'Flight completed'**
  String get actionCompleted;

  /// No description provided for @actionUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get actionUndo;

  /// No description provided for @legProgress.
  ///
  /// In en, this message translates to:
  /// **'Leg {current} of {total}'**
  String legProgress(int current, int total);

  /// No description provided for @legElapsed.
  ///
  /// In en, this message translates to:
  /// **'Leg time'**
  String get legElapsed;

  /// No description provided for @legRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get legRemaining;

  /// No description provided for @legOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get legOverdue;

  /// No description provided for @phasePreflight.
  ///
  /// In en, this message translates to:
  /// **'Ready. Tap \"Off block\" when you start taxiing – or directly \"Takeoff\" after it.'**
  String get phasePreflight;

  /// No description provided for @phaseTaxiOut.
  ///
  /// In en, this message translates to:
  /// **'Taxiing. Tap \"Takeoff\" when the wheels leave the ground.'**
  String get phaseTaxiOut;

  /// No description provided for @phaseArrived.
  ///
  /// In en, this message translates to:
  /// **'All waypoints passed. Tap \"Landing\" at touchdown.'**
  String get phaseArrived;

  /// No description provided for @phaseLanded.
  ///
  /// In en, this message translates to:
  /// **'Landed. Tap \"On block\" when parked.'**
  String get phaseLanded;

  /// No description provided for @phaseParked.
  ///
  /// In en, this message translates to:
  /// **'Flight completed.'**
  String get phaseParked;

  /// No description provided for @timeBlockOff.
  ///
  /// In en, this message translates to:
  /// **'Off block'**
  String get timeBlockOff;

  /// No description provided for @timeTakeoff.
  ///
  /// In en, this message translates to:
  /// **'Takeoff'**
  String get timeTakeoff;

  /// No description provided for @timeLanding.
  ///
  /// In en, this message translates to:
  /// **'Landing'**
  String get timeLanding;

  /// No description provided for @timeBlockOn.
  ///
  /// In en, this message translates to:
  /// **'On block'**
  String get timeBlockOn;

  /// No description provided for @timeFlight.
  ///
  /// In en, this message translates to:
  /// **'Flight time'**
  String get timeFlight;

  /// No description provided for @timeBlock.
  ///
  /// In en, this message translates to:
  /// **'Block time'**
  String get timeBlock;

  /// No description provided for @stopwatch.
  ///
  /// In en, this message translates to:
  /// **'Stopwatch'**
  String get stopwatch;

  /// No description provided for @stopwatchStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get stopwatchStart;

  /// No description provided for @stopwatchStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopwatchStop;

  /// No description provided for @stopwatchReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get stopwatchReset;

  /// No description provided for @notesOpen.
  ///
  /// In en, this message translates to:
  /// **'Notepad'**
  String get notesOpen;

  /// No description provided for @notesFlight.
  ///
  /// In en, this message translates to:
  /// **'This flight'**
  String get notesFlight;

  /// No description provided for @notesGeneral.
  ///
  /// In en, this message translates to:
  /// **'General notes'**
  String get notesGeneral;

  /// No description provided for @notesAddPage.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get notesAddPage;

  /// No description provided for @notesClearPage.
  ///
  /// In en, this message translates to:
  /// **'Clear page'**
  String get notesClearPage;

  /// No description provided for @notesDeletePage.
  ///
  /// In en, this message translates to:
  /// **'Delete page'**
  String get notesDeletePage;

  /// No description provided for @actionRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get actionRedo;

  /// No description provided for @pageBlank.
  ///
  /// In en, this message translates to:
  /// **'Blank'**
  String get pageBlank;

  /// No description provided for @pageGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get pageGrid;

  /// No description provided for @pageLined.
  ///
  /// In en, this message translates to:
  /// **'Lined'**
  String get pageLined;

  /// No description provided for @pageAtis.
  ///
  /// In en, this message translates to:
  /// **'ATIS'**
  String get pageAtis;

  /// No description provided for @pageCraft.
  ///
  /// In en, this message translates to:
  /// **'Clearance (CRAFT)'**
  String get pageCraft;

  /// No description provided for @toolPen.
  ///
  /// In en, this message translates to:
  /// **'Pen'**
  String get toolPen;

  /// No description provided for @toolHighlighter.
  ///
  /// In en, this message translates to:
  /// **'Highlighter'**
  String get toolHighlighter;

  /// No description provided for @toolEraser.
  ///
  /// In en, this message translates to:
  /// **'Eraser'**
  String get toolEraser;

  /// No description provided for @toolSize.
  ///
  /// In en, this message translates to:
  /// **'Line width'**
  String get toolSize;

  /// No description provided for @templateAtisInfo.
  ///
  /// In en, this message translates to:
  /// **'INFORMATION  ·  TIME'**
  String get templateAtisInfo;

  /// No description provided for @templateAtisRunway.
  ///
  /// In en, this message translates to:
  /// **'RWY IN USE'**
  String get templateAtisRunway;

  /// No description provided for @templateAtisWind.
  ///
  /// In en, this message translates to:
  /// **'WIND'**
  String get templateAtisWind;

  /// No description provided for @templateAtisVisibility.
  ///
  /// In en, this message translates to:
  /// **'VISIBILITY'**
  String get templateAtisVisibility;

  /// No description provided for @templateAtisWeather.
  ///
  /// In en, this message translates to:
  /// **'WEATHER'**
  String get templateAtisWeather;

  /// No description provided for @templateAtisClouds.
  ///
  /// In en, this message translates to:
  /// **'CLOUDS'**
  String get templateAtisClouds;

  /// No description provided for @templateAtisTemperature.
  ///
  /// In en, this message translates to:
  /// **'TEMP / DEW POINT'**
  String get templateAtisTemperature;

  /// No description provided for @templateAtisQnh.
  ///
  /// In en, this message translates to:
  /// **'QNH'**
  String get templateAtisQnh;

  /// No description provided for @templateAtisRemarks.
  ///
  /// In en, this message translates to:
  /// **'REMARKS / TREND'**
  String get templateAtisRemarks;

  /// No description provided for @templateCraftClearance.
  ///
  /// In en, this message translates to:
  /// **'C  Clearance limit'**
  String get templateCraftClearance;

  /// No description provided for @templateCraftRoute.
  ///
  /// In en, this message translates to:
  /// **'R  Route (SID)'**
  String get templateCraftRoute;

  /// No description provided for @templateCraftAltitude.
  ///
  /// In en, this message translates to:
  /// **'A  Altitude'**
  String get templateCraftAltitude;

  /// No description provided for @templateCraftFrequency.
  ///
  /// In en, this message translates to:
  /// **'F  Frequency'**
  String get templateCraftFrequency;

  /// No description provided for @templateCraftTransponder.
  ///
  /// In en, this message translates to:
  /// **'T  Transponder'**
  String get templateCraftTransponder;

  /// No description provided for @navE6b.
  ///
  /// In en, this message translates to:
  /// **'E6B'**
  String get navE6b;

  /// No description provided for @aircraftManage.
  ///
  /// In en, this message translates to:
  /// **'Manage aircraft'**
  String get aircraftManage;

  /// No description provided for @e6bFromFlight.
  ///
  /// In en, this message translates to:
  /// **'From flight'**
  String get e6bFromFlight;

  /// No description provided for @e6bClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get e6bClearAll;

  /// No description provided for @e6bWindTriangle.
  ///
  /// In en, this message translates to:
  /// **'Wind triangle'**
  String get e6bWindTriangle;

  /// No description provided for @e6bFindHeading.
  ///
  /// In en, this message translates to:
  /// **'Find heading'**
  String get e6bFindHeading;

  /// No description provided for @e6bFindWind.
  ///
  /// In en, this message translates to:
  /// **'Find wind'**
  String get e6bFindWind;

  /// No description provided for @e6bVariation.
  ///
  /// In en, this message translates to:
  /// **'Variation (E +)'**
  String get e6bVariation;

  /// No description provided for @e6bWind.
  ///
  /// In en, this message translates to:
  /// **'Wind'**
  String get e6bWind;

  /// No description provided for @e6bWindTooStrong.
  ///
  /// In en, this message translates to:
  /// **'Wind too strong for this TAS'**
  String get e6bWindTooStrong;

  /// No description provided for @e6bWindComponents.
  ///
  /// In en, this message translates to:
  /// **'Headwind & crosswind'**
  String get e6bWindComponents;

  /// No description provided for @e6bRunwayOrHeading.
  ///
  /// In en, this message translates to:
  /// **'Runway or heading'**
  String get e6bRunwayOrHeading;

  /// No description provided for @e6bGust.
  ///
  /// In en, this message translates to:
  /// **'Gusts (optional)'**
  String get e6bGust;

  /// No description provided for @e6bLongitudinal.
  ///
  /// In en, this message translates to:
  /// **'Along the runway'**
  String get e6bLongitudinal;

  /// No description provided for @e6bHeadwind.
  ///
  /// In en, this message translates to:
  /// **'headwind'**
  String get e6bHeadwind;

  /// No description provided for @e6bTailwind.
  ///
  /// In en, this message translates to:
  /// **'tailwind'**
  String get e6bTailwind;

  /// No description provided for @e6bCrosswind.
  ///
  /// In en, this message translates to:
  /// **'Crosswind'**
  String get e6bCrosswind;

  /// No description provided for @e6bFromLeft.
  ///
  /// In en, this message translates to:
  /// **'from left'**
  String get e6bFromLeft;

  /// No description provided for @e6bFromRight.
  ///
  /// In en, this message translates to:
  /// **'from right'**
  String get e6bFromRight;

  /// No description provided for @e6bSpeedTimeDistance.
  ///
  /// In en, this message translates to:
  /// **'Speed · time · distance'**
  String get e6bSpeedTimeDistance;

  /// No description provided for @e6bTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get e6bTime;

  /// No description provided for @e6bDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get e6bDistance;

  /// No description provided for @e6bFuel.
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get e6bFuel;

  /// No description provided for @e6bFuelAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get e6bFuelAmount;

  /// No description provided for @e6bEndurance.
  ///
  /// In en, this message translates to:
  /// **'Endurance'**
  String get e6bEndurance;

  /// No description provided for @e6bBurn.
  ///
  /// In en, this message translates to:
  /// **'Burn'**
  String get e6bBurn;

  /// No description provided for @e6bBurnPerHour.
  ///
  /// In en, this message translates to:
  /// **'Burn per hour'**
  String get e6bBurnPerHour;

  /// No description provided for @e6bFuelMass.
  ///
  /// In en, this message translates to:
  /// **'Mass'**
  String get e6bFuelMass;

  /// No description provided for @e6bAltitude.
  ///
  /// In en, this message translates to:
  /// **'Pressure & density altitude'**
  String get e6bAltitude;

  /// No description provided for @e6bIndicatedAltitude.
  ///
  /// In en, this message translates to:
  /// **'Altitude / elevation'**
  String get e6bIndicatedAltitude;

  /// No description provided for @e6bPressureAltitude.
  ///
  /// In en, this message translates to:
  /// **'Pressure altitude'**
  String get e6bPressureAltitude;

  /// No description provided for @e6bIsaTemp.
  ///
  /// In en, this message translates to:
  /// **'ISA temperature'**
  String get e6bIsaTemp;

  /// No description provided for @e6bIsaDeviation.
  ///
  /// In en, this message translates to:
  /// **'ISA deviation'**
  String get e6bIsaDeviation;

  /// No description provided for @e6bDensityAltitude.
  ///
  /// In en, this message translates to:
  /// **'Density altitude'**
  String get e6bDensityAltitude;

  /// No description provided for @e6bAirspeed.
  ///
  /// In en, this message translates to:
  /// **'True airspeed & Mach'**
  String get e6bAirspeed;

  /// No description provided for @e6bOatOptional.
  ///
  /// In en, this message translates to:
  /// **'OAT (empty = ISA)'**
  String get e6bOatOptional;

  /// No description provided for @e6bDescent.
  ///
  /// In en, this message translates to:
  /// **'Descent planning'**
  String get e6bDescent;

  /// No description provided for @e6bCurrentAltitude.
  ///
  /// In en, this message translates to:
  /// **'Current altitude'**
  String get e6bCurrentAltitude;

  /// No description provided for @e6bTargetAltitude.
  ///
  /// In en, this message translates to:
  /// **'Target altitude'**
  String get e6bTargetAltitude;

  /// No description provided for @e6bPathAngle.
  ///
  /// In en, this message translates to:
  /// **'Descent angle (3° if empty)'**
  String get e6bPathAngle;

  /// No description provided for @e6bDistanceAvailable.
  ///
  /// In en, this message translates to:
  /// **'Distance available (optional)'**
  String get e6bDistanceAvailable;

  /// No description provided for @e6bTodDistance.
  ///
  /// In en, this message translates to:
  /// **'Top of descent before'**
  String get e6bTodDistance;

  /// No description provided for @e6bVerticalSpeed.
  ///
  /// In en, this message translates to:
  /// **'Vertical speed'**
  String get e6bVerticalSpeed;

  /// No description provided for @e6bRequiredVs.
  ///
  /// In en, this message translates to:
  /// **'Required for distance'**
  String get e6bRequiredVs;

  /// No description provided for @e6bClimbGradient.
  ///
  /// In en, this message translates to:
  /// **'Climb gradient'**
  String get e6bClimbGradient;

  /// No description provided for @e6bGradient.
  ///
  /// In en, this message translates to:
  /// **'Gradient'**
  String get e6bGradient;

  /// No description provided for @e6bTurn.
  ///
  /// In en, this message translates to:
  /// **'Turns'**
  String get e6bTurn;

  /// No description provided for @e6bBankOptional.
  ///
  /// In en, this message translates to:
  /// **'Bank (empty = standard rate)'**
  String get e6bBankOptional;

  /// No description provided for @e6bStandardRateBank.
  ///
  /// In en, this message translates to:
  /// **'Bank for rate one'**
  String get e6bStandardRateBank;

  /// No description provided for @e6bTurnRadius.
  ///
  /// In en, this message translates to:
  /// **'Radius'**
  String get e6bTurnRadius;

  /// No description provided for @e6bTurnTime.
  ///
  /// In en, this message translates to:
  /// **'360° takes'**
  String get e6bTurnTime;

  /// No description provided for @e6bColdTemperature.
  ///
  /// In en, this message translates to:
  /// **'Cold temperature correction'**
  String get e6bColdTemperature;

  /// No description provided for @e6bPublishedAltitude.
  ///
  /// In en, this message translates to:
  /// **'Published altitude'**
  String get e6bPublishedAltitude;

  /// No description provided for @e6bAerodromeElevation.
  ///
  /// In en, this message translates to:
  /// **'Aerodrome elevation'**
  String get e6bAerodromeElevation;

  /// No description provided for @e6bAerodromeTemp.
  ///
  /// In en, this message translates to:
  /// **'Aerodrome temperature'**
  String get e6bAerodromeTemp;

  /// No description provided for @e6bCorrection.
  ///
  /// In en, this message translates to:
  /// **'Correction'**
  String get e6bCorrection;

  /// No description provided for @e6bCorrectedAltitude.
  ///
  /// In en, this message translates to:
  /// **'Fly at'**
  String get e6bCorrectedAltitude;

  /// No description provided for @e6bConverter.
  ///
  /// In en, this message translates to:
  /// **'Unit converter'**
  String get e6bConverter;

  /// No description provided for @e6bQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get e6bQuantity;

  /// No description provided for @e6bValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get e6bValue;

  /// No description provided for @quantitySpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get quantitySpeed;

  /// No description provided for @quantityDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get quantityDistance;

  /// No description provided for @quantityAltitude.
  ///
  /// In en, this message translates to:
  /// **'Altitude / length'**
  String get quantityAltitude;

  /// No description provided for @quantityTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get quantityTemperature;

  /// No description provided for @quantityPressure.
  ///
  /// In en, this message translates to:
  /// **'Pressure'**
  String get quantityPressure;

  /// No description provided for @quantityVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get quantityVolume;

  /// No description provided for @quantityMass.
  ///
  /// In en, this message translates to:
  /// **'Mass'**
  String get quantityMass;

  /// No description provided for @runwaysTitle.
  ///
  /// In en, this message translates to:
  /// **'Expected runways'**
  String get runwaysTitle;

  /// No description provided for @runwaysNone.
  ///
  /// In en, this message translates to:
  /// **'No runway data'**
  String get runwaysNone;

  /// No description provided for @runwaySuggested.
  ///
  /// In en, this message translates to:
  /// **'Most headwind'**
  String get runwaySuggested;

  /// No description provided for @runwaySuggestion.
  ///
  /// In en, this message translates to:
  /// **'Most headwind: {ident}'**
  String runwaySuggestion(String ident);

  /// No description provided for @runwayThreshold.
  ///
  /// In en, this message translates to:
  /// **'Threshold {ft} ft'**
  String runwayThreshold(int ft);

  /// No description provided for @runwayPattern.
  ///
  /// In en, this message translates to:
  /// **'Pattern {ft} ft'**
  String runwayPattern(int ft);

  /// No description provided for @runwayTailwindWarning.
  ///
  /// In en, this message translates to:
  /// **'Tailwind – check the other direction'**
  String get runwayTailwindWarning;

  /// No description provided for @runwayCrosswindWarning.
  ///
  /// In en, this message translates to:
  /// **'Crosswind above the demonstrated {kt} kt'**
  String runwayCrosswindWarning(int kt);

  /// No description provided for @aircraftMaxCrosswind.
  ///
  /// In en, this message translates to:
  /// **'Max. demonstrated crosswind'**
  String get aircraftMaxCrosswind;

  /// No description provided for @e6bSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search: e.g. TOD, density, crosswind'**
  String get e6bSearchHint;

  /// No description provided for @e6bNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No calculator found'**
  String get e6bNoMatch;

  /// No description provided for @e6bRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently used'**
  String get e6bRecent;

  /// No description provided for @e6bGroupNavigation.
  ///
  /// In en, this message translates to:
  /// **'Navigation & wind'**
  String get e6bGroupNavigation;

  /// No description provided for @e6bGroupFuel.
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get e6bGroupFuel;

  /// No description provided for @e6bGroupAtmosphere.
  ///
  /// In en, this message translates to:
  /// **'Altitude & atmosphere'**
  String get e6bGroupAtmosphere;

  /// No description provided for @e6bGroupClimbDescent.
  ///
  /// In en, this message translates to:
  /// **'Climb & descent'**
  String get e6bGroupClimbDescent;

  /// No description provided for @e6bGroupConversion.
  ///
  /// In en, this message translates to:
  /// **'Conversions'**
  String get e6bGroupConversion;

  /// No description provided for @e6bWindTriangleHint.
  ///
  /// In en, this message translates to:
  /// **'Heading, WCA and ground speed – or the wind from heading and GS'**
  String get e6bWindTriangleHint;

  /// No description provided for @e6bWindComponentsHint.
  ///
  /// In en, this message translates to:
  /// **'Headwind/tailwind and crosswind for a runway'**
  String get e6bWindComponentsHint;

  /// No description provided for @e6bSpeedTimeDistanceHint.
  ///
  /// In en, this message translates to:
  /// **'Two given, the third calculated'**
  String get e6bSpeedTimeDistanceHint;

  /// No description provided for @e6bTurnHint.
  ///
  /// In en, this message translates to:
  /// **'Bank for a standard rate turn, radius, time for 360°'**
  String get e6bTurnHint;

  /// No description provided for @e6bFuelHint.
  ///
  /// In en, this message translates to:
  /// **'Amount, endurance or burn – with mass in kg and lb'**
  String get e6bFuelHint;

  /// No description provided for @e6bAltitudeHint.
  ///
  /// In en, this message translates to:
  /// **'Pressure and density altitude from QNH and OAT'**
  String get e6bAltitudeHint;

  /// No description provided for @e6bAirspeedHint.
  ///
  /// In en, this message translates to:
  /// **'TAS and Mach from CAS, altitude and temperature'**
  String get e6bAirspeedHint;

  /// No description provided for @e6bColdTemperatureHint.
  ///
  /// In en, this message translates to:
  /// **'Altitude correction at low temperatures (ICAO)'**
  String get e6bColdTemperatureHint;

  /// No description provided for @e6bDescentHint.
  ///
  /// In en, this message translates to:
  /// **'Top of descent, vertical speed for 3° or a distance'**
  String get e6bDescentHint;

  /// No description provided for @e6bClimbHint.
  ///
  /// In en, this message translates to:
  /// **'Climb gradient in ft/NM, % and degrees'**
  String get e6bClimbHint;

  /// No description provided for @e6bConverterHint.
  ///
  /// In en, this message translates to:
  /// **'Speed, distance, altitude, temperature, pressure, volume, mass'**
  String get e6bConverterHint;

  /// No description provided for @flightTabWeather.
  ///
  /// In en, this message translates to:
  /// **'Weather'**
  String get flightTabWeather;

  /// No description provided for @weatherTitle.
  ///
  /// In en, this message translates to:
  /// **'Weather'**
  String get weatherTitle;

  /// No description provided for @weatherRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get weatherRefresh;

  /// No description provided for @weatherLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading weather…'**
  String get weatherLoading;

  /// No description provided for @weatherError.
  ///
  /// In en, this message translates to:
  /// **'No weather: {error}'**
  String weatherError(String error);

  /// No description provided for @weatherNone.
  ///
  /// In en, this message translates to:
  /// **'No METAR or TAF within 40 NM'**
  String get weatherNone;

  /// No description provided for @weatherNearby.
  ///
  /// In en, this message translates to:
  /// **'Nearest report {station} ({nm} NM)'**
  String weatherNearby(String station, int nm);

  /// No description provided for @weatherObserved.
  ///
  /// In en, this message translates to:
  /// **'Observed {time}, {age}'**
  String weatherObserved(String time, String age);

  /// No description provided for @weatherAgeMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min ago'**
  String weatherAgeMinutes(int minutes);

  /// No description provided for @weatherAgeHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h ago'**
  String weatherAgeHours(int hours);

  /// No description provided for @weatherUseWind.
  ///
  /// In en, this message translates to:
  /// **'Use wind {direction}° / {speed} kt'**
  String weatherUseWind(String direction, int speed);

  /// No description provided for @weatherUseWindHint.
  ///
  /// In en, this message translates to:
  /// **'\"Use wind\" sets the flight\'s planning wind (true direction, as in the METAR).'**
  String get weatherUseWindHint;

  /// No description provided for @weatherShowTaf.
  ///
  /// In en, this message translates to:
  /// **'Show TAF'**
  String get weatherShowTaf;

  /// No description provided for @weatherHideTaf.
  ///
  /// In en, this message translates to:
  /// **'Hide TAF'**
  String get weatherHideTaf;

  /// No description provided for @weatherVisibility.
  ///
  /// In en, this message translates to:
  /// **'Visibility'**
  String get weatherVisibility;

  /// No description provided for @weatherClouds.
  ///
  /// In en, this message translates to:
  /// **'Clouds'**
  String get weatherClouds;

  /// No description provided for @weatherTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temp / dew point'**
  String get weatherTemperature;

  /// No description provided for @weatherPhenomena.
  ///
  /// In en, this message translates to:
  /// **'Weather'**
  String get weatherPhenomena;

  /// No description provided for @runwayWindMetar.
  ///
  /// In en, this message translates to:
  /// **'Wind METAR {station}'**
  String runwayWindMetar(String station);

  /// No description provided for @runwayWindPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planning wind'**
  String get runwayWindPlanned;

  /// No description provided for @flightTabFuel.
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get flightTabFuel;

  /// No description provided for @flightTabWb.
  ///
  /// In en, this message translates to:
  /// **'W&B'**
  String get flightTabWb;

  /// No description provided for @fuelPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Fuel plan'**
  String get fuelPlanTitle;

  /// No description provided for @fuelOnBoard.
  ///
  /// In en, this message translates to:
  /// **'Fuel on board (planned)'**
  String get fuelOnBoard;

  /// No description provided for @fuelTaxi.
  ///
  /// In en, this message translates to:
  /// **'Taxi fuel'**
  String get fuelTaxi;

  /// No description provided for @fuelTrip.
  ///
  /// In en, this message translates to:
  /// **'Trip'**
  String get fuelTrip;

  /// No description provided for @fuelContingency.
  ///
  /// In en, this message translates to:
  /// **'Contingency'**
  String get fuelContingency;

  /// No description provided for @fuelContingencyRow.
  ///
  /// In en, this message translates to:
  /// **'Contingency {percent} %'**
  String fuelContingencyRow(String percent);

  /// No description provided for @fuelAlternateRow.
  ///
  /// In en, this message translates to:
  /// **'Alternate to {ident}'**
  String fuelAlternateRow(String ident);

  /// No description provided for @fuelAlternateNone.
  ///
  /// In en, this message translates to:
  /// **'Alternate (none set)'**
  String get fuelAlternateNone;

  /// No description provided for @fuelFinalReserve.
  ///
  /// In en, this message translates to:
  /// **'Final reserve'**
  String get fuelFinalReserve;

  /// No description provided for @fuelFinalReserveRow.
  ///
  /// In en, this message translates to:
  /// **'Final reserve {minutes} min'**
  String fuelFinalReserveRow(int minutes);

  /// No description provided for @fuelExtra.
  ///
  /// In en, this message translates to:
  /// **'Extra fuel'**
  String get fuelExtra;

  /// No description provided for @fuelRequired.
  ///
  /// In en, this message translates to:
  /// **'Required at engine start'**
  String get fuelRequired;

  /// No description provided for @fuelMargin.
  ///
  /// In en, this message translates to:
  /// **'Margin'**
  String get fuelMargin;

  /// No description provided for @fuelAtLanding.
  ///
  /// In en, this message translates to:
  /// **'Expected on landing'**
  String get fuelAtLanding;

  /// No description provided for @fuelEndurance.
  ///
  /// In en, this message translates to:
  /// **'Endurance from takeoff'**
  String get fuelEndurance;

  /// No description provided for @fuelEnduranceLeft.
  ///
  /// In en, this message translates to:
  /// **'Endurance'**
  String get fuelEnduranceLeft;

  /// No description provided for @fuelNightVfr.
  ///
  /// In en, this message translates to:
  /// **'Night VFR'**
  String get fuelNightVfr;

  /// No description provided for @fuelNightVfrHint.
  ///
  /// In en, this message translates to:
  /// **'45 min final reserve instead of 30'**
  String get fuelNightVfrHint;

  /// No description provided for @fuelDefaultsHint.
  ///
  /// In en, this message translates to:
  /// **'Empty fields use the defaults shown: VFR 30 min reserve (night 45), IFR 5 % contingency, alternate fuel and 45 min reserve. Trip fuel comes from the navlog.'**
  String get fuelDefaultsHint;

  /// No description provided for @fuelBelowRequired.
  ///
  /// In en, this message translates to:
  /// **'Planned fuel is below the required minimum.'**
  String get fuelBelowRequired;

  /// No description provided for @fuelRequiredExceedsUsable.
  ///
  /// In en, this message translates to:
  /// **'The required fuel exceeds the usable tank capacity – plan a fuel stop.'**
  String get fuelRequiredExceedsUsable;

  /// No description provided for @fuelOnBoardExceedsUsable.
  ///
  /// In en, this message translates to:
  /// **'Planned fuel exceeds the usable tank capacity.'**
  String get fuelOnBoardExceedsUsable;

  /// No description provided for @wbTitle.
  ///
  /// In en, this message translates to:
  /// **'Weight & balance'**
  String get wbTitle;

  /// No description provided for @wbArmUnit.
  ///
  /// In en, this message translates to:
  /// **'Arm unit (as in the POH)'**
  String get wbArmUnit;

  /// No description provided for @wbArmInches.
  ///
  /// In en, this message translates to:
  /// **'Inches'**
  String get wbArmInches;

  /// No description provided for @wbArmMeters.
  ///
  /// In en, this message translates to:
  /// **'Metres'**
  String get wbArmMeters;

  /// No description provided for @wbArmMillimeters.
  ///
  /// In en, this message translates to:
  /// **'Millimetres'**
  String get wbArmMillimeters;

  /// No description provided for @wbEmptyArm.
  ///
  /// In en, this message translates to:
  /// **'Empty weight CG (arm)'**
  String get wbEmptyArm;

  /// No description provided for @wbStations.
  ///
  /// In en, this message translates to:
  /// **'Loading stations'**
  String get wbStations;

  /// No description provided for @wbStationName.
  ///
  /// In en, this message translates to:
  /// **'Station'**
  String get wbStationName;

  /// No description provided for @wbArm.
  ///
  /// In en, this message translates to:
  /// **'Arm'**
  String get wbArm;

  /// No description provided for @wbMaxLoad.
  ///
  /// In en, this message translates to:
  /// **'Max.'**
  String get wbMaxLoad;

  /// No description provided for @wbStationKind.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get wbStationKind;

  /// No description provided for @wbWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get wbWeight;

  /// No description provided for @wbKindSeat.
  ///
  /// In en, this message translates to:
  /// **'Seat'**
  String get wbKindSeat;

  /// No description provided for @wbKindBaggage.
  ///
  /// In en, this message translates to:
  /// **'Baggage'**
  String get wbKindBaggage;

  /// No description provided for @wbKindFuel.
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get wbKindFuel;

  /// No description provided for @wbKindOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get wbKindOther;

  /// No description provided for @wbAddStation.
  ///
  /// In en, this message translates to:
  /// **'Add station'**
  String get wbAddStation;

  /// No description provided for @wbEnvelope.
  ///
  /// In en, this message translates to:
  /// **'CG envelope'**
  String get wbEnvelope;

  /// No description provided for @wbEnvelopeHint.
  ///
  /// In en, this message translates to:
  /// **'Corners of the normal category envelope in order (arm, weight).'**
  String get wbEnvelopeHint;

  /// No description provided for @wbAddEnvelopePoint.
  ///
  /// In en, this message translates to:
  /// **'Add corner'**
  String get wbAddEnvelopePoint;

  /// No description provided for @wbMissingData.
  ///
  /// In en, this message translates to:
  /// **'Weight & balance needs the empty weight, empty CG and loading stations in the aircraft profile.'**
  String get wbMissingData;

  /// No description provided for @wbLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get wbLoading;

  /// No description provided for @wbFuelFromPlan.
  ///
  /// In en, this message translates to:
  /// **'At takeoff, from the fuel plan'**
  String get wbFuelFromPlan;

  /// No description provided for @wbMax.
  ///
  /// In en, this message translates to:
  /// **'max. {max} {unit}'**
  String wbMax(int max, String unit);

  /// No description provided for @wbResult.
  ///
  /// In en, this message translates to:
  /// **'Mass and CG'**
  String get wbResult;

  /// No description provided for @wbZeroFuel.
  ///
  /// In en, this message translates to:
  /// **'Zero fuel'**
  String get wbZeroFuel;

  /// No description provided for @wbTakeoff.
  ///
  /// In en, this message translates to:
  /// **'Takeoff'**
  String get wbTakeoff;

  /// No description provided for @wbLanding.
  ///
  /// In en, this message translates to:
  /// **'Landing'**
  String get wbLanding;

  /// No description provided for @wbMtow.
  ///
  /// In en, this message translates to:
  /// **'Max. takeoff weight {weight}'**
  String wbMtow(String weight);

  /// No description provided for @wbOverMtow.
  ///
  /// In en, this message translates to:
  /// **'Above the max. takeoff weight of {weight}'**
  String wbOverMtow(String weight);

  /// No description provided for @wbTakeoffOutside.
  ///
  /// In en, this message translates to:
  /// **'Takeoff CG outside the envelope'**
  String get wbTakeoffOutside;

  /// No description provided for @wbLandingOutside.
  ///
  /// In en, this message translates to:
  /// **'Landing CG outside the envelope'**
  String get wbLandingOutside;

  /// No description provided for @wbStationOverloaded.
  ///
  /// In en, this message translates to:
  /// **'{station}: above the maximum load'**
  String wbStationOverloaded(String station);

  /// No description provided for @wbNoEnvelope.
  ///
  /// In en, this message translates to:
  /// **'No envelope in the aircraft profile.'**
  String get wbNoEnvelope;

  /// No description provided for @chartsTitle.
  ///
  /// In en, this message translates to:
  /// **'Charts'**
  String get chartsTitle;

  /// No description provided for @chartsImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get chartsImport;

  /// No description provided for @chartsNone.
  ///
  /// In en, this message translates to:
  /// **'No charts'**
  String get chartsNone;

  /// No description provided for @chartsNoneHint.
  ///
  /// In en, this message translates to:
  /// **'No charts yet. Import PDFs or images, e.g. from the AIP.'**
  String get chartsNoneHint;

  /// No description provided for @chartsImported.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} charts imported'**
  String chartsImported(int count, int total);

  /// No description provided for @chartsImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import charts ({count})'**
  String chartsImportTitle(int count);

  /// No description provided for @chartAirport.
  ///
  /// In en, this message translates to:
  /// **'Airport'**
  String get chartAirport;

  /// No description provided for @chartCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get chartCategory;

  /// No description provided for @chartCategoryAirport.
  ///
  /// In en, this message translates to:
  /// **'Aerodrome chart'**
  String get chartCategoryAirport;

  /// No description provided for @chartCategoryGround.
  ///
  /// In en, this message translates to:
  /// **'Ground & parking'**
  String get chartCategoryGround;

  /// No description provided for @chartCategoryDeparture.
  ///
  /// In en, this message translates to:
  /// **'Departure (SID)'**
  String get chartCategoryDeparture;

  /// No description provided for @chartCategoryArrival.
  ///
  /// In en, this message translates to:
  /// **'Arrival (STAR)'**
  String get chartCategoryArrival;

  /// No description provided for @chartCategoryApproach.
  ///
  /// In en, this message translates to:
  /// **'Approach'**
  String get chartCategoryApproach;

  /// No description provided for @chartCategoryVfr.
  ///
  /// In en, this message translates to:
  /// **'VFR chart'**
  String get chartCategoryVfr;

  /// No description provided for @chartCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get chartCategoryOther;

  /// No description provided for @chartName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get chartName;

  /// No description provided for @chartImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get chartImage;

  /// No description provided for @chartEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit chart'**
  String get chartEdit;

  /// No description provided for @chartDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete chart?'**
  String get chartDeleteTitle;

  /// No description provided for @chartDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" and the ink drawn on it will be deleted.'**
  String chartDeleteMessage(String name);

  /// No description provided for @chartFit.
  ///
  /// In en, this message translates to:
  /// **'Fit to screen'**
  String get chartFit;

  /// No description provided for @chartClearInk.
  ///
  /// In en, this message translates to:
  /// **'Clear ink on this page'**
  String get chartClearInk;

  /// No description provided for @chartInkTools.
  ///
  /// In en, this message translates to:
  /// **'Pen tools'**
  String get chartInkTools;

  /// No description provided for @chartNightMode.
  ///
  /// In en, this message translates to:
  /// **'Night mode'**
  String get chartNightMode;

  /// No description provided for @chartNotFound.
  ///
  /// In en, this message translates to:
  /// **'This chart no longer exists.'**
  String get chartNotFound;

  /// No description provided for @chartUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The chart file can\'t be opened.'**
  String get chartUnreadable;

  /// No description provided for @chartPage.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {count}'**
  String chartPage(int page, int count);

  /// No description provided for @chartPreviousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get chartPreviousPage;

  /// No description provided for @chartNextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get chartNextPage;

  /// No description provided for @simStatusOff.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get simStatusOff;

  /// No description provided for @simStatusConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get simStatusConnecting;

  /// No description provided for @simStatusWaitingForFlight.
  ///
  /// In en, this message translates to:
  /// **'{sim} runs, waiting for a flight'**
  String simStatusWaitingForFlight(String sim);

  /// No description provided for @simStatusUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Not reachable, retrying'**
  String get simStatusUnreachable;

  /// No description provided for @simUnreachableHint.
  ///
  /// In en, this message translates to:
  /// **'Check that the bridge runs on the PC (tray icon) and that both devices are on the same network.'**
  String get simUnreachableHint;

  /// No description provided for @simLive.
  ///
  /// In en, this message translates to:
  /// **'Live connection'**
  String get simLive;

  /// No description provided for @simLiveHint.
  ///
  /// In en, this message translates to:
  /// **'Connect to the bridge automatically and reconnect when it restarts.'**
  String get simLiveHint;

  /// No description provided for @simAutomation.
  ///
  /// In en, this message translates to:
  /// **'Automatic times and waypoints'**
  String get simAutomation;

  /// No description provided for @simAutomationHint.
  ///
  /// In en, this message translates to:
  /// **'X-Plane records block and flight times, passes waypoints and measures the touchdown.'**
  String get simAutomationHint;

  /// No description provided for @simAutomationActive.
  ///
  /// In en, this message translates to:
  /// **'X-Plane records this automatically'**
  String get simAutomationActive;

  /// No description provided for @simRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry now'**
  String get simRetry;

  /// No description provided for @simOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get simOpenSettings;

  /// No description provided for @simRadios.
  ///
  /// In en, this message translates to:
  /// **'Radios'**
  String get simRadios;

  /// No description provided for @simSwap.
  ///
  /// In en, this message translates to:
  /// **'Swap {radio}'**
  String simSwap(String radio);

  /// No description provided for @simStandby.
  ///
  /// In en, this message translates to:
  /// **'{radio} standby'**
  String simStandby(String radio);

  /// No description provided for @simActive.
  ///
  /// In en, this message translates to:
  /// **'{radio} active'**
  String simActive(String radio);

  /// No description provided for @simTuneTooltip.
  ///
  /// In en, this message translates to:
  /// **'Tune {frequency}'**
  String simTuneTooltip(String frequency);

  /// No description provided for @simTunedStandby.
  ///
  /// In en, this message translates to:
  /// **'{radio} standby set to {frequency}'**
  String simTunedStandby(String radio, String frequency);

  /// No description provided for @simTunedActive.
  ///
  /// In en, this message translates to:
  /// **'{radio} set to {frequency}'**
  String simTunedActive(String radio, String frequency);

  /// No description provided for @simLeft.
  ///
  /// In en, this message translates to:
  /// **'L'**
  String get simLeft;

  /// No description provided for @simRight.
  ///
  /// In en, this message translates to:
  /// **'R'**
  String get simRight;

  /// No description provided for @logbookFlights.
  ///
  /// In en, this message translates to:
  /// **'Flights'**
  String get logbookFlights;

  /// No description provided for @logbookLandings.
  ///
  /// In en, this message translates to:
  /// **'Landings'**
  String get logbookLandings;

  /// No description provided for @logbookDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get logbookDistance;

  /// No description provided for @logbookTouchdownG.
  ///
  /// In en, this message translates to:
  /// **'Touchdown load'**
  String get logbookTouchdownG;

  /// No description provided for @logbookRemarks.
  ///
  /// In en, this message translates to:
  /// **'Remarks'**
  String get logbookRemarks;

  /// No description provided for @logbookBlockShort.
  ///
  /// In en, this message translates to:
  /// **'Block {time}'**
  String logbookBlockShort(String time);

  /// No description provided for @logbookDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete logbook entry?'**
  String get logbookDeleteTitle;

  /// No description provided for @logbookDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The flight plan stays; only this logbook line is removed.'**
  String get logbookDeleteMessage;

  /// No description provided for @touchdownButter.
  ///
  /// In en, this message translates to:
  /// **'Butter'**
  String get touchdownButter;

  /// No description provided for @touchdownSmooth.
  ///
  /// In en, this message translates to:
  /// **'Smooth'**
  String get touchdownSmooth;

  /// No description provided for @touchdownFirm.
  ///
  /// In en, this message translates to:
  /// **'Firm'**
  String get touchdownFirm;

  /// No description provided for @touchdownHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get touchdownHard;

  /// No description provided for @touchdownInspect.
  ///
  /// In en, this message translates to:
  /// **'Check the gear'**
  String get touchdownInspect;

  /// No description provided for @wbArmHint.
  ///
  /// In en, this message translates to:
  /// **'The arm is the distance from the manual\'s reference datum (usually at the firewall or the propeller hub) to the centre of gravity of a load. Weight × arm = moment; all moments divided by the total weight give the centre of gravity. Take the values from the weight & balance section of the aircraft\'s manual, in the unit it uses: US manuals (Cessna, Piper, Cirrus) use inches, European ones metres or millimetres.'**
  String get wbArmHint;

  /// No description provided for @settingsScreenAwake.
  ///
  /// In en, this message translates to:
  /// **'Keep screen on'**
  String get settingsScreenAwake;

  /// No description provided for @screenAwakeNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get screenAwakeNever;

  /// No description provided for @screenAwakeFlight.
  ///
  /// In en, this message translates to:
  /// **'In flight'**
  String get screenAwakeFlight;

  /// No description provided for @screenAwakeAlways.
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get screenAwakeAlways;

  /// No description provided for @settingsScreenAwakeHint.
  ///
  /// In en, this message translates to:
  /// **'In flight: while a flight is open on the kneeboard, until block on. Uses more battery.'**
  String get settingsScreenAwakeHint;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @simbriefImport.
  ///
  /// In en, this message translates to:
  /// **'Import from SimBrief'**
  String get simbriefImport;

  /// No description provided for @simbriefImportAction.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get simbriefImportAction;

  /// No description provided for @simbriefImportAgain.
  ///
  /// In en, this message translates to:
  /// **'Import again'**
  String get simbriefImportAgain;

  /// No description provided for @simbriefOpenExisting.
  ///
  /// In en, this message translates to:
  /// **'Open flight'**
  String get simbriefOpenExisting;

  /// No description provided for @simbriefAlreadyImported.
  ///
  /// In en, this message translates to:
  /// **'This OFP has already been imported. Importing it again creates a second flight.'**
  String get simbriefAlreadyImported;

  /// No description provided for @simbriefNoUser.
  ///
  /// In en, this message translates to:
  /// **'Enter your SimBrief username or pilot ID in the settings first. The app then imports the flight plan you last generated on simbrief.com.'**
  String get simbriefNoUser;

  /// No description provided for @simbriefError.
  ///
  /// In en, this message translates to:
  /// **'SimBrief reports: {message}'**
  String simbriefError(String message);

  /// No description provided for @simbriefOffline.
  ///
  /// In en, this message translates to:
  /// **'SimBrief can\'t be reached. Check the internet connection.'**
  String get simbriefOffline;

  /// No description provided for @simbriefAircraft.
  ///
  /// In en, this message translates to:
  /// **'Aircraft'**
  String get simbriefAircraft;

  /// No description provided for @simbriefEnrouteTime.
  ///
  /// In en, this message translates to:
  /// **'Flight time'**
  String get simbriefEnrouteTime;

  /// No description provided for @simbriefBlockFuel.
  ///
  /// In en, this message translates to:
  /// **'Block fuel'**
  String get simbriefBlockFuel;

  /// No description provided for @simbriefGenerated.
  ///
  /// In en, this message translates to:
  /// **'Generated'**
  String get simbriefGenerated;

  /// No description provided for @simbriefRoute.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get simbriefRoute;

  /// No description provided for @simbriefImportHint.
  ///
  /// In en, this message translates to:
  /// **'Creates an IFR flight with {count} waypoints, altitudes, winds and fuel from the OFP. Without an aircraft profile of this type, one is created.'**
  String simbriefImportHint(int count);

  /// No description provided for @e6bHolding.
  ///
  /// In en, this message translates to:
  /// **'Holding'**
  String get e6bHolding;

  /// No description provided for @e6bHoldingHint.
  ///
  /// In en, this message translates to:
  /// **'Entry (direct, parallel, teardrop), wind-corrected headings and outbound time'**
  String get e6bHoldingHint;

  /// No description provided for @holdingRight.
  ///
  /// In en, this message translates to:
  /// **'Right turns'**
  String get holdingRight;

  /// No description provided for @holdingLeft.
  ///
  /// In en, this message translates to:
  /// **'Left turns'**
  String get holdingLeft;

  /// No description provided for @holdingInboundCourse.
  ///
  /// In en, this message translates to:
  /// **'Inbound course'**
  String get holdingInboundCourse;

  /// No description provided for @holdingCourseToFix.
  ///
  /// In en, this message translates to:
  /// **'Course to the fix'**
  String get holdingCourseToFix;

  /// No description provided for @holdingAltitude.
  ///
  /// In en, this message translates to:
  /// **'Altitude'**
  String get holdingAltitude;

  /// No description provided for @holdingEntry.
  ///
  /// In en, this message translates to:
  /// **'Entry'**
  String get holdingEntry;

  /// No description provided for @holdingDirect.
  ///
  /// In en, this message translates to:
  /// **'Direct'**
  String get holdingDirect;

  /// No description provided for @holdingParallel.
  ///
  /// In en, this message translates to:
  /// **'Parallel'**
  String get holdingParallel;

  /// No description provided for @holdingTeardrop.
  ///
  /// In en, this message translates to:
  /// **'Teardrop'**
  String get holdingTeardrop;

  /// No description provided for @holdingEntryHeading.
  ///
  /// In en, this message translates to:
  /// **'After the fix'**
  String get holdingEntryHeading;

  /// No description provided for @holdingInboundHeading.
  ///
  /// In en, this message translates to:
  /// **'Inbound heading'**
  String get holdingInboundHeading;

  /// No description provided for @holdingOutboundHeading.
  ///
  /// In en, this message translates to:
  /// **'Outbound heading'**
  String get holdingOutboundHeading;

  /// No description provided for @holdingOutboundTime.
  ///
  /// In en, this message translates to:
  /// **'Outbound time'**
  String get holdingOutboundTime;

  /// No description provided for @holdingLegTime.
  ///
  /// In en, this message translates to:
  /// **'Inbound leg'**
  String get holdingLegTime;

  /// No description provided for @holdingMaxIas.
  ///
  /// In en, this message translates to:
  /// **'Max. IAS (ICAO)'**
  String get holdingMaxIas;

  /// No description provided for @holdingNearBoundary.
  ///
  /// In en, this message translates to:
  /// **'Within 5° of a sector boundary: the neighbouring entry is also acceptable.'**
  String get holdingNearBoundary;

  /// No description provided for @holdingDiagramHint.
  ///
  /// In en, this message translates to:
  /// **'North up. Blue: holding pattern; arrow and line: your arrival and entry. Enter courses and wind in the same reference (usually magnetic, as in the ATIS). Outbound: three times the inbound wind correction; time from abeam the fix.'**
  String get holdingDiagramHint;

  /// No description provided for @clearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Clearance (CRAFT)'**
  String get clearanceTitle;

  /// No description provided for @clearanceLimit.
  ///
  /// In en, this message translates to:
  /// **'Clearance limit'**
  String get clearanceLimit;

  /// No description provided for @clearanceRoute.
  ///
  /// In en, this message translates to:
  /// **'Route / SID'**
  String get clearanceRoute;

  /// No description provided for @clearanceRouteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. a SID, \"as filed\" or radar vectors'**
  String get clearanceRouteHint;

  /// No description provided for @clearanceAltitude.
  ///
  /// In en, this message translates to:
  /// **'Initial altitude'**
  String get clearanceAltitude;

  /// No description provided for @clearanceCruise.
  ///
  /// In en, this message translates to:
  /// **'Filed: {altitude}'**
  String clearanceCruise(String altitude);

  /// No description provided for @clearanceFrequency.
  ///
  /// In en, this message translates to:
  /// **'Departure frequency'**
  String get clearanceFrequency;

  /// No description provided for @clearanceFrequencyInvalid.
  ///
  /// In en, this message translates to:
  /// **'COM frequency between 118.000 and 136.990'**
  String get clearanceFrequencyInvalid;

  /// No description provided for @clearanceSquawk.
  ///
  /// In en, this message translates to:
  /// **'Squawk'**
  String get clearanceSquawk;

  /// No description provided for @clearanceReadback.
  ///
  /// In en, this message translates to:
  /// **'Readback'**
  String get clearanceReadback;

  /// No description provided for @clearanceSetSquawk.
  ///
  /// In en, this message translates to:
  /// **'Squawk {code}'**
  String clearanceSetSquawk(String code);

  /// No description provided for @clearanceSquawkSet.
  ///
  /// In en, this message translates to:
  /// **'Transponder {code}'**
  String clearanceSquawkSet(String code);

  /// No description provided for @descentTitle.
  ///
  /// In en, this message translates to:
  /// **'Descent'**
  String get descentTitle;

  /// No description provided for @descentNow.
  ///
  /// In en, this message translates to:
  /// **'Top of descent reached – descend now'**
  String get descentNow;

  /// No description provided for @descentHigh.
  ///
  /// In en, this message translates to:
  /// **'Too high – descend more steeply'**
  String get descentHigh;

  /// No description provided for @descentIn.
  ///
  /// In en, this message translates to:
  /// **'TOD in'**
  String get descentIn;

  /// No description provided for @descentRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get descentRequired;

  /// No description provided for @descentTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get descentTarget;

  /// No description provided for @descentTargetVfr.
  ///
  /// In en, this message translates to:
  /// **'Pattern altitude (field + 1000 ft) 3 NM before the field, on a 3° path.'**
  String get descentTargetVfr;

  /// No description provided for @descentTargetIfr.
  ///
  /// In en, this message translates to:
  /// **'3000 ft above the field 10 NM out, on a 3° path.'**
  String get descentTargetIfr;

  /// No description provided for @flightTabProcedures.
  ///
  /// In en, this message translates to:
  /// **'Procedures'**
  String get flightTabProcedures;

  /// No description provided for @proceduresApproach.
  ///
  /// In en, this message translates to:
  /// **'Approach'**
  String get proceduresApproach;

  /// No description provided for @proceduresTransition.
  ///
  /// In en, this message translates to:
  /// **'Transition'**
  String get proceduresTransition;

  /// No description provided for @proceduresNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get proceduresNone;

  /// No description provided for @proceduresMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed approach'**
  String get proceduresMissed;

  /// No description provided for @proceduresHold.
  ///
  /// In en, this message translates to:
  /// **'hold'**
  String get proceduresHold;

  /// No description provided for @proceduresApply.
  ///
  /// In en, this message translates to:
  /// **'Insert into route'**
  String get proceduresApply;

  /// No description provided for @proceduresApplied.
  ///
  /// In en, this message translates to:
  /// **'Procedures inserted into the route'**
  String get proceduresApplied;

  /// No description provided for @proceduresApplyHint.
  ///
  /// In en, this message translates to:
  /// **'Replaces the route\'s SID, STAR and approach waypoints with the chosen procedures, with altitudes and constraints. Legs without a fix (e.g. climb to an altitude) and the missed approach stay out of the route.'**
  String get proceduresApplyHint;

  /// No description provided for @proceduresRefresh.
  ///
  /// In en, this message translates to:
  /// **'Reload from X-Plane'**
  String get proceduresRefresh;

  /// No description provided for @proceduresRunwayHint.
  ///
  /// In en, this message translates to:
  /// **'Choose the expected runways in the route to see only matching procedures.'**
  String get proceduresRunwayHint;

  /// No description provided for @proceduresSource.
  ///
  /// In en, this message translates to:
  /// **'AIRAC {airac} · {source} · loaded {date}'**
  String proceduresSource(String airac, String source, String date);

  /// No description provided for @proceduresNoHost.
  ///
  /// In en, this message translates to:
  /// **'Pair with the bridge in the settings first; procedures come from the simulator PC.'**
  String get proceduresNoHost;

  /// No description provided for @proceduresUnreachable.
  ///
  /// In en, this message translates to:
  /// **'The bridge doesn\'t answer and nothing is stored for this airport yet.'**
  String get proceduresUnreachable;

  /// No description provided for @proceduresNotFound.
  ///
  /// In en, this message translates to:
  /// **'X-Plane has no published procedures for this airport.'**
  String get proceduresNotFound;

  /// No description provided for @bridgePairTitle.
  ///
  /// In en, this message translates to:
  /// **'Pair with bridge'**
  String get bridgePairTitle;

  /// No description provided for @bridgePairIntro.
  ///
  /// In en, this message translates to:
  /// **'The Flightsim Companion Bridge runs on the PC with the simulator. Open it there and scan its QR code, or choose the PC below and type the six-digit code shown in the bridge window.'**
  String get bridgePairIntro;

  /// No description provided for @bridgeScanQr.
  ///
  /// In en, this message translates to:
  /// **'Scan QR code'**
  String get bridgeScanQr;

  /// No description provided for @bridgeFound.
  ///
  /// In en, this message translates to:
  /// **'Found in the network'**
  String get bridgeFound;

  /// No description provided for @bridgeSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching… If nothing shows up, enter the address shown in the bridge window.'**
  String get bridgeSearching;

  /// No description provided for @bridgeAddress.
  ///
  /// In en, this message translates to:
  /// **'Address of the PC'**
  String get bridgeAddress;

  /// No description provided for @bridgePort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get bridgePort;

  /// No description provided for @bridgeCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get bridgeCode;

  /// No description provided for @bridgeCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Six digits from the bridge window'**
  String get bridgeCodeHint;

  /// No description provided for @bridgePair.
  ///
  /// In en, this message translates to:
  /// **'Pair'**
  String get bridgePair;

  /// No description provided for @bridgePaired.
  ///
  /// In en, this message translates to:
  /// **'Paired with {name}'**
  String bridgePaired(String name);

  /// No description provided for @bridgeBadCode.
  ///
  /// In en, this message translates to:
  /// **'Wrong or expired code. The bridge window shows the current one.'**
  String get bridgeBadCode;

  /// No description provided for @bridgeIncompatible.
  ///
  /// In en, this message translates to:
  /// **'This bridge doesn\'t fit this app version. Update both.'**
  String get bridgeIncompatible;

  /// No description provided for @bridgeRejected.
  ///
  /// In en, this message translates to:
  /// **'The bridge refused the pairing.'**
  String get bridgeRejected;

  /// No description provided for @bridgeUnreachable.
  ///
  /// In en, this message translates to:
  /// **'No bridge answers at {address}. Is it running, and does the PC\'s firewall allow the port?'**
  String bridgeUnreachable(String address);

  /// No description provided for @bridgeQrInvalid.
  ///
  /// In en, this message translates to:
  /// **'That isn\'t a Flightsim Companion Bridge code.'**
  String get bridgeQrInvalid;

  /// No description provided for @bridgeNeedHostAndCode.
  ///
  /// In en, this message translates to:
  /// **'Choose or enter the PC and type the six-digit code.'**
  String get bridgeNeedHostAndCode;

  /// No description provided for @bridgeNotPaired.
  ///
  /// In en, this message translates to:
  /// **'Not paired with a bridge yet. Install the Flightsim Companion Bridge on the PC with the simulator and pair it here.'**
  String get bridgeNotPaired;

  /// No description provided for @bridgeRepair.
  ///
  /// In en, this message translates to:
  /// **'Pair again'**
  String get bridgeRepair;

  /// No description provided for @bridgeUnpair.
  ///
  /// In en, this message translates to:
  /// **'Unpair'**
  String get bridgeUnpair;

  /// No description provided for @settingsBridgeHint.
  ///
  /// In en, this message translates to:
  /// **'The app reaches the simulator through the Flightsim Companion Bridge on the same PC. It connects automatically and reconnects when the PC or the simulator restarts.'**
  String get settingsBridgeHint;

  /// No description provided for @simStatusUnpaired.
  ///
  /// In en, this message translates to:
  /// **'Pairing no longer valid'**
  String get simStatusUnpaired;

  /// No description provided for @simStatusNoSim.
  ///
  /// In en, this message translates to:
  /// **'Bridge connected, no simulator'**
  String get simStatusNoSim;

  /// No description provided for @simStatusConnectedTo.
  ///
  /// In en, this message translates to:
  /// **'Connected · {sim}'**
  String simStatusConnectedTo(String sim);

  /// No description provided for @simUnpairedHint.
  ///
  /// In en, this message translates to:
  /// **'The bridge no longer knows this tablet (removed there or reinstalled). Pair again.'**
  String get simUnpairedHint;

  /// No description provided for @simNoSimHint.
  ///
  /// In en, this message translates to:
  /// **'Start the simulator. For X-Plane 12, switch on its web API (Settings → Network).'**
  String get simNoSimHint;

  /// No description provided for @proceduresNoData.
  ///
  /// In en, this message translates to:
  /// **'The bridge doesn\'t know the X-Plane folder. Choose it in the bridge window.'**
  String get proceduresNoData;

  /// No description provided for @chartFoxTitle.
  ///
  /// In en, this message translates to:
  /// **'ChartFox'**
  String get chartFoxTitle;

  /// No description provided for @chartFoxLogin.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get chartFoxLogin;

  /// No description provided for @chartFoxLogout.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get chartFoxLogout;

  /// No description provided for @chartFoxLoginHint.
  ///
  /// In en, this message translates to:
  /// **'Free airport charts from ChartFox. Sign in with your ChartFox account (VATSIM).'**
  String get chartFoxLoginHint;

  /// No description provided for @chartFoxLoggedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {name}'**
  String chartFoxLoggedInAs(String name);

  /// No description provided for @chartFoxUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available right now (no connection to the app\'s service yet).'**
  String get chartFoxUnavailable;

  /// No description provided for @chartFoxLoginFailed.
  ///
  /// In en, this message translates to:
  /// **'ChartFox sign-in failed.'**
  String get chartFoxLoginFailed;

  /// No description provided for @chartFoxLoggedOut.
  ///
  /// In en, this message translates to:
  /// **'Sign in to ChartFox again.'**
  String get chartFoxLoggedOut;

  /// No description provided for @chartFoxOffline.
  ///
  /// In en, this message translates to:
  /// **'ChartFox can\'t be reached. Charts already on this device still open.'**
  String get chartFoxOffline;

  /// No description provided for @chartFoxFailed.
  ///
  /// In en, this message translates to:
  /// **'ChartFox didn\'t answer as expected.'**
  String get chartFoxFailed;

  /// No description provided for @chartFoxNoAirport.
  ///
  /// In en, this message translates to:
  /// **'ChartFox has no charts for {airport}.'**
  String chartFoxNoAirport(String airport);

  /// No description provided for @chartFoxNoCharts.
  ///
  /// In en, this message translates to:
  /// **'No charts on ChartFox.'**
  String get chartFoxNoCharts;

  /// No description provided for @chartFoxNoFile.
  ///
  /// In en, this message translates to:
  /// **'This chart is only a link on ChartFox. Sign in to ChartFox again so the app may open such links.'**
  String get chartFoxNoFile;

  /// No description provided for @chartFoxRefresh.
  ///
  /// In en, this message translates to:
  /// **'Reload list'**
  String get chartFoxRefresh;

  /// No description provided for @chartFoxAll.
  ///
  /// In en, this message translates to:
  /// **'All ChartFox charts ({count})'**
  String chartFoxAll(int count);

  /// No description provided for @chartFoxCredit.
  ///
  /// In en, this message translates to:
  /// **'Chart data powered by ChartFox'**
  String get chartFoxCredit;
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
