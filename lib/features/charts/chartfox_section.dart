import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/chartfox/chartfox_auth.dart';
import '../../data/chartfox/chartfox_repository.dart';
import '../../data/db/database.dart';
import '../../l10n/app_localizations.dart';
import 'chart_labels.dart';

final chartFoxHome = Uri.parse('https://chartfox.org');

/// Logs into ChartFox; reports problems as a snack bar.
Future<void> chartFoxLogin(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    await context.read<ChartFoxAuth>().login();
  } on ChartFoxAuthException catch (e) {
    if (e.error == ChartFoxAuthError.cancelled) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (e.error) {
          ChartFoxAuthError.offline => l10n.chartFoxOffline,
          ChartFoxAuthError.unavailable => l10n.chartFoxUnavailable,
          _ => l10n.chartFoxLoginFailed,
        }),
      ),
    );
  }
}

/// "Chart data powered by ChartFox", linked, as ChartFox's terms require.
class ChartFoxCredit extends StatelessWidget {
  const ChartFoxCredit({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () =>
          launchUrl(chartFoxHome, mode: LaunchMode.externalApplication),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          AppLocalizations.of(context).chartFoxCredit,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.primary,
            decoration: TextDecoration.underline,
          ),
        ),
      ),
    );
  }
}

/// ChartFox charts of one airport. [compact] (kneeboard): the charts
/// already on the device as chips and a button for the full list; else the
/// full list grouped by type.
class ChartFoxSection extends StatefulWidget {
  const ChartFoxSection({
    super.key,
    required this.airport,
    this.flightId,
    this.compact = false,
  });

  final String airport;
  final int? flightId;
  final bool compact;

  @override
  State<ChartFoxSection> createState() => _ChartFoxSectionState();
}

class _ChartFoxSectionState extends State<ChartFoxSection> {
  Future<List<ChartFoxChart>>? _list;
  String? _opening;

  @override
  void didUpdateWidget(ChartFoxSection old) {
    super.didUpdateWidget(old);
    if (old.airport != widget.airport) _list = null;
  }

  Future<List<ChartFoxChart>> _load({bool refresh = false}) => _list = context
      .read<ChartFoxRepository>()
      .list(widget.airport, refresh: refresh);

  Future<void> _open(ChartFoxChart chart) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() => _opening = chart.id);
    try {
      final id = await context.read<ChartFoxRepository>().open(chart);
      router.push(
        widget.flightId == null
            ? '/charts/$id'
            : '/charts/$id?flight=${widget.flightId}',
      );
    } on ChartFoxLink catch (link) {
      // Not a file: the publisher's page, inside the app (Custom Tab).
      final opened = await launchUrl(
        link.url,
        mode: LaunchMode.inAppBrowserView,
      );
      if (!opened) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.chartFoxNoFile)));
      }
    } on ChartFoxException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(_errorText(l10n, e))));
    } finally {
      if (mounted) setState(() => _opening = null);
    }
  }

  String _errorText(AppLocalizations l10n, Object? e) =>
      switch (e is ChartFoxException ? e.error : ChartFoxError.failed) {
        ChartFoxError.notLoggedIn => l10n.chartFoxLoggedOut,
        ChartFoxError.notFound => l10n.chartFoxNoAirport(widget.airport),
        ChartFoxError.noFile => l10n.chartFoxNoFile,
        ChartFoxError.offline => l10n.chartFoxOffline,
        ChartFoxError.failed => l10n.chartFoxFailed,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final auth = context.watch<ChartFoxAuth>();
    if (!auth.isAvailable) return const SizedBox.shrink();
    if (!auth.isLoggedIn) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Text(l10n.chartFoxTitle, style: theme.textTheme.labelMedium),
            TextButton.icon(
              onPressed: () => chartFoxLogin(context),
              icon: const Icon(Icons.login, size: 18),
              label: Text(l10n.chartFoxLogin),
            ),
          ],
        ),
      );
    }
    _list ??= _load();
    return StreamBuilder<Map<String, Chart>>(
      stream: context.read<ChartFoxRepository>().watchCached([widget.airport]),
      builder: (context, cachedSnap) {
        final cached = cachedSnap.data ?? const {};
        return FutureBuilder<List<ChartFoxChart>>(
          future: _list,
          builder: (context, snap) {
            final charts = snap.data;
            Widget body;
            if (snap.connectionState != ConnectionState.done) {
              body = const Padding(
                padding: EdgeInsets.all(8),
                child: LinearProgressIndicator(),
              );
            } else if (charts == null) {
              body = Row(
                children: [
                  Expanded(
                    child: Text(
                      _errorText(l10n, snap.error),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _load(refresh: true)),
                    child: Text(l10n.retry),
                  ),
                ],
              );
            } else if (charts.isEmpty) {
              body = Text(
                l10n.chartFoxNoCharts,
                style: theme.textTheme.bodySmall,
              );
            } else if (widget.compact) {
              body = _compact(l10n, charts, cached);
            } else {
              body = _full(l10n, theme, charts, cached);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.chartFoxTitle,
                        style: theme.textTheme.labelMedium,
                      ),
                    ),
                    if (!widget.compact)
                      IconButton(
                        tooltip: l10n.chartFoxRefresh,
                        icon: const Icon(Icons.refresh),
                        onPressed: () => setState(() => _load(refresh: true)),
                      ),
                  ],
                ),
                body,
                const ChartFoxCredit(),
              ],
            );
          },
        );
      },
    );
  }

  Widget _chartIcon(ChartFoxChart c, Map<String, Chart> cached) =>
      _opening == c.id
      ? const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
      : Icon(
          cached.containsKey(c.id)
              ? Icons.offline_pin_outlined
              : chartCategoryIcon(c.type.category),
          size: 18,
        );

  /// Kneeboard: charts on the device, the rest via the sheet.
  Widget _compact(
    AppLocalizations l10n,
    List<ChartFoxChart> charts,
    Map<String, Chart> cached,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final c in charts)
          if (cached.containsKey(c.id))
            ActionChip(
              avatar: _chartIcon(c, cached),
              label: Text(c.name),
              onPressed: _opening == null ? () => _open(c) : null,
            ),
        ActionChip(
          avatar: const Icon(Icons.list, size: 18),
          label: Text(l10n.chartFoxAll(charts.length)),
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            builder: (_) => DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.7,
              builder: (context, scroll) => SingleChildScrollView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: ChartFoxSection(
                  airport: widget.airport,
                  flightId: widget.flightId,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Flight editor and sheet: every chart, grouped by type.
  Widget _full(
    AppLocalizations l10n,
    ThemeData theme,
    List<ChartFoxChart> charts,
    Map<String, Chart> cached,
  ) {
    final groups = <ChartCategory, List<ChartFoxChart>>{};
    for (final c in charts) {
      (groups[c.type.category] ??= []).add(c);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final MapEntry(key: category, value: list) in groups.entries)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            shape: const Border(),
            leading: Icon(chartCategoryIcon(category)),
            title: Text(
              '${chartCategoryLabel(l10n, category)} (${list.length})',
            ),
            initiallyExpanded: groups.length == 1,
            children: [
              for (final c in list)
                ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.only(left: 16),
                  leading: _chartIcon(c, cached),
                  title: Text(c.name),
                  subtitle: c.code == null ? null : Text(c.code!),
                  onTap: _opening == null ? () => _open(c) : null,
                ),
            ],
          ),
      ],
    );
  }
}
