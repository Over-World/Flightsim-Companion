import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

import 'app/bridge_controller.dart';
import 'app/home_screen.dart';
import 'l10n/app_localizations.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  final dir = await getApplicationSupportDirectory();
  final controller = await BridgeController.start(dir);

  final window = WindowManager.instance.getCurrent();
  if (window != null) {
    window.title = 'Flightsim Companion Bridge';
    window.setSize(const Size(560, 760).toNative(), false);
    window.minimumSize = const Size(420, 520).toNative();
    window.center();
    // `--hidden`: started with the computer, straight into the tray.
    if (args.contains('--hidden')) {
      window.hide();
    } else {
      window.show();
    }
    // Closing the window keeps the bridge running in the tray.
    window.addListener((event) {
      if (event is WindowCloseRequestedEvent) {
        event.request.cancel();
        window.hide();
      }
    });
  }

  runApp(
    ChangeNotifierProvider.value(value: controller, child: const BridgeApp()),
  );
}

class BridgeApp extends StatelessWidget {
  const BridgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness b) => ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF1E5AA8),
        brightness: b,
      ),
    );
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      home: const TrayShell(child: HomeScreen()),
    );
  }
}

/// The tray icon with "Open" and "Quit". On Linux the panel opens the menu
/// itself (no click events); elsewhere a click opens the window.
class TrayShell extends StatefulWidget {
  const TrayShell({super.key, required this.child});

  final Widget child;

  @override
  State<TrayShell> createState() => _TrayShellState();
}

class _TrayShellState extends State<TrayShell> {
  late final BridgeController _controller = context.read<BridgeController>();

  /// Kept alive for as long as the icon should show.
  TrayIcon? _tray;
  String? _tooltip;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_updateTooltip);
    WidgetsBinding.instance.addPostFrameCallback((_) => _createTray());
  }

  @override
  void dispose() {
    _controller.removeListener(_updateTooltip);
    _tray?.dispose();
    super.dispose();
  }

  void _createTray() {
    final l10n = AppLocalizations.of(context);
    final tray = TrayIcon.create();
    if (tray == null) return;
    tray.icon = ImageAsset.fromAsset(
      Platform.isWindows ? 'assets/tray_icon.ico' : 'assets/tray_icon.png',
    );
    final menu = Menu.create()!;
    MenuItem item(String label, void Function() action) {
      final i = MenuItem.createWithLabelAndType(label, MenuItemType.normal)!;
      i.addListener((event) {
        if (event is MenuItemClickedEvent) action();
      });
      return i;
    }

    menu.addItem(item(l10n.trayOpen, _show));
    menu.addSeparator();
    menu.addItem(item(l10n.trayQuit, _quit));
    tray.setContextMenu(menu);
    tray.setContextMenuTrigger(ContextMenuTrigger.rightClicked);
    tray.addListener((event) {
      if (event is TrayIconClickedEvent) _show();
    });
    tray.setVisible(true);
    _tray = tray;
    _updateTooltip();
  }

  void _updateTooltip() {
    final tray = _tray;
    if (tray == null || !mounted) return;
    final text = simStatusText(AppLocalizations.of(context), _controller);
    if (text == _tooltip) return;
    _tooltip = text;
    tray.setTooltip(text);
  }

  void _show() {
    final window = WindowManager.instance.getCurrent();
    window?.show();
    window?.focus();
  }

  Future<void> _quit() async {
    await _controller.shutdown();
    _tray?.dispose();
    exit(0);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
