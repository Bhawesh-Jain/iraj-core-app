# Iraj Core — the phone app

Flutter, Android first. Release 1 is the field salesperson's day in Iraj
Core's Field Sales: start and end the day, today's beats and shops, check in
and out, orders, sales from the bag and money collected. The plan is in the
`iraj-core` repository, `docs/roadmap/mobile-app.md`.

## Phases

* **Phase 1 (built):** sign-in (password or emailed code), the workspace
  picker, Today, finding and adding shops with a photo, a shop's order sheet,
  visits, orders, sales from the bag and collections, all with signal.
* **Phase 2 (now):** the trail with the screen off (geolocator's location
  foreground service, a point about every five minutes, kept in the phone's
  SQLite store and sent in batches of up to 500), the location disclosure
  Google Play asks for, battery setup per phone maker, and today's shops,
  visits and orders without signal (sent by each visit's own key). Money and
  sales from the bag still need signal, as on the web. Swiping the app away
  stops the trail until it's opened again.
* **Phase 3:** a field test by direct install, then the Play Store.

## Running it

```sh
flutter pub get
flutter run --dart-define=API_BASE=https://app.irajcore.com/api
```

`API_BASE` is where Iraj Core's APIs are; point it at UAT or a local server
(`http://10.0.2.2:3000/api` from the Android emulator) while building.

## Building

CI builds a release APK on every push (Actions › the run › Artifacts). It's
signed with the debug key, for trying only: a phone can't update it to a
properly signed build without uninstalling first.

## Releasing

The **upload key** signs what goes to the Play Store and to salespeople's
phones. It's made once, by its owner, and never kept in this repository.

1. On your own computer, with Java installed, make the key:
   `keytool -genkey -v -keystore upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
   Keep `upload.jks` and both passwords somewhere safe, such as your password
   manager. Losing it means asking Google to reset the upload key.
2. In this repository: Settings › Secrets and variables › Actions, add
   `ANDROID_UPLOAD_KEYSTORE_BASE64` (the output of `base64 -i upload.jks`),
   `ANDROID_UPLOAD_STORE_PASSWORD`, `ANDROID_UPLOAD_KEY_PASSWORD` and
   `ANDROID_UPLOAD_KEY_ALIAS` (`upload`).
3. Tag a version: `git tag v0.2.0 && git push origin v0.2.0`. The Release
   workflow builds a signed app bundle for the Play Store and a signed APK
   for installing directly (Actions › the run › Artifacts).

Google Play App Signing keeps the real signing key; the upload key only
proves a build came from us. The store listing, its declarations and the
field-test checklist are in `docs/play-store.md`.
