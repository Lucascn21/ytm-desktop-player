import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:path/path.dart' as p;
import 'package:screen_retriever/screen_retriever.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

import '../controllers/player_controller.dart';
import 'window_bounds_store.dart';

/// Servicio de Bandeja del Sistema (System Tray) y Gestión de Ventana.
/// Permite minimizar a la bandeja al cerrar, restaurar la app y controlar música desde el tray.
class TrayService with TrayListener, WindowListener {
  final PlayerController controller;
  final FileWindowBoundsStore _boundsStore;
  Timer? _boundsDebounce;
  Timer? _restoreTimer;
  bool _isInitialized = false;
  bool _isRestoring = false;
  Future<void> Function()? onCloseRequested;

  TrayService({required this.controller, FileWindowBoundsStore? boundsStore})
      : _boundsStore = boundsStore ?? FileWindowBoundsStore.defaultLocation();

  Future<void> initialize() async {
    if (!Platform.isWindows) return;

    try {
      await windowManager.ensureInitialized();
      final savedBounds = await _boundsStore.load();
      _isRestoring = true;
      if (savedBounds != null) {
        final displayRects = await _getDisplayRects();
        final visibleRect = FileWindowBoundsStore.resolveVisibleRect(savedBounds, displayRects);
        if (visibleRect != null) {
          await windowManager.setBounds(visibleRect);
        } else {
          await windowManager.setSize(Size(savedBounds.width, savedBounds.height));
          await windowManager.center();
        }
        if (savedBounds.isMaximized) {
          await windowManager.maximize();
        }
      }
      windowManager.addListener(this);
      _restoreTimer?.cancel();
      _restoreTimer = Timer(const Duration(milliseconds: 500), () {
        _isRestoring = false;
      });

      trayManager.addListener(this);

      // Icono de la bandeja: resolución nativa .ico
      final exeDir = p.dirname(Platform.resolvedExecutable);
      final icoPath = p.join(exeDir, 'data', 'flutter_assets', 'assets', 'app_icon.ico');
      final fallbackIco = File(icoPath).existsSync() ? icoPath : 'assets/app_icon.ico';

      await trayManager.setIcon(fallbackIco);
      await trayManager.setToolTip('YouTube Music Desktop');
      _isInitialized = true;

      // Only intercept window close once the tray icon is actually ready.
      await windowManager.setPreventClose(true);
      await updateContextMenu();
    } catch (_) {}
  }

  Future<void> updateContextMenu() async {
    if (!Platform.isWindows || !_isInitialized) return;
    try {
      final song = controller.currentSong.value;
      final isPlaying = controller.isPlaying.value;

      final songLabel = song != null ? '${song.title} - ${song.artist}' : 'YouTube Music';

      final menu = Menu(
        items: [
          MenuItem(
            key: 'info',
            label: songLabel.length > 40 ? '${songLabel.substring(0, 37)}...' : songLabel,
            disabled: true,
          ),
          MenuItem.separator(),
          MenuItem(
            key: 'play_pause',
            label: isPlaying ? 'Pause' : 'Play',
          ),
          MenuItem(
            key: 'next',
            label: 'Next track',
          ),
          MenuItem(
            key: 'prev',
            label: 'Previous track',
          ),
          MenuItem.separator(),
          MenuItem(
            key: 'show',
            label: 'Show player',
          ),
          MenuItem(
            key: 'exit',
            label: 'Exit completely',
          ),
        ],
      );

      await trayManager.setContextMenu(menu);
    } catch (_) {}
  }

  @override
  void onTrayIconMouseDown() {
    // Clic izquierdo: restaurar y traer al frente
    windowManager.show();
    windowManager.focus();
  }

  @override
  void onTrayIconRightMouseDown() {
    // Clic derecho: desplegar menú interactivo
    trayManager.popUpContextMenu();
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    switch (menuItem.key) {
      case 'play_pause':
        controller.togglePlayPause();
        break;
      case 'next':
        controller.nextTrack();
        break;
      case 'prev':
        controller.previousTrack();
        break;
      case 'show':
        windowManager.show();
        windowManager.focus();
        break;
      case 'exit':
        controller.exitGracefully();
        break;
    }
  }

  Future<List<Rect>> _getDisplayRects() async {
    try {
      final displays = await screenRetriever.getAllDisplays();
      return displays
          .where((d) => d.visiblePosition != null && d.visibleSize != null)
          .map((d) => Rect.fromLTWH(
                d.visiblePosition!.dx,
                d.visiblePosition!.dy,
                d.visibleSize!.width,
                d.visibleSize!.height,
              ))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveBoundsNow({bool force = false}) async {
    if (!Platform.isWindows || !_isInitialized || (_isRestoring && !force)) return;
    _boundsDebounce?.cancel();
    try {
      if (await windowManager.isMinimized()) return;
      if (await windowManager.isMaximized()) {
        await _boundsStore.saveMaximized();
        return;
      }
      final bounds = await windowManager.getBounds();
      await _boundsStore.save(bounds, isMaximized: false);
    } catch (_) {}
  }

  void _scheduleSaveBounds() {
    if (!_isInitialized || _isRestoring) return;
    _boundsDebounce?.cancel();
    _boundsDebounce = Timer(const Duration(milliseconds: 300), () {
      saveBoundsNow();
    });
  }

  @override
  void onWindowResized() => _scheduleSaveBounds();

  @override
  void onWindowMoved() => _scheduleSaveBounds();

  @override
  void onWindowMaximize() => saveBoundsNow();

  @override
  void onWindowUnmaximize() => _scheduleSaveBounds();

  @override
  void onWindowClose() async {
    await saveBoundsNow(force: true);
    if (onCloseRequested != null) {
      await onCloseRequested!();
    } else {
      await windowManager.hide();
    }
  }

  Future<void> dispose() async {
    if (!_isInitialized) return;
    _isInitialized = false;
    _boundsDebounce?.cancel();
    _restoreTimer?.cancel();
    trayManager.removeListener(this);
    windowManager.removeListener(this);
    try {
      await trayManager.destroy();
    } catch (_) {}
  }
}
