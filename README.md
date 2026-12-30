# Iraj Core — the phone app

Flutter, Android first. Release 1 is the field salesperson's day in Iraj
Core's Field Sales: start and end the day, today's beats and shops, check in
and out, orders, sales from the bag and money collected. The plan is in the
`iraj-core` repository, `docs/roadmap/mobile-app.md`.

## Phases

* **Phase 1 (now):** sign-in (password or emailed code), the workspace
  picker, Today, finding and adding shops with a photo, a shop's order sheet,
  visits, orders, sales from the bag and collections, all with signal.
* **Phase 2:** the trail with the screen off (a location foreground service),
  battery setup per phone maker, working without signal.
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
signed with the debug key until the upload key is set up; the upload key is
never kept in this repository.
