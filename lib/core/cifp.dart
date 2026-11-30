/// X-Plane CIFP procedures (ARINC 424 in X-Plane's 1101 text format).
library;

import 'dart:convert';

enum ProcedureKind { sid, star, approach }

/// Altitude constraint of a leg.
enum AltitudeRule { at, atOrAbove, atOrBelow, between }

class ProcedureLeg {
  const ProcedureLeg({
    required this.fix,
    required this.region,
    required this.pathTerminator,
    this.turn,
    this.altitudeRule,
    this.altitude1Ft,
    this.altitude2Ft,
    this.altitude1Label,
    this.altitude2Label,
    this.speedLimitKt,
    this.speedAtOrBelow = true,
    this.courseDeg,
    this.distanceNm,
    this.role = '',
    this.missedApproach = false,
  });

  /// Empty for legs without a fix, e.g. a climb to an altitude (`VA`).
  final String fix;
  final String region;

  /// `IF`, `TF`, `CF`, `DF`, `RF`, `VA`, `CA`, `HM`, ...
  final String pathTerminator;

  /// `L` or `R` when the turn direction is prescribed.
  final String? turn;
  final AltitudeRule? altitudeRule;

  /// For [AltitudeRule.between]: [altitude1Ft] is the upper limit.
  final int? altitude1Ft;
  final int? altitude2Ft;

  /// As published: `5000` or `FL130`.
  final String? altitude1Label;
  final String? altitude2Label;
  final int? speedLimitKt;
  final bool speedAtOrBelow;

  /// Magnetic course of course-based legs (CF, VA, ...).
  final double? courseDeg;
  final double? distanceNm;

  /// `IAF`, `IF`, `FAF`, `MAP` or empty.
  final String role;

  /// From the first leg of the missed approach on.
  final bool missedApproach;

  /// Lookup key for positions: `DF967/ED`, runways just `RW25L`.
  String get key => fix.startsWith('RW') ? fix : '$fix/$region';

  bool get isHold => pathTerminator.startsWith('H');

  /// `5000`, `≥FL100`, `≤8000`, `FL130–FL190`; `null` without constraint.
  String? get altitudeText {
    final a = altitude1Label;
    if (altitudeRule == null || a == null) return null;
    return switch (altitudeRule!) {
      AltitudeRule.at => a,
      AltitudeRule.atOrAbove => '≥$a',
      AltitudeRule.atOrBelow => '≤$a',
      AltitudeRule.between => altitude2Label == null ? a : '$altitude2Label–$a',
    };
  }

  /// `≤220 kt`; `null` without a speed limit.
  String? get speedText => speedLimitKt == null
      ? null
      : '${speedAtOrBelow ? '≤' : ''}$speedLimitKt kt';

  /// A planning altitude for the navlog: the constraint itself, or for a
  /// window its lower limit.
  int? get planningAltitudeFt => switch (altitudeRule) {
    AltitudeRule.between => altitude2Ft ?? altitude1Ft,
    null => null,
    _ => altitude1Ft,
  };
}

/// One transition or the common part of a procedure.
class ProcedureSegment {
  const ProcedureSegment(this.transition, this.legs);

  /// `RW25C`, `RW07B` (both parallel runways), `ALL`, a fix, or empty for
  /// the common route / final approach.
  final String transition;
  final List<ProcedureLeg> legs;

  bool get isRunway => transition.startsWith('RW') || transition == 'ALL';
}

class Procedure {
  Procedure(this.kind, this.ident);

  final ProcedureKind kind;
  final String ident;

  /// Runway transitions, the common route and enroute transitions (SID,
  /// STAR) or approach transitions and the final approach (approach).
  final List<ProcedureSegment> segments = [];

  List<ProcedureSegment> get runwaySegments => kind == ProcedureKind.approach
      ? const []
      : [
          for (final s in segments)
            if (s.isRunway) s,
        ];

  /// Enroute transitions (SID, STAR) or approach transitions.
  List<String> get transitions => [
    for (final s in segments)
      if (s.transition.isNotEmpty && !s.isRunway) s.transition,
  ];

  ProcedureSegment? get _common =>
      segments.where((s) => s.transition.isEmpty).firstOrNull;

  /// Usable from or to [runway] (`25C`)? Approaches name it in the ident.
  bool servesRunway(String? runway) {
    if (runway == null || runway.isEmpty) return true;
    if (kind == ProcedureKind.approach) {
      return ApproachName.parse(ident).runway == runway.toUpperCase();
    }
    final rw = runwaySegments;
    return rw.isEmpty || rw.any((s) => _matches(s.transition, runway));
  }

  static bool _matches(String transition, String runway) {
    final r = runway.toUpperCase();
    if (transition == 'ALL') return true;
    if (transition == 'RW$r') return true;
    // RW07B: both (or all) parallel runways 07L/07C/07R.
    final digits = r.replaceAll(RegExp('[LRC]'), '');
    return transition == 'RW${digits}B';
  }

  /// The legs in flying order for [runway] and [transition].
  List<ProcedureLeg> legs({String? runway, String? transition}) {
    ProcedureSegment? runwaySeg;
    if (runway != null && runway.isNotEmpty) {
      runwaySeg = runwaySegments
          .where((s) => _matches(s.transition, runway))
          .firstOrNull;
    }
    runwaySeg ??= runwaySegments.length == 1 ? runwaySegments.first : null;
    final trans = transition == null || transition.isEmpty
        ? null
        : segments.where((s) => s.transition == transition).firstOrNull;
    final parts = switch (kind) {
      ProcedureKind.sid => [runwaySeg, _common, trans],
      ProcedureKind.star => [trans, _common, runwaySeg],
      ProcedureKind.approach => [trans, _common],
    };
    final out = <ProcedureLeg>[];
    for (final p in parts.nonNulls) {
      for (final l in p.legs) {
        // Segments join at a shared fix.
        if (out.isNotEmpty &&
            l.fix.isNotEmpty &&
            out.last.fix == l.fix &&
            l.pathTerminator == 'IF') {
          continue;
        }
        out.add(l);
      }
    }
    return out;
  }
}

/// `I25CZ` → ILS Z 25C.
class ApproachName {
  const ApproachName(this.type, this.runway, this.variant);

  factory ApproachName.parse(String ident) {
    final m = RegExp(r'^([A-Z])(\d{2}[LRC]?)([A-Z])?$').firstMatch(ident);
    if (m == null) return ApproachName(ident, null, null);
    final type = switch (m.group(1)) {
      'I' => 'ILS',
      'L' => 'LOC',
      'B' => 'LOC BC',
      'R' || 'H' => 'RNP',
      'P' => 'GPS',
      'J' => 'GLS',
      'D' => 'VOR/DME',
      'V' || 'S' => 'VOR',
      'N' => 'NDB',
      'Q' => 'NDB/DME',
      'X' => 'LDA',
      'U' => 'SDF',
      _ => m.group(1)!,
    };
    return ApproachName(type, m.group(2), m.group(3));
  }

  final String type;
  final String? runway;
  final String? variant;

  @override
  String toString() => [type, ?variant, ?runway].join(' ');
}

class AirportProcedures {
  const AirportProcedures(this.sids, this.stars, this.approaches);

  final List<Procedure> sids;
  final List<Procedure> stars;
  final List<Procedure> approaches;

  Procedure? find(ProcedureKind kind, String? ident) {
    if (ident == null) return null;
    final list = switch (kind) {
      ProcedureKind.sid => sids,
      ProcedureKind.star => stars,
      ProcedureKind.approach => approaches,
    };
    return list.where((p) => p.ident == ident).firstOrNull;
  }

  /// Parses an airport's CIFP file.
  factory AirportProcedures.parse(String cifp) {
    final byKey = <(ProcedureKind, String), Procedure>{};
    final segments = <(ProcedureKind, String, String), List<ProcedureLeg>>{};
    // Within a procedure, the final approach's missed approach starts at the
    // first leg marked 'M' and lasts to the end of the segment.
    final missed = <(ProcedureKind, String, String), bool>{};
    for (final raw in cifp.split('\n')) {
      final line = raw.trim();
      final colon = line.indexOf(':');
      if (colon < 0) continue;
      final kind = switch (line.substring(0, colon)) {
        'SID' => ProcedureKind.sid,
        'STAR' => ProcedureKind.star,
        'APPCH' => ProcedureKind.approach,
        _ => null,
      };
      if (kind == null) continue;
      final f = line.substring(colon + 1).split(';').first.split(',');
      if (f.length < 28) continue;
      String at(int i) => f[i].trim();
      final ident = at(2);
      // Approach transitions have route type A; the final has none.
      final transition = kind == ProcedureKind.approach && at(1) != 'A'
          ? ''
          : at(3);
      final segKey = (kind, ident, transition);
      byKey.putIfAbsent((kind, ident), () => Procedure(kind, ident));
      final desc = f[8].padRight(4);
      final isMissed =
          (missed[segKey] ?? false) ||
          (kind == ProcedureKind.approach && desc[2] == 'M');
      missed[segKey] = isMissed;
      segments
          .putIfAbsent(segKey, () {
            byKey[(kind, ident)]!.segments.add(
              ProcedureSegment(transition, []),
            );
            return byKey[(kind, ident)]!.segments.last.legs;
          })
          .add(
            ProcedureLeg(
              fix: at(4),
              region: at(5),
              pathTerminator: at(11),
              turn: switch (at(9)) {
                'L' || 'R' => at(9),
                _ => null,
              },
              altitudeRule: _rule(at(22), at(23)),
              altitude1Ft: _altitude(at(23)),
              altitude2Ft: _altitude(at(24)),
              altitude1Label: _label(at(23)),
              altitude2Label: _label(at(24)),
              speedLimitKt: int.tryParse(at(27)),
              speedAtOrBelow: at(26) != '+',
              courseDeg: switch (int.tryParse(at(20))) {
                final c? => c / 10,
                null => null,
              },
              distanceNm: switch (int.tryParse(at(21))) {
                final d? => d / 10,
                null => null,
              },
              role: switch (desc[3]) {
                'A' || 'C' || 'D' => 'IAF',
                'B' || 'I' => 'IF',
                'F' => 'FAF',
                'M' => 'MAP',
                _ => '',
              },
              missedApproach: isMissed,
            ),
          );
    }
    List<Procedure> of(ProcedureKind k) => [
      for (final p in byKey.values)
        if (p.kind == k) p,
    ]..sort((a, b) => a.ident.compareTo(b.ident));
    return AirportProcedures(
      of(ProcedureKind.sid),
      of(ProcedureKind.star),
      of(ProcedureKind.approach),
    );
  }

  static AltitudeRule? _rule(String description, String altitude) {
    if (altitude.isEmpty) return null;
    return switch (description) {
      '+' => AltitudeRule.atOrAbove,
      '-' => AltitudeRule.atOrBelow,
      'B' => AltitudeRule.between,
      // Glide slope intercept etc. are "at" for planning.
      _ => AltitudeRule.at,
    };
  }

  static String? _label(String s) => s.isEmpty
      ? null
      : s.startsWith('FL')
      ? s
      : int.tryParse(s)?.toString();

  /// `05000` or `FL130`.
  static int? _altitude(String s) {
    if (s.isEmpty) return null;
    if (s.startsWith('FL')) {
      final fl = int.tryParse(s.substring(2));
      return fl == null ? null : fl * 100;
    }
    return int.tryParse(s);
  }
}

/// The procedures chosen for a flight (`Flights.procedures`).
class ProcedureSelection {
  const ProcedureSelection({
    this.sid,
    this.sidTransition,
    this.star,
    this.starTransition,
    this.approach,
    this.approachTransition,
  });

  final String? sid;
  final String? sidTransition;
  final String? star;
  final String? starTransition;
  final String? approach;
  final String? approachTransition;

  /// Procedure idents used as `via` of route waypoints.
  Set<String> get idents => {?sid, ?star, ?approach};

  ProcedureSelection with_(ProcedureKind kind, String? ident, String? trans) =>
      switch (kind) {
        ProcedureKind.sid => ProcedureSelection(
          sid: ident,
          sidTransition: trans,
          star: star,
          starTransition: starTransition,
          approach: approach,
          approachTransition: approachTransition,
        ),
        ProcedureKind.star => ProcedureSelection(
          sid: sid,
          sidTransition: sidTransition,
          star: ident,
          starTransition: trans,
          approach: approach,
          approachTransition: approachTransition,
        ),
        ProcedureKind.approach => ProcedureSelection(
          sid: sid,
          sidTransition: sidTransition,
          star: star,
          starTransition: starTransition,
          approach: ident,
          approachTransition: trans,
        ),
      };

  String? ident(ProcedureKind kind) => switch (kind) {
    ProcedureKind.sid => sid,
    ProcedureKind.star => star,
    ProcedureKind.approach => approach,
  };

  String? transition(ProcedureKind kind) => switch (kind) {
    ProcedureKind.sid => sidTransition,
    ProcedureKind.star => starTransition,
    ProcedureKind.approach => approachTransition,
  };

  static ProcedureSelection? decode(String? text) {
    if (text == null || text.isEmpty) return null;
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      return null;
    }
    if (decoded is! Map) return null;
    final json = decoded;
    String? s(String k) => switch (json[k]) {
      final String v when v.isNotEmpty => v,
      _ => null,
    };
    return ProcedureSelection(
      sid: s('sid'),
      sidTransition: s('sidTransition'),
      star: s('star'),
      starTransition: s('starTransition'),
      approach: s('approach'),
      approachTransition: s('approachTransition'),
    );
  }

  String encode() => jsonEncode({
    'sid': ?sid,
    'sidTransition': ?sidTransition,
    'star': ?star,
    'starTransition': ?starTransition,
    'approach': ?approach,
    'approachTransition': ?approachTransition,
  });
}
