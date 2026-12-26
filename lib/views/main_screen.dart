import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/pill_controller.dart';
import '../controllers/player_controller.dart';
import '../services/pill_position_store.dart';
import 'widgets/close_confirmation_dialog.dart';
import 'widgets/floating_island_pill.dart';
import 'widgets/karaoke_view.dart';
import 'theme/app_theme.dart';

/// Pantalla principal modular y de alto rendimiento.
/// Orquesta la vista web de YouTube Music, el overlay de letras y la píldora flotante arrastrable.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final PlayerController _player = PlayerController();
  final PillController _pill = PillController(store: FilePillPositionStore.defaultLocation());

  bool _closeDialogOpen = false;

  @override
  void initState() {
    super.initState();
    _player.onError = (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err)),
        );
      }
    };
    _player.tray.onCloseRequested = () async {
      if (!mounted || _closeDialogOpen) return;
      _closeDialogOpen = true;
      try {
        await showCloseConfirmationDialog(
          context: context,
          onExit: _player.exitGracefully,
          onMinimizeToTray: _player.minimizeToTray,
        );
      } finally {
        _closeDialogOpen = false;
      }
    };
    _player.initialize();
    _pill.load();
  }

  @override
  void dispose() {
    _pill.dispose();
    _player.dispose();
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.space) {
      return KeyEventResult.ignored;
    }
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isShiftPressed ||
        keyboard.isMetaPressed) {
      return KeyEventResult.ignored;
    }
    final focusedWidget = FocusManager.instance.primaryFocus?.context?.widget;
    if (focusedWidget is EditableText) return KeyEventResult.ignored;
    _player.togglePlayPause();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F12),
      body: Focus(
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: LayoutBuilder(
        builder: (context, constraints) {
          final windowSize = Size(constraints.maxWidth, constraints.maxHeight);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _pill.ensureInitialized(windowSize);
          });

          return Stack(
            children: [
              // Capa 1: YouTube Music WebView (Aislado con RepaintBoundary para cero invalidación DirectX)
              RepaintBoundary(
                child: ValueListenableBuilder<bool>(
                  valueListenable: _player.isWebviewReady,
                  builder: (context, isReady, _) {
                    if (!isReady) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(color: Color(0xFFFF0033)),
                            SizedBox(height: 16),
                            Text('Starting YouTube Music player...', style: TextStyle(color: Colors.white70)),
                          ],
                        ),
                      );
                    }

                    return ValueListenableBuilder<bool>(
                      valueListenable: _player.showKaraoke,
                      builder: (context, showKaraoke, _) {
                        return _player.webview.buildWidget(
                          isReady: isReady,
                          offstage: showKaraoke,
                        );
                      },
                    );
                  },
                ),
              ),

              // Capa 2: Karaoke / Letras sincronizadas
              ValueListenableBuilder<bool>(
                valueListenable: _player.showKaraoke,
                builder: (context, showKaraoke, _) {
                  if (!showKaraoke) return const SizedBox.shrink();

                  return ValueListenableBuilder(
                    valueListenable: _player.currentSong,
                    builder: (context, song, _) {
                      if (song == null) {
                        return Container(
                          color: AppColors.background,
                          child: Center(
                            child: Text(
                              'Play a track on YouTube Music to view lyrics.',
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.68)),
                            ),
                          ),
                        );
                      }
                      return KaraokeView(controller: _player, song: song);
                    },
                  );
                },
              ),

              // Capa 3: Píldora Flotante Arrastrable (120 FPS sin reconstruir el Scaffold o WebView)
              ValueListenableBuilder<Offset?>(
                valueListenable: _pill.position,
                builder: (context, offset, _) {
                  final pos = offset ?? const Offset(8, 8);

                  return Positioned(
                    left: pos.dx,
                    top: pos.dy,
                    child: RepaintBoundary(
                      child: GestureDetector(
                        onPanUpdate: (details) => _pill.onPanUpdate(details.delta, windowSize),
                        onPanEnd: (_) => _pill.onPanEnd(),
                        child: FloatingIslandPill(controller: _player),
                      ),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
      ),
    );
  }
}
