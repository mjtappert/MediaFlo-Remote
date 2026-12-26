# MediaFlo Remote

See and control [MediaFlo](https://github.com/mjtappert/MediaFlo) on your computers from your phone or tablet, over
Tailscale. It does what the MediaFlo Remote window does on the desktop:

- Follow and run automation: see what it set aside and why, run it now, pause it, or try a waiting file again.
- Work the file list: match files, see where each match came from (such as TMDB) and how sure it is, review the
  matches that need a look and pick the right one, and apply or remove files.
- Open one file to see what applying will do (the move, the tags, the artwork, the subtitles), search again, choose
  a different result, change the new name, artwork, or subtitles, and apply just that file.
- Rename a batch of files with a pattern, a counter, and the original name, previewed by that computer before
  anything is written. The rename can be undone in MediaFlo.
- Follow and use plugins, such as Subtext reading subtitles, Courier sending files to a server and browsing its
  folders, or AniMatch.
- Pair several computers and switch between them from the header.

Get it from the [releases page](https://github.com/mjtappert/MediaFlo-Remote/releases).

## Screenshots

| Automation | File list | One file |
| :---: | :---: | :---: |
| <img src="docs/screenshots/automation-dark.png" width="260" alt="Automation tab"> | <img src="docs/screenshots/file-list-dark.png" width="260" alt="File list with matches and their source"> | <img src="docs/screenshots/file-dark.png" width="260" alt="One file's match and what applying will do"> |

| Search again | Review matches | Batch rename |
| :---: | :---: | :---: |
| <img src="docs/screenshots/file-search-dark.png" width="260" alt="Search results for one file"> | <img src="docs/screenshots/review-matches-dark.png" width="260" alt="Review matches"> | <img src="docs/screenshots/batch-rename-dark.png" width="260" alt="Batch rename with a pattern and preview"> |

| Plugins (Subtext) | Courier | Courier folders |
| :---: | :---: | :---: |
| <img src="docs/screenshots/plugins-dark.png" width="260" alt="Subtext plugin"> | <img src="docs/screenshots/courier-dark.png" width="260" alt="Courier plugin"> | <img src="docs/screenshots/courier-browse-dark.png" width="260" alt="Browsing the server's folders for Courier"> |

| Computers | Settings | Light theme |
| :---: | :---: | :---: |
| <img src="docs/screenshots/computers-dark.png" width="260" alt="Switching computers"> | <img src="docs/screenshots/settings-dark.png" width="260" alt="Settings and About"> | <img src="docs/screenshots/file-list-light.png" width="260" alt="File list in the light theme"> |

Every screen also comes in the light theme (`docs/screenshots/*-light.png`). The app follows the device's light or
dark setting unless you pick one in Settings.

## What you need

- MediaFlo 1.17.0 or later on the computer to control, with **Settings → Remote access → Let my other computers
  connect over Tailscale** turned on. Pairing by QR code needs MediaFlo 1.17.5 or later; file details, match review,
  and batch rename need MediaFlo 1.18.0 or later.
- [Tailscale](https://tailscale.com/) on that computer and on your phone or tablet, signed in to the same tailnet.
  Nothing is opened to the internet; MediaFlo answers only computers on your tailnet that have its pairing code.

## Install

- **Android:** download `MediaFlo-Remote-<version>-arm64.apk` from the latest release and open it; nearly every phone
  from the last several years takes it. `-arm32.apk` is for older 32-bit phones. Android asks once to allow installs
  from your browser or file manager. Later builds install over earlier ones.
- **iOS:** the release has `MediaFlo-Remote-<version>-unsigned.ipa`. iOS only installs signed apps, so sign and install it
  from a Windows, Mac, or Linux computer with [Sideloadly](https://sideloadly.io/) or [AltStore](https://altstore.io/)
  and your Apple ID. With a free Apple ID the app has to be signed again every 7 days.

## Add a computer

1. On the computer, open **Settings → Remote access** in MediaFlo and choose **Show QR code** under **Pair a phone or
   tablet**.
2. In MediaFlo Remote, choose **Add computer**, then **Scan QR code**.

You can also choose **Copy link** in MediaFlo and paste the `mediaflo://pair` link in the app, or type the computer's
Tailscale name or `100.x` address, the port, and the pairing code. The pairing code controls that MediaFlo, so the app
keeps it in the phone's secure storage (the iOS Keychain or Android Keystore).

## Development

The app is Flutter, with MediaFlo's design language ported in `lib/theme` (see [docs/DESIGN.md](docs/DESIGN.md)).
`mise.toml` pins Flutter, Java 17, and the Android SDK.

```sh
mise install
flutter pub get
flutter analyze
flutter test                     # unit and widget tests, and renders screenshots to build/screenshots/
flutter build apk --release --split-per-abi  # signed with android/key.properties when present, else the debug key
```

Every push builds the APKs and an unsigned iOS app on GitHub Actions; a tag such as `v0.2.0` publishes them on a
release. `flutter test` also renders the screenshots; copy the ones the README uses from `build/screenshots/` to
`docs/screenshots/`.

- `tool/gen_icons.py` regenerates MediaFlo's line icons from MediaFlo's `mediaflo/icons.py`.
- `tool/gen_plugin_symbols.py` regenerates the plugins' own symbols from their repositories.
- `dart run flutter_launcher_icons` regenerates the app icons from `assets/brand`.

## License

MIT. See [LICENSE](LICENSE).
