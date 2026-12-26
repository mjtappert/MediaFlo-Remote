# MediaFlo Remote

See and control [MediaFlo](https://github.com/mjtappert/MediaFlo) on your computers from your phone or tablet, over
Tailscale. It does what the MediaFlo Remote window does on the desktop: follow and run automation, match, apply,
and remove files in the file list, and follow and use plugins, such as starting a rip or adding files from that
computer's folders.

MediaFlo Remote is in testing. Builds are on the [releases page](https://github.com/mjtappert/MediaFlo-Remote/releases).

## What you need

- MediaFlo 1.17.0 or later on the computer to control, with **Settings → Remote access → Let my other computers
  connect over Tailscale** turned on. Pairing by QR code needs MediaFlo 1.17.5 or later.
- [Tailscale](https://tailscale.com/) on that computer and on your phone or tablet, signed in to the same tailnet.
  Nothing is opened to the internet; MediaFlo answers only computers on your tailnet that have its pairing code.

## Install a test build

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
flutter build apk --release      # signed with android/key.properties when present, else the debug key
```

Every push builds the APK and an unsigned iOS app on GitHub Actions; a tag such as `v0.1.0` publishes both on a
pre-release.

- `tool/gen_icons.py` regenerates MediaFlo's line icons from MediaFlo's `mediaflo/icons.py`.
- `tool/gen_plugin_symbols.py` regenerates the plugins' own symbols from their repositories.
- `dart run flutter_launcher_icons` regenerates the app icons from `assets/brand`.

## License

MIT. See [LICENSE](LICENSE).
