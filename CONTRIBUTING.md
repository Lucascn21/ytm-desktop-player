# Contributing

Thank you for your interest in contributing to **YTM Desktop Player**!

## Development Setup

1. Install Flutter SDK `3.44+` (Dart `3.12.1+`).
2. Run `flutter pub get`.
3. (Optional) Copy `discord_client_id.example.txt` to `discord_client_id.txt` with your own Discord Application ID.

## Before Opening a Pull Request

- Keep files focused and small (presentation widgets under 150 lines where practical).
- Use `ValueNotifier` / `ValueListenableBuilder` for high-frequency state updates and wrap WebView/overlays in `RepaintBoundary`.
- Avoid `Color.withOpacity(...)` — use `Color.withValues(alpha: ...)`.
- Run checks locally:
  ```bash
  flutter analyze
  flutter test
  ```
- Never commit secrets, `discord_client_id.txt`, keystores, or compiled binaries.
