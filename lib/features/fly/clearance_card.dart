import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:fsc_protocol/fsc_protocol.dart';

import '../../core/clearance.dart';
import '../../core/theme.dart';
import '../../data/db/database.dart';
import '../../data/repositories/flight_repository.dart';
import '../../l10n/app_localizations.dart';
import '../sim/sim_controller.dart';
import '../sim/sim_widgets.dart';

/// CRAFT: the IFR clearance as typed notes, prefilled with what the flight
/// expects, with a readback line and squawk / frequency into the sim.
class ClearanceCard extends StatefulWidget {
  const ClearanceCard({
    super.key,
    required this.data,
    this.margin = const EdgeInsets.only(bottom: 12),
  });

  final FlightWithRoute data;
  final EdgeInsetsGeometry margin;

  @override
  State<ClearanceCard> createState() => _ClearanceCardState();
}

class _ClearanceCardState extends State<ClearanceCard> {
  late Clearance _value = _initial();
  late final _limit = TextEditingController(text: _value.limit);
  late final _route = TextEditingController(text: _value.route);
  late final _altitude = TextEditingController(text: _value.altitude);
  late final _frequency = TextEditingController(text: _value.frequency);
  late final _squawk = TextEditingController(text: _value.squawk);

  /// Saved clearance, or the expected one: clearance limit = destination,
  /// route = SID from the OFP.
  Clearance _initial() {
    final saved = Clearance.decode(widget.data.flight.clearance);
    if (saved != null) return saved;
    return Clearance(
      limit: widget.data.flight.destinationIdent,
      route: widget.data.ofp?.sid ?? '',
    );
  }

  @override
  void dispose() {
    for (final c in [_limit, _route, _altitude, _frequency, _squawk]) {
      c.dispose();
    }
    super.dispose();
  }

  void _changed(Clearance value) {
    setState(() => _value = value);
    context.read<FlightRepository>().updateFlight(
      widget.data.flight.id,
      FlightsCompanion(clearance: Value(value.encode())),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final flight = widget.data.flight;
    final sim = context.watch<SimController>();
    final cruise = flight.cruiseAltitudeFt;
    final callsign = widget.data.ofp?.callsign ?? '';
    final readback = _value.readback(callsign: callsign);
    final khz = _value.frequencyKhz;
    final squawkOk = isValidSquawk(_value.squawk);
    final simSquawk = sim.snapshot?.transponderCode;

    Widget row(
      String letter,
      TextEditingController c,
      String label,
      Clearance Function(String) update, {
      String? helper,
      TextInputType? keyboard,
      List<TextInputFormatter>? formatters,
      String? error,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            margin: const EdgeInsets.only(top: 8, right: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              letter,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSecondaryContainer,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: TextField(
              controller: c,
              style: monoStyle(context),
              keyboardType: keyboard,
              inputFormatters: formatters,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: label,
                helperText: helper,
                errorText: error,
                isDense: true,
              ),
              onChanged: (v) => _changed(update(v)),
            ),
          ),
        ],
      ),
    );

    return Card(
      margin: widget.margin,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.clearanceTitle,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            row(
              'C',
              _limit,
              l10n.clearanceLimit,
              (v) => _value.copyWith(limit: v),
            ),
            row(
              'R',
              _route,
              l10n.clearanceRoute,
              (v) => _value.copyWith(route: v),
              helper: l10n.clearanceRouteHint,
            ),
            row(
              'A',
              _altitude,
              l10n.clearanceAltitude,
              (v) => _value.copyWith(altitude: v),
              helper: cruise == null
                  ? null
                  : l10n.clearanceCruise(
                      cruise >= 10000
                          ? 'FL${(cruise / 100).round()}'
                          : '$cruise ft',
                    ),
            ),
            row(
              'F',
              _frequency,
              l10n.clearanceFrequency,
              (v) => _value.copyWith(frequency: v),
              keyboard: const TextInputType.numberWithOptions(decimal: true),
              formatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              error: _value.frequency.isNotEmpty && khz == null
                  ? l10n.clearanceFrequencyInvalid
                  : null,
            ),
            row(
              'T',
              _squawk,
              l10n.clearanceSquawk,
              (v) => _value.copyWith(squawk: v),
              keyboard: TextInputType.number,
              formatters: [
                FilteringTextInputFormatter.allow(RegExp('[0-7]')),
                LengthLimitingTextInputFormatter(4),
              ],
            ),
            if (readback.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(l10n.clearanceReadback, style: theme.textTheme.labelMedium),
              const SizedBox(height: 2),
              SelectableText(readback, style: monoStyle(context)),
            ],
            if (sim.isConnected && (squawkOk || khz != null)) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (squawkOk)
                    simSquawk == int.parse(_value.squawk)
                        ? Chip(
                            avatar: const Icon(Icons.check, size: 18),
                            label: Text(l10n.clearanceSquawkSet(_value.squawk)),
                          )
                        : FilledButton.tonalIcon(
                            onPressed: () {
                              sim.squawk(_value.squawk);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    l10n.clearanceSquawkSet(_value.squawk),
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.settings_remote_outlined),
                            label: Text(l10n.clearanceSetSquawk(_value.squawk)),
                          ),
                  if (khz != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.clearanceFrequency,
                          style: theme.textTheme.bodySmall,
                        ),
                        TunableFrequency(
                          khz: khz,
                          text: _value.frequency.trim(),
                          style: monoStyle(context),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
