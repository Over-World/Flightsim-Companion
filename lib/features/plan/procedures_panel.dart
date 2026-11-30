import 'package:drift/drift.dart' show Value;
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/cifp.dart';
import '../../core/settings.dart';
import '../../core/theme.dart';
import '../../data/db/database.dart';
import '../../data/procedures/procedure_repository.dart';
import '../../data/sim/bridge_token_store.dart';
import '../../data/repositories/flight_repository.dart';
import '../../l10n/app_localizations.dart';

/// Loads an airport's procedures (cache first, then the PC's procedure
/// server) and builds with the result.
class ProcedureLoader extends StatefulWidget {
  const ProcedureLoader({
    super.key,
    required this.airports,
    required this.builder,
  });

  final List<String> airports;
  final Widget Function(
    BuildContext context,
    Map<String, AsyncSnapshot<ProcedureData>> data,
    Future<void> Function() refresh,
  )
  builder;

  @override
  State<ProcedureLoader> createState() => _ProcedureLoaderState();
}

class _ProcedureLoaderState extends State<ProcedureLoader> {
  final _data = <String, AsyncSnapshot<ProcedureData>>{};

  @override
  void initState() {
    super.initState();
    _load(refresh: false);
  }

  @override
  void didUpdateWidget(ProcedureLoader old) {
    super.didUpdateWidget(old);
    if (old.airports.join() != widget.airports.join()) _load(refresh: false);
  }

  Future<void> _load({required bool refresh}) async {
    final repo = context.read<ProcedureRepository>();
    final settings = context.read<SettingsController>();
    final token = await context.read<BridgeTokenStore>().read();
    if (!mounted) return;
    final airports = widget.airports.toSet();
    setState(() {
      for (final a in airports) {
        _data[a] = const AsyncSnapshot.waiting();
      }
    });
    await Future.wait([
      for (final a in airports)
        repo
            .load(
              a,
              host: settings.bridgeHost,
              port: settings.bridgePort,
              token: token,
              refresh: refresh,
            )
            .then(
              (d) => AsyncSnapshot.withData(ConnectionState.done, d),
              onError: (Object e) => AsyncSnapshot<ProcedureData>.withError(
                ConnectionState.done,
                e,
              ),
            )
            .then((s) {
              if (mounted) setState(() => _data[a] = s);
            }),
    ]);
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _data, () => _load(refresh: true));
}

/// Flight editor tab: SID, STAR and approach with transitions from X-Plane's
/// CIFP data, their legs and constraints, and inserting them into the route.
class ProceduresPanel extends StatelessWidget {
  const ProceduresPanel(this.data, {super.key});

  final FlightWithRoute data;

  @override
  Widget build(BuildContext context) {
    final f = data.flight;
    return ProcedureLoader(
      airports: [f.departureIdent, f.destinationIdent],
      builder: (context, loaded, refresh) =>
          _ProceduresView(data, loaded, refresh),
    );
  }
}

class _ProceduresView extends StatelessWidget {
  const _ProceduresView(this.data, this.loaded, this.refresh);

  final FlightWithRoute data;
  final Map<String, AsyncSnapshot<ProcedureData>> loaded;
  final Future<void> Function() refresh;

  ProcedureSelection get _selection {
    final saved = ProcedureSelection.decode(data.flight.procedures);
    if (saved != null) return saved;
    // An imported OFP brings SID and STAR.
    final dep = loaded[data.flight.departureIdent]?.data?.procedures;
    final dest = loaded[data.flight.destinationIdent]?.data?.procedures;
    return ProcedureSelection(
      sid: dep?.find(ProcedureKind.sid, data.ofp?.sid)?.ident,
      star: dest?.find(ProcedureKind.star, data.ofp?.star)?.ident,
    );
  }

  Future<void> _save(BuildContext context, ProcedureSelection s) =>
      context.read<FlightRepository>().updateFlight(
        data.flight.id,
        FlightsCompanion(procedures: Value(s.encode())),
      );

  Future<void> _apply(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final f = data.flight;
    final dep = loaded[f.departureIdent]?.data;
    final dest = loaded[f.destinationIdent]?.data;
    final s = _selection;
    final w = data.waypoints;
    List<FlightWaypointsCompanion> of(
      ProcedureData? d,
      ProcedureKind kind,
      String? runway,
      FlightWaypoint? speedsFrom,
    ) {
      final p = d?.procedures.find(kind, s.ident(kind));
      if (d == null || p == null) return const [];
      return procedureWaypoints(
        d,
        p,
        runway: runway,
        transition: s.transition(kind),
        tasKt: speedsFrom?.tasKt,
        fuelFlowLph: speedsFrom?.fuelFlowLph,
      );
    }

    // Every route waypoint flown on one of these airports' procedures is
    // replaced, also an OFP's SID/STAR.
    final replace = {
      ...?dep?.procedures.sids.map((p) => p.ident),
      ...?dest?.procedures.stars.map((p) => p.ident),
      ...?dest?.procedures.approaches.map((p) => p.ident),
    };
    final repo = context.read<FlightRepository>();
    await repo.applyProcedures(
      f.id,
      departure: of(
        dep,
        ProcedureKind.sid,
        f.departureRunway,
        w.length > 1 ? w[1] : null,
      ),
      arrival: [
        ...of(dest, ProcedureKind.star, f.arrivalRunway, w.last),
        ...of(dest, ProcedureKind.approach, f.arrivalRunway, w.last),
      ],
      replace: replace,
    );
    await repo.updateFlight(
      f.id,
      FlightsCompanion(procedures: Value(s.encode())),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.proceduresApplied)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final f = data.flight;
    final dep = loaded[f.departureIdent];
    final dest = loaded[f.destinationIdent];
    final s = _selection;
    final anyData = dep?.data != null || dest?.data != null;
    final info = dep?.data ?? dest?.data;
    final theme = Theme.of(context);

    Widget section(
      String title,
      AsyncSnapshot<ProcedureData>? snap,
      List<(ProcedureKind, String?)> kinds,
    ) {
      final Widget body;
      if (snap == null || snap.connectionState == ConnectionState.waiting) {
        body = const Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        );
      } else if (snap.data case final d?) {
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (kind, runway) in kinds)
              _ProcedurePicker(
                kind: kind,
                procedures: d.procedures,
                runway: runway,
                selection: s,
                onChanged: (sel) => _save(context, sel),
              ),
          ],
        );
      } else {
        body = _ErrorText(snap.error);
      }
      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 12),
              body,
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        section(
          '${l10n.flightDeparture} · ${f.departureIdent}'
          '${f.departureRunway == null ? '' : ' · ${f.departureRunway}'}',
          dep,
          [(ProcedureKind.sid, f.departureRunway)],
        ),
        section(
          '${l10n.flightDestination} · ${f.destinationIdent}'
          '${f.arrivalRunway == null ? '' : ' · ${f.arrivalRunway}'}',
          dest,
          [
            (ProcedureKind.star, f.arrivalRunway),
            (ProcedureKind.approach, f.arrivalRunway),
          ],
        ),
        if (f.departureRunway == null || f.arrivalRunway == null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              l10n.proceduresRunwayHint,
              style: theme.textTheme.bodySmall,
            ),
          ),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: anyData && s.idents.isNotEmpty
                  ? () => _apply(context)
                  : null,
              icon: const Icon(Icons.alt_route),
              label: Text(l10n.proceduresApply),
            ),
            OutlinedButton.icon(
              onPressed: refresh,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.proceduresRefresh),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(l10n.proceduresApplyHint, style: theme.textTheme.bodySmall),
        if (info != null) ...[
          const SizedBox(height: 8),
          Text(
            l10n.proceduresSource(
              info.airac ?? '–',
              info.source == 'custom' ? 'Custom Data' : 'X-Plane default data',
              DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
                  .format(info.fetchedAt),
            ),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.error);

  final Object? error;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final e = error is ProcedureException
        ? (error as ProcedureException).error
        : ProcedureError.unreachable;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(switch (e) {
          ProcedureError.noHost => l10n.proceduresNoHost,
          ProcedureError.unreachable => l10n.proceduresUnreachable,
          ProcedureError.unauthorized => l10n.simUnpairedHint,
          ProcedureError.noData => l10n.proceduresNoData,
          ProcedureError.notFound => l10n.proceduresNotFound,
        }),
        if (e != ProcedureError.notFound)
          TextButton(
            onPressed: () => context.go('/settings'),
            child: Text(l10n.navSettings),
          ),
      ],
    );
  }
}

class _ProcedurePicker extends StatelessWidget {
  const _ProcedurePicker({
    required this.kind,
    required this.procedures,
    required this.runway,
    required this.selection,
    required this.onChanged,
  });

  final ProcedureKind kind;
  final AirportProcedures procedures;
  final String? runway;
  final ProcedureSelection selection;
  final ValueChanged<ProcedureSelection> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final all = switch (kind) {
      ProcedureKind.sid => procedures.sids,
      ProcedureKind.star => procedures.stars,
      ProcedureKind.approach => procedures.approaches,
    };
    final list = [
      for (final p in all)
        if (p.servesRunway(runway)) p,
    ];
    final selected = procedures.find(kind, selection.ident(kind));
    final transitions = selected?.transitions ?? const <String>[];
    final transition = transitions.contains(selection.transition(kind))
        ? selection.transition(kind)
        : null;
    String name(Procedure p) => kind == ProcedureKind.approach
        ? '${ApproachName.parse(p.ident)}  (${p.ident})'
        : p.ident;
    final label = switch (kind) {
      ProcedureKind.sid => 'SID',
      ProcedureKind.star => 'STAR',
      ProcedureKind.approach => l10n.proceduresApproach,
    };
    final legs =
        selected?.legs(runway: runway, transition: transition) ?? const [];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 240,
                child: DropdownButtonFormField<String?>(
                  key: ValueKey(
                    '${kind.name}-${selected?.ident}-${list.length}',
                  ),
                  initialValue: selected?.ident,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: label, isDense: true),
                  items: [
                    DropdownMenuItem(
                      value: null,
                      child: Text(l10n.proceduresNone),
                    ),
                    for (final p in list)
                      DropdownMenuItem(
                        value: p.ident,
                        child: Text(name(p), overflow: TextOverflow.ellipsis),
                      ),
                    // Keep a choice that doesn't fit the runway visible.
                    if (selected != null && !list.contains(selected))
                      DropdownMenuItem(
                        value: selected.ident,
                        child: Text(name(selected)),
                      ),
                  ],
                  onChanged: (v) => onChanged(selection.with_(kind, v, null)),
                ),
              ),
              if (transitions.isNotEmpty)
                SizedBox(
                  width: 200,
                  child: DropdownButtonFormField<String?>(
                    key: ValueKey('${kind.name}-t-${selected?.ident}'),
                    initialValue: transition,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.proceduresTransition,
                      isDense: true,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(l10n.proceduresNone),
                      ),
                      for (final t in transitions)
                        DropdownMenuItem(value: t, child: Text(t)),
                    ],
                    onChanged: (v) =>
                        onChanged(selection.with_(kind, selected!.ident, v)),
                  ),
                ),
            ],
          ),
          if (legs.isNotEmpty) ...[
            const SizedBox(height: 8),
            ProcedureLegList(legs),
          ],
        ],
      ),
    );
  }
}

/// Legs with constraints, e.g. `DF680  IF  ≥4000  ≤220 kt`; the missed
/// approach set apart.
class ProcedureLegList extends StatelessWidget {
  const ProcedureLegList(this.legs, {super.key});

  final List<ProcedureLeg> legs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final mono = monoStyle(context, base: theme.textTheme.bodyMedium);
    final rows = <Widget>[];
    var missed = false;
    for (final l in legs) {
      if (l.missedApproach && !missed) {
        missed = true;
        rows.add(
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 2),
            child: Text(
              l10n.proceduresMissed,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.tertiary,
              ),
            ),
          ),
        );
      }
      final what = l.fix.isNotEmpty
          ? l.fix
          : [
              l.pathTerminator,
              if (l.courseDeg != null)
                '${l.courseDeg!.round().toString().padLeft(3, '0')}°',
            ].join(' ');
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              SizedBox(
                width: 96,
                child: Text(
                  what,
                  style: mono.copyWith(
                    color: missed ? theme.colorScheme.onSurfaceVariant : null,
                  ),
                ),
              ),
              SizedBox(
                width: 44,
                child: Text(l.role, style: theme.textTheme.labelSmall),
              ),
              Expanded(
                child: Text(
                  [
                    ?l.altitudeText,
                    ?l.speedText,
                    if (l.isHold) l10n.proceduresHold,
                    if (l.turn != null) l.turn == 'L' ? '↺' : '↻',
                  ].join('  '),
                  style: mono,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }
}

/// Kneeboard: the chosen SID before takeoff, STAR and approach after it.
class FlightProceduresCard extends StatelessWidget {
  const FlightProceduresCard(
    this.data, {
    super.key,
    required this.arrival,
    this.margin = const EdgeInsets.only(bottom: 12),
  });

  final FlightWithRoute data;
  final bool arrival;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final f = data.flight;
    final sel = ProcedureSelection.decode(f.procedures);
    if (sel == null) return const SizedBox.shrink();
    final kinds = arrival
        ? [ProcedureKind.star, ProcedureKind.approach]
        : [ProcedureKind.sid];
    if (kinds.every((k) => sel.ident(k) == null)) {
      return const SizedBox.shrink();
    }
    final airport = arrival ? f.destinationIdent : f.departureIdent;
    final runway = arrival ? f.arrivalRunway : f.departureRunway;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ProcedureLoader(
      airports: [airport],
      builder: (context, loaded, _) {
        final d = loaded[airport]?.data;
        return Card(
          margin: margin,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${l10n.flightTabProcedures} · $airport',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                for (final k in kinds)
                  if (d?.procedures.find(k, sel.ident(k)) case final p?) ...[
                    const SizedBox(height: 12),
                    Text(
                      [
                        k == ProcedureKind.approach
                            ? '${ApproachName.parse(p.ident)}'
                            : p.ident,
                        ?sel.transition(k),
                      ].join(' · '),
                      style: monoStyle(
                        context,
                        base: theme.textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ProcedureLegList(
                      p.legs(runway: runway, transition: sel.transition(k)),
                    ),
                  ],
                if (d == null && loaded[airport]?.hasError == true)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _ErrorText(loaded[airport]!.error),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
