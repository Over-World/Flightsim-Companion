import 'dart:convert';

/// An IFR departure clearance as written down with CRAFT: Clearance limit,
/// Route, Altitude, Frequency, Transponder.
class Clearance {
  const Clearance({
    this.limit = '',
    this.route = '',
    this.altitude = '',
    this.frequency = '',
    this.squawk = '',
  });

  final String limit;
  final String route;

  /// As written: `5000`, `FL70`, `A050`.
  final String altitude;

  /// Departure frequency in MHz as written, e.g. `120.805`.
  final String frequency;
  final String squawk;

  bool get isEmpty =>
      limit.isEmpty &&
      route.isEmpty &&
      altitude.isEmpty &&
      frequency.isEmpty &&
      squawk.isEmpty;

  /// The departure frequency in kHz if it is a COM frequency.
  int? get frequencyKhz {
    final mhz = double.tryParse(frequency.trim().replaceAll(',', '.'));
    if (mhz == null || mhz < 118 || mhz >= 137) return null;
    return (mhz * 1000).round();
  }

  /// `FL70`, `5000 ft`; `null` when empty.
  String? get altitudeText {
    final a = altitude.trim().toUpperCase().replaceAll(' ', '');
    if (a.isEmpty) return null;
    final fl = RegExp(r'^FL(\d{2,3})$').firstMatch(a);
    if (fl != null) return 'FL${int.parse(fl.group(1)!)}';
    final feet = int.tryParse(a.replaceAll(RegExp(r'FT$'), ''));
    if (feet != null) return '$feet ft';
    return altitude.trim();
  }

  /// Readback in English ICAO phraseology, as ATC expects it whatever the
  /// app's language, e.g. `Cleared to EDDM, ULKI1G departure, climb 5000
  /// ft, departure 120.805, squawk 4711, DLH100`.
  String readback({String callsign = ''}) => [
    if (limit.trim().isNotEmpty) 'Cleared to ${limit.trim()}',
    if (route.trim().isNotEmpty) _route(route.trim()),
    if (altitudeText case final a?) 'climb $a',
    if (frequency.trim().isNotEmpty) 'departure ${frequency.trim()}',
    if (squawk.trim().isNotEmpty) 'squawk ${squawk.trim()}',
    if (callsign.trim().isNotEmpty) callsign.trim(),
  ].join(', ');

  /// A bare SID name gets "departure"; anything else (e.g. "as filed",
  /// "via KNG then as filed") is read as written.
  static String _route(String r) =>
      RegExp(r'^[A-Z]{2,5}\d[A-Z]?$').hasMatch(r.toUpperCase())
      ? '${r.toUpperCase()} departure'
      : r;

  Clearance copyWith({
    String? limit,
    String? route,
    String? altitude,
    String? frequency,
    String? squawk,
  }) => Clearance(
    limit: limit ?? this.limit,
    route: route ?? this.route,
    altitude: altitude ?? this.altitude,
    frequency: frequency ?? this.frequency,
    squawk: squawk ?? this.squawk,
  );

  /// `null` for flights without a written clearance.
  static Clearance? decode(String? text) {
    if (text == null || text.isEmpty) return null;
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      return null;
    }
    if (decoded is! Map) return null;
    final json = decoded;
    String s(String k) => switch (json[k]) {
      final String v => v,
      _ => '',
    };
    return Clearance(
      limit: s('limit'),
      route: s('route'),
      altitude: s('altitude'),
      frequency: s('frequency'),
      squawk: s('squawk'),
    );
  }

  String encode() => jsonEncode({
    'limit': limit,
    'route': route,
    'altitude': altitude,
    'frequency': frequency,
    'squawk': squawk,
  });
}
