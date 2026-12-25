# Flutter Project Rules - ytm_desktop_player

Strict adherence to modern Google Flutter & Dart 3 guidelines:
- **Sealed Events:** Use Dart 3 `sealed class PlayerEvent` for bridge telemetries.
- **Granular Reactivity:** Use `ValueNotifier` for timeline ticks and drags; never call `setState()` from parent screens.
- **Render Boundaries:** Enforce `RepaintBoundary` on external DirectX renderers (WebView2) and interactive overlays.
- **Modern Color:** Use `.withValues(alpha: ...)` instead of `.withOpacity(...)`.
- **Modularity:** Keep files <150 lines. Keep business logic strictly in `lib/controllers/`.
- **CI / Quality:** Ensure 0 errors on `flutter analyze` and green runs on `flutter test`.
