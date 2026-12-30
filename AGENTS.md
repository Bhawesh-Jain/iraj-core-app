# Iraj Core app — instructions for AI agents

The phone app for Iraj Core (repository `iraj-core`). Read there first:
`docs/roadmap/mobile-app.md` (the plan, "Field staff first"),
`docs/modules/mobile-api.md` (the APIs this app talks to) and
`docs/modules/field.md` (Field Sales, the first screens).

## Rules

* **No business logic in the app.** Prices, schemes, credit, who may do what,
  what the day records: the server decides, through the Staff API, exactly
  as the web. A rule that differs between the web and the app is a bug. The
  app shows the server's message as it comes.
* **Talk only to the APIs**: `/api/app/v1` (sign-in, me, devices) and
  `/api/staff/v1/t/{slug}` (a workspace). Never a page, never the database.
* **The device token** is kept in `flutter_secure_storage`, never in plain
  preferences or logs.
* **Location** is recorded only between Start my day and End my day, with the
  person told, as `docs/modules/field.md` (The Day) says. Nothing before,
  nothing after.
* Money in paise, times as ISO instants, a day as "YYYY-MM-DD" in India,
  as the API sends them.
* Small changes, one branch at a time; CI (GitHub Actions) analyses, tests
  and builds every push.

## Layout

```text
lib/
  main.dart            signed out → sign in; workspaces → choose; then Today
  config.dart          API_BASE and APP_VERSION from --dart-define
  api/                 the client, its models and the API's error shape
  auth/                sign-in, the token store, the workspace picker
  features/field/      Today, a shop, finding and adding shops
  widgets/             money, errors, where the phone is
```
