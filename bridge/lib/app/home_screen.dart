import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:fsc_protocol/fsc_protocol.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/procedure_source.dart';
import '../l10n/app_localizations.dart';
import 'bridge_controller.dart';

String simStatusText(AppLocalizations l10n, BridgeController c) {
  final s = c.simStatus;
  return switch (s.state) {
    SimState.connected => l10n.simConnected(switch (s.sim) {
      SimKind.flightgear => 'FlightGear',
      SimKind.msfs => 'MSFS',
      _ => 'X-Plane',
    }, s.simVersion ?? ''),
    SimState.waitingForFlight => l10n.simWaiting,
    SimState.noSim => l10n.simNone,
  };
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: const [
                _StatusCard(),
                _PairingCard(),
                _TabletsCard(),
                _SettingsCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Text(
                title!,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 12),
            ],
            ...children,
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.watch<BridgeController>();
    final theme = Theme.of(context);
    final state = c.simStatus.state;
    final color = switch (state) {
      SimState.connected => Colors.green,
      SimState.waitingForFlight => Colors.orange,
      SimState.noSim => theme.colorScheme.outline,
    };
    final address = c.addresses.firstOrNull;
    return _Section(
      title: null,
      children: [
        Row(
          children: [
            Icon(Icons.circle, size: 14, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                simStatusText(l10n, c),
                style: theme.textTheme.titleMedium,
              ),
            ),
          ],
        ),
        if (state == SimState.noSim) ...[
          const SizedBox(height: 8),
          Text(l10n.simNoneHint, style: theme.textTheme.bodySmall),
        ],
        const SizedBox(height: 12),
        if (c.serverError != null)
          Text(
            l10n.serverError(c.config.port, c.serverError!),
            style: TextStyle(color: theme.colorScheme.error),
          )
        else if (address != null)
          Text(
            l10n.listening('$address:${c.config.port}'),
            style: theme.textTheme.bodyMedium,
          ),
        if (c.discoveryFailed) ...[
          const SizedBox(height: 4),
          Text(l10n.discoveryFailed, style: theme.textTheme.bodySmall),
        ],
      ],
    );
  }
}

class _PairingCard extends StatefulWidget {
  const _PairingCard();

  @override
  State<_PairingCard> createState() => _PairingCardState();
}

class _PairingCardState extends State<_PairingCard> {
  String? _address;
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    // Refresh the countdown and pick up an expired code.
    _tick = Timer.periodic(const Duration(seconds: 15), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.watch<BridgeController>();
    final theme = Theme.of(context);
    final addresses = c.addresses;
    if (addresses.isEmpty) return const SizedBox.shrink();
    final address = addresses.contains(_address) ? _address! : addresses.first;
    final info = c.pairingInfo(address);
    final minutes =
        (c.pairing.codeExpires.difference(DateTime.now()).inSeconds / 60)
            .ceil()
            .clamp(0, 99);
    final code = info.code;
    return _Section(
      title: l10n.pairTitle,
      children: [
        Wrap(
          spacing: 24,
          runSpacing: 16,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(8),
              child: QrImageView(
                data: info.toUri().toString(),
                size: 180,
                backgroundColor: Colors.white,
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SelectableText(
                  '${code.substring(0, 3)} ${code.substring(3)}',
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontFamily: 'monospace',
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  l10n.pairExpires(minutes),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: c.newCode,
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.pairNewCode),
                ),
              ],
            ),
          ],
        ),
        if (addresses.length > 1) ...[
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: address,
            decoration: InputDecoration(
              labelText: l10n.pairAddress,
              isDense: true,
            ),
            items: [
              for (final a in addresses)
                DropdownMenuItem(value: a, child: Text(a)),
            ],
            onChanged: (a) => setState(() => _address = a),
          ),
        ],
        const SizedBox(height: 12),
        Text(l10n.pairHint, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _TabletsCard extends StatelessWidget {
  const _TabletsCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.watch<BridgeController>();
    final devices = c.pairing.devices;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return _Section(
      title: l10n.tabletsTitle,
      children: [
        if (devices.isEmpty) Text(l10n.tabletsEmpty),
        for (final d in devices)
          Builder(
            builder: (context) {
              final online = c.clients
                  .where((x) => x.deviceId == d.id)
                  .firstOrNull;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.tablet_android,
                  color: online != null ? Colors.green : null,
                ),
                title: Text(d.name),
                subtitle: Text(
                  online != null
                      ? l10n.tabletConnected(online.address)
                      : l10n.tabletLastSeen(
                          DateFormat.yMMMd(locale)
                              .add_Hm()
                              .format(d.lastSeen ?? d.pairedAt),
                        ),
                ),
                trailing: IconButton(
                  tooltip: l10n.tabletRemove,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        content: Text(l10n.tabletRemoveConfirm(d.name)),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: Text(l10n.cancel),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: Text(l10n.tabletRemove),
                          ),
                        ],
                      ),
                    );
                    if (ok == true) await c.revoke(d.id);
                  },
                ),
              );
            },
          ),
      ],
    );
  }
}

class _SettingsCard extends StatefulWidget {
  const _SettingsCard();

  @override
  State<_SettingsCard> createState() => _SettingsCardState();
}

class _SettingsCardState extends State<_SettingsCard> {
  late final BridgeController _c = context.read<BridgeController>();
  late final _port = TextEditingController(text: '${_c.config.port}');
  late final _xplanePort = TextEditingController(
    text: '${_c.config.xplanePort}',
  );

  @override
  void dispose() {
    _port.dispose();
    _xplanePort.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.watch<BridgeController>();
    final theme = Theme.of(context);
    final folder = c.xplaneFolder;
    final valid = folder != null && ProcedureSource(folder).isValid;
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return _Section(
      title: l10n.settingsTitle,
      children: [
        Text(l10n.xplaneFolder, style: theme.textTheme.labelLarge),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                folder == null
                    ? l10n.xplaneFolderNone
                    : valid
                    ? folder
                    : '$folder\n${l10n.xplaneFolderInvalid}',
                style: TextStyle(
                  color: folder != null && valid
                      ? null
                      : theme.colorScheme.error,
                ),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () async {
                final dir = await getDirectoryPath(initialDirectory: folder);
                if (dir != null) await c.setXPlaneFolder(dir);
              },
              child: Text(l10n.xplaneFolderChoose),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(l10n.xplaneFolderHint, style: theme.textTheme.bodySmall),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 150,
              child: TextField(
                controller: _port,
                inputFormatters: digits,
                decoration: InputDecoration(
                  labelText: l10n.bridgePort,
                  isDense: true,
                ),
              ),
            ),
            SizedBox(
              width: 190,
              child: TextField(
                controller: _xplanePort,
                inputFormatters: digits,
                decoration: InputDecoration(
                  labelText: l10n.xplanePort,
                  isDense: true,
                ),
              ),
            ),
            TextButton(
              onPressed: () => c.setPorts(
                port: int.tryParse(_port.text) ?? c.config.port,
                xplanePort:
                    int.tryParse(_xplanePort.text) ?? c.config.xplanePort,
              ),
              child: Text(l10n.apply),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.autostart),
          subtitle: Text(l10n.autostartHint),
          value: c.autostartEnabled,
          onChanged: c.setAutostart,
        ),
        Text(l10n.trayHint, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
