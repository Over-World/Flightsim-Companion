import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/holding.dart';
import '../../core/navlog.dart';
import '../../core/quantities.dart';
import '../../l10n/app_localizations.dart';
import 'e6b_cards.dart';
import 'e6b_widgets.dart';

class HoldingCard extends E6bCalculator {
  const HoldingCard({
    super.key,
    super.prefill,
    super.collapsible,
    super.initiallyExpanded,
  });

  @override
  State<HoldingCard> createState() => _HoldingState();
}

class _HoldingState extends CalcState<HoldingCard> {
  bool _right = true;

  @override
  Map<String, String> get prefill => widget.prefill;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final inbound = v('inbound'), toFix = v('toFix'), tas = v('tas');
    final h = inbound == null || toFix == null || tas == null
        ? null
        : HoldingSolution.compute(
            inboundCourse: inbound,
            rightTurns: _right,
            courseToFix: toFix,
            trueAirspeed: tas,
            windFrom: v('windDir') ?? 0,
            windSpeed: v('windSpeed') ?? 0,
            altitudeFt: v('alt') ?? 0,
          );
    String deg(double d) => '${formatCourse(d)}°';
    String time(Duration d) =>
        '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
    final entryName = switch (h?.entry) {
      HoldingEntry.direct => l10n.holdingDirect,
      HoldingEntry.parallel => l10n.holdingParallel,
      HoldingEntry.teardrop => l10n.holdingTeardrop,
      null => null,
    };
    return CalcCard(
      title: l10n.e6bHolding,
      icon: Icons.all_inclusive,
      collapsible: widget.collapsible,
      initiallyExpanded: widget.initiallyExpanded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(
                value: true,
                icon: const Icon(Icons.rotate_right),
                label: Text(l10n.holdingRight),
              ),
              ButtonSegment(
                value: false,
                icon: const Icon(Icons.rotate_left),
                label: Text(l10n.holdingLeft),
              ),
            ],
            selected: {_right},
            onSelectionChanged: (s) => setState(() => _right = s.single),
          ),
          const SizedBox(height: 16),
          FieldGrid(
            children: [
              field('inbound', l10n.holdingInboundCourse, suffix: '°'),
              field('toFix', l10n.holdingCourseToFix, suffix: '°'),
              field('tas', 'TAS', quantity: Quantity.speed),
              field('alt', l10n.holdingAltitude, quantity: Quantity.altitude),
              field('windDir', l10n.windDirection, suffix: '°'),
              field('windSpeed', l10n.windSpeed, quantity: Quantity.speed),
            ],
          ),
          ResultList([
            Result(l10n.holdingEntry, entryName, highlight: true),
            if (h?.entryHeading != null)
              Result(l10n.holdingEntryHeading, deg(h!.entryHeading!)),
            Result(
              l10n.holdingInboundHeading,
              h == null ? null : deg(h.inboundHeading),
            ),
            Result(
              l10n.holdingOutboundHeading,
              h == null ? null : deg(h.outboundHeading),
            ),
            Result(
              l10n.holdingOutboundTime,
              h == null
                  ? null
                  : h.outboundTime == null
                  ? '!'
                  : time(h.outboundTime!),
            ),
            Result(l10n.holdingLegTime, h == null ? null : time(h.legTime)),
            Result(
              l10n.holdingMaxIas,
              h == null
                  ? null
                  : (h.maxIas == null ? 'M0.83' : '${h.maxIas} kt'),
            ),
          ]),
          if (h != null) ...[
            if (h.nearSectorBoundary)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.holdingNearBoundary,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 16),
            Center(
              child: SizedBox(
                width: 260,
                height: 260,
                child: CustomPaint(
                  painter: HoldingDiagram(
                    solution: h,
                    courseToFix: toFix!,
                    colors: Theme.of(context).colorScheme,
                  ),
                ),
              ),
            ),
            Text(
              l10n.holdingDiagramHint,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

/// North-up sketch: the racetrack, the aircraft's arrival and the entry.
class HoldingDiagram extends CustomPainter {
  HoldingDiagram({
    required this.solution,
    required this.courseToFix,
    required this.colors,
  });

  final HoldingSolution solution;
  final double courseToFix;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final scale = size.shortestSide / 4.2;
    final center = size.center(Offset.zero);
    // Screen vector of a course in degrees (north up, y down).
    Offset dir(double deg) {
      final r = deg * math.pi / 180;
      return Offset(math.sin(r), -math.cos(r));
    }

    final s = solution.rightTurns ? 1.0 : -1.0;
    final u = dir(solution.inboundCourse); // inbound direction
    final v = dir(solution.inboundCourse + 90) * s; // towards holding side
    const leg = 1.4, r = 0.35;
    // Fix placed so the whole picture stays centred.
    final fix = center + (u * (leg / 2) - v * r) * scale;
    Offset p(Offset local) => fix + local * scale;

    final sector = Paint()
      ..color = colors.outlineVariant
      ..strokeWidth = 1;
    final pattern = Paint()
      ..color = colors.primary
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    final entry = Paint()
      ..color = colors.tertiary
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    // Sector lines: inbound track extended and the 70° line.
    canvas.drawLine(p(Offset.zero), p(u * 1.8), sector);
    final seventy = dir(solution.inboundCourse + s * 110);
    canvas.drawLine(p(seventy * 1.8), p(seventy * -1.8), sector);

    // Racetrack.
    final track = Path()..moveTo(p(-u * leg).dx, p(-u * leg).dy);
    track.lineTo(fix.dx, fix.dy);
    _arc(track, p(v * r), r * scale, u, v, outbound: true);
    final outEnd = p(v * 2 * r - u * leg);
    track.lineTo(outEnd.dx, outEnd.dy);
    _arc(track, p(v * r - u * leg), r * scale, u, v, outbound: false);
    canvas.drawPath(track, pattern);

    // Arrival towards the fix.
    final from = dir(courseToFix + 180);
    final start = p(from * 1.7);
    canvas.drawLine(start, fix, entry);
    _arrowHead(canvas, fix - (fix - start) * 0.25, dir(courseToFix), entry);

    // Entry path after the fix.
    final path = Path()..moveTo(fix.dx, fix.dy);
    switch (solution.entry) {
      case HoldingEntry.direct:
        break;
      case HoldingEntry.parallel:
        // Outbound on the non-holding side, turn back to the fix.
        final a = p(-u * leg - v * 0.25);
        path.lineTo(a.dx, a.dy);
        final c1 = p(-u * (leg + 0.6) - v * 0.1);
        final c2 = p(-u * (leg + 0.4) + v * 0.9);
        final b = p(-u * 0.3 + v * 0.05);
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, b.dx, b.dy);
      case HoldingEntry.teardrop:
        // 30° into the holding side, turn onto the inbound track.
        final out = dir(solution.entryHeading!);
        final a = p(out * leg * 1.05);
        path.lineTo(a.dx, a.dy);
        final c1 = a + out * (0.5 * scale);
        final c2 = p(-u * (leg + 0.5));
        final b = p(-u * (leg * 0.6));
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, b.dx, b.dy);
    }
    canvas.drawPath(path, entry);

    canvas.drawCircle(fix, 6, Paint()..color = colors.onSurface);

    // North arrow.
    final north = TextPainter(
      text: TextSpan(
        text: 'N',
        style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    north.paint(canvas, Offset(size.width - north.width - 4, 0));
  }

  /// Half circle from one leg to the other, turning towards the holding
  /// side.
  void _arc(
    Path path,
    Offset centre,
    double radius,
    Offset u,
    Offset v, {
    required bool outbound,
  }) {
    const steps = 16;
    for (var i = 1; i <= steps; i++) {
      final t = math.pi * i / steps;
      // Starts at -v (outbound turn) or +v (inbound turn) from the centre.
      final start = outbound ? -v : v;
      final forward = outbound ? u : -u;
      final pt =
          centre + (start * math.cos(t) + forward * math.sin(t)) * radius;
      path.lineTo(pt.dx, pt.dy);
    }
  }

  void _arrowHead(Canvas canvas, Offset tip, Offset d, Paint paint) {
    final side = Offset(-d.dy, d.dx);
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo((tip - d * 10 + side * 6).dx, (tip - d * 10 + side * 6).dy)
      ..moveTo(tip.dx, tip.dy)
      ..lineTo((tip - d * 10 - side * 6).dx, (tip - d * 10 - side * 6).dy);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(HoldingDiagram old) =>
      old.solution != solution ||
      old.courseToFix != courseToFix ||
      old.colors != colors;
}
