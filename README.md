# YTM Desktop Player

An unofficial, lightweight, open-source **YouTube Music** wrapper built with **Flutter** (Windows Desktop + Android), featuring synchronized lyrics, song context, global media keys, system tray support, and optional Discord Rich Presence.

> **Disclaimer:** This project is an independent, unofficial client and is **not** affiliated with, endorsed by, or sponsored by Google LLC, YouTube, Discord, Genius, or LRCLIB. All trademarks belong to their respective owners.

## Features

- **Windows Desktop (WebView2)** & **Android (`webview_flutter`)** support via a shared layered architecture (`PlatformWebView` abstraction).
- **Single-instance Win32 guard**: reopening the app restores and focuses the running window (including from the system tray).
- **Floating draggable pill** with playback controls, like/dislike, audio-only mode, and quick tabs.
- **Synchronized lyrics** powered by [LRCLIB](https://lrclib.net/) and **song context / credits / bio** fetched from public Genius endpoints.
- **Global media keys** on Windows (`RegisterHotKey` + `WM_APPCOMMAND`) and Spacebar play/pause (ignoring text/search inputs).
- **Cursor-aware mouse wheel routing** inside WebView2 so sidebars and nested lists scroll cleanly under the pointer.
- **Optional Discord Rich Presence** (disabled by default until you supply your own Discord Application ID).

## Configuration (Optional Discord Rich Presence)

Discord Rich Presence is **opt-in and completely agnostic**—no personal Application ID is hardcoded.

To enable it, provide your own numeric **Discord Application ID** via any of these methods:

1. **File next to the executable:** copy `discord_client_id.example.txt` to `discord_client_id.txt` in the same folder as `ytm_desktop_player.exe` (and replace the placeholder with your numeric ID).
2. **Environment variable:** set `DISCORD_CLIENT_ID` before launching.
3. **Build-time define:**
   ```bash
   flutter build windows --release --dart-define=DISCORD_CLIENT_ID=YOUR_APP_ID
   ```

> **Note:** On Windows, Discord RPC dynamically loads `discord-rpc.dll` from the executable directory. If the DLL or Client ID is absent, the player runs normally without Discord integration.

## Getting Started (Build from Source)

### Prerequisites
- Flutter SDK `>= 3.44` (Dart `>= 3.12.1`)
- Windows: Visual Studio Build Tools with *Desktop development with C++* and Edge WebView2 Runtime.
- Android: Android SDK (minSdk 24) and JDK 17.

### Run Checks & Tests
```bash
flutter pub get
flutter analyze
flutter test
```

### Build Windows Release
```bash
flutter build windows --release
```
Output is generated in `build/windows/x64/runner/Release/`.

### Build Android Release
```bash
flutter build apk --release --split-per-abi
```
*(To sign Android release APKs with your own keystore, copy `android/key.properties.example` to `android/key.properties` and fill in your credentials. Without `android/key.properties`, Gradle falls back to debug signing for local testing.)*

## Architecture

```text
lib/
├── controllers/      # Pure state holders (ValueNotifier-driven)
├── domain/           # Sealed event hierarchy & exhaustive pattern matching
├── models/           # SongInfo, LyricLine, SongMeaning
├── services/         # WebView contracts, JS bridge, LRCLIB, Genius, Discord FFI, Tray, Media Keys
└── views/            # Granular Flutter UI isolated with RepaintBoundary
```

## License

Released under the [MIT License](LICENSE).
