# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Native Win32 single-instance mutex (`Local\YTMDesktopPlayer_SingleInstance_Mutex`) that restores and focuses the existing window instead of spawning duplicate instances.
- Capture-phase Spacebar play/pause shortcut in both WebView2 (`YTMBridge`) and Flutter (`MainScreen`), excluding search/text inputs.
- Cursor-tracked wheel routing in `YTMBridge` (`elementsFromPoint`) to work around `webview_windows` sending wheel events with `point = (0, 0)`.
- Hardened GitHub Actions CI workflow (`.github/workflows/ci.yml`), MIT `LICENSE`, and `discord_client_id.example.txt`.

### Changed
- Made Discord Rich Presence fully opt-in and agnostic (no hardcoded personal Application ID). Reads `DISCORD_CLIENT_ID` from `--dart-define`, environment variable, or `discord_client_id.txt` next to the executable.
- Replaced spoofed browser `User-Agent` headers in `LyricsService` and `GeniusMeaningService` with an honest client `User-Agent`.
- Removed `android:usesCleartextTraffic="true"` from `AndroidManifest.xml` and set app label to `YTM Desktop Player`.

### Fixed
- Fixed native FFI memory leak in `DiscordService.updatePresence` and `DiscordService.dispose` by freeing all allocated `Utf8` strings and structs via `calloc.free`.
- Wrapped `seekTo` injected script in an IIFE and validated finite non-negative timestamps to avoid `const v` redeclaration errors.
- Added defensive null check in Win32 `WM_FONTCHANGE` handler (`flutter_window.cpp`).

## [1.0.0] - 2026-10-25
- Initial Flutter desktop & Android release with WebView playback, floating island pill, synced lyrics (LRCLIB), song meaning view (Genius), global media keys, system tray, and optional Discord RPC.
