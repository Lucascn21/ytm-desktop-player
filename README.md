# YTM Desktop Player

An unofficial, lightweight **YouTube Music** desktop player for Windows (with an Android build), featuring synchronized lyrics, song context, global media keys, system tray support, and zero-DLL Discord Rich Presence.

> **Disclaimer:** This project is an independent, unofficial client and is **not** affiliated with, endorsed by, or sponsored by Google LLC, YouTube, Discord, Genius, or LRCLIB. All trademarks, album artwork, song titles, and lyrics shown in screenshots belong to their respective owners and are displayed solely for demonstration purposes.

## Download

Grab the latest Windows build from the [Releases page](../../releases/latest), extract the `.zip`, and run `ytm_desktop_player.exe`.

Requires the Microsoft Edge WebView2 Runtime (preinstalled on Windows 11 and most Windows 10 systems).

## Screenshots

<p align="center">
  <img src="docs/screenshots/lyrics.png" alt="Synchronized lyrics view" width="100%">
  <br>
  <sub>Synchronized lyrics view</sub>
</p>

<p align="center">
  <img src="docs/screenshots/story.png" alt="Song story, credits and artist bio" width="100%">
  <br>
  <sub>Song story, credits and artist bio</sub>
</p>

<table>
  <tr>
    <td align="center" valign="middle" width="50%"><img src="docs/screenshots/discord.png" alt="Discord Rich Presence" width="360"></td>
    <td align="center" valign="middle" width="50%"><img src="docs/screenshots/close-dialog.png" alt="Close confirmation dialog" width="360"></td>
  </tr>
  <tr>
    <td align="center"><sub>Discord Rich Presence</sub></td>
    <td align="center"><sub>Close confirmation</sub></td>
  </tr>
</table>

## Features

- **Synchronized lyrics** powered by [LRCLIB](https://lrclib.net/), plus **song context, credits and artist bio** from public Genius endpoints.
- **Material 3 Expressive player bar** with a wavy progress bar (flattens when paused), Play/Pause shape-morph, like/dislike, and synced volume/mute controls.
- **Floating draggable pill** that remembers its position across restarts, with Discord RPC toggle, GPU power-saving mode, and `Web` / `Lyrics` / `Story` quick tabs.
- **Zero-DLL Discord Rich Presence** over local IPC (`Listening to...`, live progress bar, song title in member list, clickable links, and YouTube Music / Song Story buttons).
- **Global media keys** and Spacebar play/pause.
- **System tray** support with a close confirmation (minimize to tray or exit).
- **Single-instance** window: reopening the app focuses the running one.
- **Smooth sidebar scrolling** under the mouse pointer.

## Privacy

- No telemetry or analytics.
- UI preferences (floating pill position) are stored locally at `%LOCALAPPDATA%\YTMDesktopPlayer\ui_state.json`.
- Network requests go directly to YouTube Music, LRCLIB, Genius, and local Discord IPC on your machine.

## License

Released under the [PolyForm Noncommercial License 1.0.0](LICENSE) — free for personal and noncommercial use; commercial use is not permitted.
