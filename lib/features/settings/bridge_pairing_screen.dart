import 'dart:async';

import 'package:bonsoir/bonsoir.dart';
import 'package:flutter/services.dart';
import 'package:fsc_protocol/fsc_protocol.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../core/settings.dart';
import '../../core/theme.dart';
import '../../data/sim/bridge_token_store.dart';
import '../../l10n/app_localizations.dart';
import '../sim/sim_controller.dart';
import '../sim/sim_widgets.dart';

/// Pairs the app with the desktop bridge: a bridge found on the network or
/// typed in, plus the six-digit code from the bridge window – or both at
/// once from its QR code.
class BridgePairingScreen extends StatefulWidget {
  const BridgePairingScreen({super.key});

  @override
  State<BridgePairingScreen> createState() => _BridgePairingScreenState();
}

/// A bridge announced on the LAN via mDNS.
typedef _Found = ({String name, String host, int port});

class _BridgePairingScreenState extends State<BridgePairingScreen> {
  final _host = TextEditingController();
  final _port = TextEditingController(text: '$defaultBridgePort');
  final _code = TextEditingController();
  final _found = <String, _Found>{};
  BonsoirDiscovery? _discovery;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _discover();
  }

  @override
  void dispose() {
    _discovery?.stop();
    _host.dispose();
    _port.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _discover() async {
    try {
      final d = BonsoirDiscovery(type: bridgeServiceType);
      await d.initialize();
      d.eventStream?.listen((event) {
        switch (event) {
          case BonsoirDiscoveryServiceFoundEvent(:final service):
            service.resolve(d.serviceResolver);
          case BonsoirDiscoveryServiceResolvedEvent(:final service) ||
              BonsoirDiscoveryServiceUpdatedEvent(:final service):
            // IPv4 first: link-local IPv6 needs a scope the URL can't hold.
            final host =
                service.hostAddresses
                    .where((a) => !a.contains(':'))
                    .firstOrNull ??
                service.hostAddresses.firstOrNull;
            if (host == null || !mounted) return;
            setState(
              () => _found[service.name] = (
                name: service.attributes['name'] ?? service.name,
                host: host,
                port: service.port,
              ),
            );
          case BonsoirDiscoveryServiceLostEvent(:final service):
            if (mounted) setState(() => _found.remove(service.name));
          default:
            break;
        }
      });
      await d.start();
      _discovery = d;
    } on Object {
      // No mDNS (e.g. in tests): QR code and manual entry still work.
    }
  }

  Future<void> _scan() async {
    final text = await Navigator.of(context)
        .push<String>(MaterialPageRoute(builder: (_) => const _QrScanner()));
    if (text == null || !mounted) return;
    final info = PairingInfo.parse(text);
    if (info == null) {
      setState(() => _error = AppLocalizations.of(context).bridgeQrInvalid);
      return;
    }
    _host.text = info.host;
    _port.text = '${info.port}';
    _code.text = info.code;
    await _pair();
  }

  void _choose(_Found f) {
    setState(() {
      _host.text = f.host;
      _port.text = '${f.port}';
      _error = null;
    });
  }

  Future<void> _pair() async {
    final l10n = AppLocalizations.of(context);
    final host = _host.text.trim();
    final port = int.tryParse(_port.text) ?? defaultBridgePort;
    final code = _code.text.replaceAll(RegExp(r'\s'), '');
    if (host.isEmpty || code.length != 6) {
      setState(() => _error = l10n.bridgeNeedHostAndCode);
      return;
    }
    final settings = context.read<SettingsController>();
    final tokens = context.read<BridgeTokenStore>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final (token, client) = await BridgeClient.pair(
        host: host,
        port: port,
        code: code,
        device: bridgeDeviceName,
      );
      final name = client.welcome.bridgeName;
      await client.close();
      await tokens.write(token);
      await settings.setBridge(host: host, port: port, name: name);
      messenger.showSnackBar(SnackBar(content: Text(l10n.bridgePaired(name))));
      navigator.pop();
    } on BridgeRejected catch (e) {
      setState(
        () => _error = switch (e.code) {
          BridgeErrorCode.badPairingCode => l10n.bridgeBadCode,
          BridgeErrorCode.protocol => l10n.bridgeIncompatible,
          _ => l10n.bridgeRejected,
        },
      );
    } on BridgeUnreachable {
      setState(() => _error = l10n.bridgeUnreachable('$host:$port'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.bridgePairTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(l10n.bridgePairIntro, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _busy ? null : _scan,
                icon: const Icon(Icons.qr_code_scanner),
                label: Text(l10n.bridgeScanQr),
              ),
              const SizedBox(height: 24),
              Text(l10n.bridgeFound, style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              if (_found.isEmpty)
                Row(
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.bridgeSearching,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              for (final f in _found.values)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.computer),
                  title: Text(f.name),
                  subtitle: Text('${f.host}:${f.port}'),
                  selected: _host.text == f.host,
                  onTap: () => _choose(f),
                ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _host,
                      keyboardType: TextInputType.url,
                      autocorrect: false,
                      decoration: InputDecoration(
                        labelText: l10n.bridgeAddress,
                        hintText: '192.168.1.20',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _port,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(labelText: l10n.bridgePort),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _code,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')),
                  LengthLimitingTextInputFormatter(7),
                ],
                style: monoStyle(context, base: theme.textTheme.headlineSmall),
                decoration: InputDecoration(
                  labelText: l10n.bridgeCode,
                  helperText: l10n.bridgeCodeHint,
                ),
                onSubmitted: (_) => _pair(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
              ],
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: _busy ? null : _pair,
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.bridgePair),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-screen camera that returns the first QR code's text.
class _QrScanner extends StatefulWidget {
  const _QrScanner();

  @override
  State<_QrScanner> createState() => _QrScannerState();
}

class _QrScannerState extends State<_QrScanner> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.bridgeScanQr)),
      body: MobileScanner(
        onDetect: (capture) {
          final text = capture.barcodes
              .map((b) => b.rawValue)
              .nonNulls
              .firstOrNull;
          if (text == null || _done) return;
          _done = true;
          Navigator.of(context).pop(text);
        },
      ),
    );
  }
}

/// Settings and onboarding: which bridge is paired, its state, and the way
/// to (re)pair or unpair.
class BridgeConnectionCard extends StatelessWidget {
  const BridgeConnectionCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = context.watch<SettingsController>();
    final sim = context.watch<SimController>();
    final theme = Theme.of(context);
    void openPairing() => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const BridgePairingScreen()),
    );
    if (!settings.isPaired) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.bridgeNotPaired, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: openPairing,
            icon: const Icon(Icons.link),
            label: Text(l10n.bridgePairTitle),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.computer),
          title: Text(
            settings.bridgeName.isEmpty
                ? settings.bridgeHost
                : settings.bridgeName,
          ),
          subtitle: Text(
            '${settings.bridgeHost}:${settings.bridgePort} · '
            '${simStatusText(l10n, sim)}',
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton(
              onPressed: openPairing,
              child: Text(l10n.bridgeRepair),
            ),
            TextButton(
              onPressed: () async {
                await context.read<BridgeTokenStore>().delete();
                await settings.clearBridge();
              },
              child: Text(l10n.bridgeUnpair),
            ),
          ],
        ),
      ],
    );
  }
}
