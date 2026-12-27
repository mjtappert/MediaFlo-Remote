# MediaFlo Remote

See and control [MediaFlo](https://github.com/mjtappert/MediaFlo) on your computers from your phone or tablet, over
Tailscale or on your local network. It does what the MediaFlo Remote window does on the desktop:

- Follow and run automation: see what it set aside and why, run it now, pause it, or try a waiting file again.
- Work the file queue: match files, see where each match came from (such as TMDB) and how sure it is, review the
  matches that need a look and pick the right one, and apply or remove files. When a file would replace one already
  there, the app asks first.
- Open one file to see its show's or movie's poster and what applying will do (the move, the tags, the artwork, the
  subtitles), search again, choose a different result, change the new name, artwork, or subtitles, grab a frame from
  the video as its artwork, choose which media server artwork is saved (show and season posters, backgrounds, and the
  rest), and apply just that file.
- Rename a batch of files with a pattern, a counter, and the original name, previewed by that computer before
  anything is written. The rename can be undone in MediaFlo.
- Follow and use plugins, such as Subtext reading subtitles, Courier sending files to a server and browsing its
  folders, or AniMatch.
- See how files move on that computer with AutomationFlo, from a card on the Automation tab: where they come from,
  what its plugins do with them, and where they end up, with what needs a look. Tap a tile for its folders and where
  it is set up (with MediaFlo 1.18.4).
- Pair several computers and switch between them from the header.

Get it from the [releases page](https://github.com/mjtappert/MediaFlo-Remote/releases).

## Screenshots

| Automation | File queue | One file |
| :---: | :---: | :---: |
| <img src="docs/screenshots/automation-dark.png" width="260" alt="Automation tab"> | <img src="docs/screenshots/file-list-dark.png" width="260" alt="File queue with matches and their source"> | <img src="docs/screenshots/file-dark.png" width="260" alt="One file's match and what applying will do"> |

| AutomationFlo | Where files end up | A tile's card |
| :---: | :---: | :---: |
| <img src="docs/screenshots/automationflo-dark.png" width="260" alt="AutomationFlo: watch folders, files added by hand, and the AniMatch and Subtext plugins, each with where it sends files"> | <img src="docs/screenshots/automationflo-more-dark.png" width="260" alt="AutomationFlo further down: MediaFlo, media server artwork, Courier uploading, and the Movies and TV Shows folders"> | <img src="docs/screenshots/automationflo-card-dark.png" width="260" alt="Courier's card: what it does, where it uploads, and where it is set up"> |

| Search again | Review matches | Batch rename |
| :---: | :---: | :---: |
| <img src="docs/screenshots/file-search-dark.png" width="260" alt="Search results for one file"> | <img src="docs/screenshots/review-matches-dark.png" width="260" alt="Review matches"> | <img src="docs/screenshots/batch-rename-dark.png" width="260" alt="Batch rename with a pattern and preview"> |

| Metadata | Artwork | Grab frame |
| :---: | :---: | :---: |
| <img src="docs/screenshots/file-metadata-dark.png" width="260" alt="The metadata that changes, as a table"> | <img src="docs/screenshots/file-artwork-dark.png" width="260" alt="An episode still at its own shape, with the artwork choices"> | <img src="docs/screenshots/grab-frame-dark.png" width="260" alt="Grab a frame from the video"> |

| Media server artwork | Replacing a file | |
| :---: | :---: | :---: |
| <img src="docs/screenshots/file-server-art-dark.png" width="260" alt="Switches for show and season posters and other media server artwork"> | <img src="docs/screenshots/apply-replace-dark.png" width="260" alt="Asked before applying a file that replaces one already there"> | |

| Plugins (Subtext) | Courier | Courier folders |
| :---: | :---: | :---: |
| <img src="docs/screenshots/plugins-dark.png" width="260" alt="Subtext plugin"> | <img src="docs/screenshots/courier-dark.png" width="260" alt="Courier plugin"> | <img src="docs/screenshots/courier-browse-dark.png" width="260" alt="Browsing the server's folders for Courier"> |

| Computers | Settings | Light theme |
| :---: | :---: | :---: |
| <img src="docs/screenshots/computers-dark.png" width="260" alt="Switching computers"> | <img src="docs/screenshots/settings-dark.png" width="260" alt="Settings and About"> | <img src="docs/screenshots/file-list-light.png" width="260" alt="File queue in the light theme"> |

Every screen also comes in the light theme (`docs/screenshots/*-light.png`). The app follows the device's light or
dark setting unless you pick one in Settings.

## What you need

- MediaFlo 1.17.0 or later on the computer to control, with **Settings → Remote access → Let my other computers
  connect over Tailscale** turned on. Pairing by QR code needs MediaFlo 1.17.5 or later; file details, match review,
  and batch rename need 1.18.0 or later; posters, Grab frame, and the local network need 1.18.1 or later; asking before replacing a file and the media server artwork switches need 1.18.2 or later; AutomationFlo needs 1.18.4 or later; searching the file queue past its first 500 files, a file's one-line summary, and following the computer's theme need 1.19.0 or later.
- A way for the phone to reach it, either or both of:
  - [Tailscale](https://tailscale.com/) on that computer and on your phone or tablet, signed in to the same tailnet,
    to reach it from anywhere.
  - The same Wi-Fi or wired network, with **Also let devices on my local network connect** turned on under
    **Settings → Remote access** in MediaFlo. On Windows, choose **Allow through Windows Firewall** again after
    turning it on.

  Nothing is opened to the internet. MediaFlo answers only your tailnet and, when you turn it on, your local network,
  and only with its pairing code.

## Install

- **Android:** download `MediaFlo-Remote-<version>-arm64.apk` from the latest release and open it; nearly every phone
  from the last several years takes it. `-arm32.apk` is for older 32-bit phones. Android asks once to allow installs
  from your browser or file manager. Later builds install over earlier ones.
- **iOS (iOS 14 or later):** the release has `MediaFlo-Remote-<version>-unsigned.ipa`. iOS only installs signed apps,
  so sign and install it with your Apple ID:
  1. Install [Sideloadly](https://sideloadly.io/) on a Windows or Mac computer, or [AltStore](https://altstore.io/)
     (AltServer on Windows or Mac; [AltServer-Linux](https://github.com/NyaMisty/AltServer-Linux) on Linux).
  2. Connect the iPhone or iPad by cable and trust the computer when asked.
  3. Drag the `.ipa` into Sideloadly, enter your Apple ID, and choose **Start**; or in AltStore, choose **+** and the
     `.ipa`.
  4. On the device, open **Settings → General → VPN & Device Management**, choose your Apple ID, and choose **Trust**.
     On iOS 16 and later, also turn on **Settings → Privacy & Security → Developer Mode** and restart when asked.

  With a free Apple ID the app has to be signed again every 7 days: AltStore does it on its own while AltServer runs
  on the same Wi-Fi, and Sideloadly can with its automatic refresh. A paid Apple Developer account signs it for a
  year. Notifications and the background check work once the app is installed this way; iOS decides how often the
  check runs, so they can come later than on Android. The app is not on the App Store or TestFlight: both need an
  Apple Developer account and Apple's review, which may come later.

## Add a computer

1. On the computer, open **Settings → Remote access** in MediaFlo and choose **Show QR code** under **Pair a phone or
   tablet**.
2. In MediaFlo Remote, choose **Add computer**, then **Scan QR code**.

You can also choose **Copy link** in MediaFlo and paste the `mediaflo://pair` link in the app, or type the computer's
Tailscale name or `100.x` address, its local network address such as `192.168.1.20`, or both, with the port and the
pairing code. With both, the app tries the local address first and uses Tailscale when you are away. The pairing code
controls that MediaFlo, so the app keeps it in the phone's secure storage (the iOS Keychain or Android Keystore).

On the local network the app talks to MediaFlo over HTTPS, with a certificate that MediaFlo makes for that computer.
The QR code and link carry the certificate's fingerprint, so the app trusts only that certificate. Typed in by hand,
the app first asks MediaFlo to prove, with the pairing code, that the certificate is its own, and sends the code only
after that. Over Tailscale it uses plain HTTP, which Tailscale encrypts.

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
