# YTM Desktop Player

An unofficial, lightweight **YouTube Music** desktop player for Windows (with an Android build), featuring synchronized lyrics, song context, global media keys, system tray support, and Discord Rich Presence.

> **Disclaimer:** This project is an independent, unofficial client and is **not** affiliated with, endorsed by, or sponsored by Google LLC, YouTube, Discord, Genius, or LRCLIB. All trademarks belong to their respective owners.

## Download

Grab the latest Windows build from the [Releases page](../../releases/latest), extract the `.zip`, and run `ytm_desktop_player.exe`.

Requires the Microsoft Edge WebView2 Runtime (preinstalled on Windows 11 and most Windows 10 systems).

## Screenshots

<p align="center">
  <img src="docs/screenshots/lyrics.png" alt="Synchronized lyrics view" width="100%">
</p>

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/story.png" alt="Song story, credits and artist bio" width="100%"></td>
    <td width="50%"><img src="docs/screenshots/home.png" alt="YouTube Music home with the floating pill" width="100%"></td>
  </tr>
  <tr>
    <td align="center"><sub>Song story, credits and artist bio</sub></td>
    <td align="center"><sub>YouTube Music with the floating pill</sub></td>
  </tr>
</table>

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
- **Floating draggable pill** with playback controls, like/dislike, audio-only mode, and quick tabs.
- **Discord Rich Presence** showing what you're listening to.
- **Global media keys** and Spacebar play/pause.
- **System tray** support with a close confirmation (minimize to tray or exit).
- **Single-instance** window: reopening the app focuses the running one.
- **Smooth sidebar scrolling** under the mouse pointer.

## License

Released under the [MIT License](LICENSE).
