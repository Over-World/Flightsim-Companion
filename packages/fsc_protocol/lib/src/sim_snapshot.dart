enum RadioKind { com, nav, adf }

/// A transponder code: four digits 0–7, e.g. `7000`.
bool isValidSquawk(String code) => RegExp(r'^[0-7]{4}$').hasMatch(code);

/// A radio of the simulated aircraft, e.g. COM1 or NAV2.
class SimRadio {
  const SimRadio(this.kind, this.number);

  final RadioKind kind;
  final int number;

  static const com1 = SimRadio(RadioKind.com, 1);
  static const com2 = SimRadio(RadioKind.com, 2);
  static const nav1 = SimRadio(RadioKind.nav, 1);
  static const nav2 = SimRadio(RadioKind.nav, 2);
  static const adf1 = SimRadio(RadioKind.adf, 1);
  static const all = [com1, com2, nav1, nav2, adf1];

  String get label => '${kind.name.toUpperCase()}$number';

  /// `com1`, `nav2`, `adf1`; `null` for an unknown name.
  static SimRadio? parse(String name) {
    final m = RegExp(r'^(com|nav|adf)(\d)$').firstMatch(name.toLowerCase());
    if (m == null) return null;
    return SimRadio(
      RadioKind.values.byName(m.group(1)!),
      int.parse(m.group(2)!),
    );
  }

  String get id => '${kind.name}$number';

  /// Radios that can tune a frequency of [khz]: COM 118–137 MHz, NAV
  /// 108–118 MHz, ADF 190–1750 kHz.
  static List<SimRadio> forFrequency(int khz) => switch (khz) {
    >= 118000 && < 137000 => const [com1, com2],
    >= 108000 && < 118000 => const [nav1, nav2],
    >= 190 && <= 1750 => const [adf1],
    _ => const [],
  };

  @override
  bool operator ==(Object other) =>
      other is SimRadio && other.kind == kind && other.number == number;

  @override
  int get hashCode => Object.hash(kind, number);

  @override
  String toString() => label;
}

/// Active and standby frequency of a radio, both in kHz.
class RadioTuning {
  const RadioTuning({this.active, this.standby});

  final int? active;
  final int? standby;
}

/// The simulator's state at one moment. Units as everywhere in the app:
/// knots, feet, kilograms, true directions.
class SimSnapshot {
  const SimSnapshot({
    this.latitude,
    this.longitude,
    this.altitudeFt,
    this.aglFt,
    this.groundSpeedKt,
    this.trackTrue,
    this.headingTrue,
    this.headingMagnetic,
    this.iasKt,
    this.verticalSpeedFpm,
    this.gLoad,
    this.onGround = true,
    this.paused = false,
    this.fuelKg,
    this.engineRunning = false,
    this.parkingBrake = false,
    this.aircraftIcao,
    this.radios = const {},
    this.transponderCode,
  });

  final double? latitude;
  final double? longitude;
  final double? altitudeFt;
  final double? aglFt;
  final double? groundSpeedKt;
  final double? trackTrue;
  final double? headingTrue;
  final double? headingMagnetic;
  final double? iasKt;
  final double? verticalSpeedFpm;
  final double? gLoad;
  final bool onGround;
  final bool paused;
  final double? fuelKg;
  final bool engineRunning;
  final bool parkingBrake;
  final String? aircraftIcao;
  final Map<SimRadio, RadioTuning> radios;

  /// Squawk as its four digits, e.g. 7000.
  final int? transponderCode;

  bool get hasPosition => latitude != null && longitude != null;

  /// Wire format of the bridge protocol; `null` values are left out.
  Map<String, Object?> toJson() => {
    'lat': ?latitude,
    'lon': ?longitude,
    'altFt': ?altitudeFt,
    'aglFt': ?aglFt,
    'gsKt': ?groundSpeedKt,
    'trackTrue': ?trackTrue,
    'hdgTrue': ?headingTrue,
    'hdgMag': ?headingMagnetic,
    'iasKt': ?iasKt,
    'vsFpm': ?verticalSpeedFpm,
    'g': ?gLoad,
    'onGround': onGround,
    'paused': paused,
    'fuelKg': ?fuelKg,
    'engine': engineRunning,
    'parkingBrake': parkingBrake,
    'icao': ?aircraftIcao,
    'squawk': ?transponderCode,
    'radios': {
      for (final e in radios.entries)
        e.key.id: {'active': ?e.value.active, 'standby': ?e.value.standby},
    },
  };

  factory SimSnapshot.fromJson(Map<String, Object?> j) {
    double? d(String k) => (j[k] as num?)?.toDouble();
    final radios = j['radios'];
    return SimSnapshot(
      latitude: d('lat'),
      longitude: d('lon'),
      altitudeFt: d('altFt'),
      aglFt: d('aglFt'),
      groundSpeedKt: d('gsKt'),
      trackTrue: d('trackTrue'),
      headingTrue: d('hdgTrue'),
      headingMagnetic: d('hdgMag'),
      iasKt: d('iasKt'),
      verticalSpeedFpm: d('vsFpm'),
      gLoad: d('g'),
      onGround: j['onGround'] != false,
      paused: j['paused'] == true,
      fuelKg: d('fuelKg'),
      engineRunning: j['engine'] == true,
      parkingBrake: j['parkingBrake'] == true,
      aircraftIcao: j['icao'] as String?,
      transponderCode: (j['squawk'] as num?)?.toInt(),
      radios: {
        if (radios is Map)
          for (final e in radios.entries)
            if ((SimRadio.parse('${e.key}'), e.value) case (
              final r?,
              final Map<Object?, Object?> t,
            ))
              r: RadioTuning(
                active: (t['active'] as num?)?.toInt(),
                standby: (t['standby'] as num?)?.toInt(),
              ),
      },
    );
  }
}
