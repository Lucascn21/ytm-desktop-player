# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.1.0] - 2026-12-26

### Added
- **Pure-Dart Discord local IPC** (`discord-ipc-0..9` via Windows `kernel32.dll`), removing the archived `discord-rpc.dll` dependency. Supports `LISTENING` (`type: 2`), `status_display_type` (track title in member list), real progress bar timestamps (`start` + `end`), clickable `details_url`/`state_url`/`large_url`, `"Listen on YouTube Music"` button, and optional `"Song Story"` button from Genius.
- **Material 3 Expressive wavy progress bar** (`thickness: 4dp`, `amplitude: 3dp`, `wavelength: 40dp`, `gap: 4dp`, stop indicator) that animates while playing and flattens smoothly while paused or dragging.
- **Material 3 theme tokens & motion constants** (`useMaterial3: true`, unified brand accent `#FF0033`, verified type scale, dark-surface contrast upgrades, tabular figures on timestamps, and Play/Pause shape-morph animation).
- **Persistent floating pill position** saved to `%LOCALAPPDATA%\YTMDesktopPlayer\ui_state.json` (atomic writes, resize clamping, zero extra dependencies).
- **Synced volume & mute control** in the Lyrics/Story bottom bar (full slider on desktop, mute toggle on narrow windows).
- Automated tag-triggered Windows release workflow (`.github/workflows/release.yml`) with SHA-256 checksums and draft releases.
- Structured GitHub issue templates for bug reports and feature requests.

### Changed
- Throttled `YTMBridge` IPC ticks, used `.time-info` only as fallback, removed duplicate `mousemove` listener, and cached sidebar wheel scroller lookup.
- Switched `GeniusMeaningService` to lazy-fetch only when opening the Story tab, with 350 ms lyrics debounce, bounded LRU caches, and 10-minute negative caching for missing lyrics.
- Preserved parsed LRC lines in `SongInfo.copyWith` and added `devicePixelRatio`-scaled `cacheWidth`/`cacheHeight` to artwork images.
- Removed unused `cupertino_icons` dependency and grouped weekly Dependabot `pub` updates with a 7-day cooldown.
- Updated `README.md` features and privacy note.

### Fixed
- Eliminated forward/backward progress bar and lyrics jitter by preferring monotonic `video.currentTime`.
- Fixed stale duration reactivity in the bottom bar when tracks initially report `duration: 0`.
- Keyed `track_change` strictly on `title|artist` so play/pause, like, shuffle, and repeat no longer re-fetch Genius/LRCLIB.
- Hardened `TrayService` shutdown (`await trayManager.destroy()`), guarded `setPreventClose(true)` until the tray icon succeeds, and prevented post-dispose `ValueNotifier` writes.
- Closed partial-init leaks in `WindowsPlatformWebView`, added single-shot load-error retry and message validation, and logged `RegisterHotKey` registration failures.
- Sorted out-of-order LRC timestamps, hardened `PlayerEvent` numeric parsing, canceled `_clearDebounce` in `DiscordService.clear()`, rejected `userInfo` in Genius URLs, hid empty `SongConnectionsCard`, decoupled `close_confirmation_dialog` from `window_manager`, and fixed Story top padding and bottom bar breathing room.

## [1.0.0] - 2026-10-25
- Initial Flutter desktop & Android release with WebView playback, floating island pill, synced lyrics (LRCLIB), song meaning view (Genius), global media keys, system tray, and Discord Rich Presence.
