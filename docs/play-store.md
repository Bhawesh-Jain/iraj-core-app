# Iraj Core on Google Play — what to prepare

A draft for the owner's review. Nothing here has been sent to Google. The
words that describe location must stay true of the app: if the app changes,
these change with it.

## Before anything goes to the store

| Needed | Whose | Where it stands |
|---|---|---|
| An organisation developer account in Iraj Technologies LLP's name (D-U-N-S number, USD 25 once) | Owner | Not made |
| The upload key, and its four secrets in this repository (README, Releasing) | Owner | Not made |
| A published privacy policy that covers location | Owner, with the lawyer | Draft in iraj-core, `docs/roadmap/privacy-policy.md` |
| The app's day notice (`APP_DAY_NOTICE` in iraj-core) checked by the CA or lawyer | Owner | Draft, live from 31 Dec |
| A real app icon in place of the orange "I" | Owner's choice | Placeholder |
| The package name, `com.irajcore.app`; it can't change after the first upload | Owner | Proposed |

## The listing

**App name:** Iraj Core

**Short description** (80 characters at most):
Your field sales day: beats, shop visits, orders and collections.

**Full description:**

Iraj Core for field staff. Salespeople see today's beats and shops in order,
with what each shop owes. At a shop they check in, take an order at the
shop's own prices and schemes, sell from their bag with the bill issued on
the spot, and record money collected by cash, UPI or cheque. They check out
with a reason when there was no order.

Works with patchy signal: today's shops stay on the phone, and visits and
orders made without signal are sent once the phone is back online.

**Location:** Iraj Core collects location data to record your working day's
trail and where you check in at shops, even when the app is closed or not
in use. It records only between Start my day and End my day, shows a
notification the whole time, and your manager sees your trail. Location is
not used for ads.

For staff of businesses that use Iraj Core. Sign in with the account your
business gave you.

**Category:** Business. **Contact email and website:** the owner's choice.

## Data safety form (draft answers)

| Data | Collected | Why | Shared with others |
|---|---|---|---|
| Precise location | Yes, during the working day only | App functionality (the trail, check-ins) | No |
| Name, email or phone | Yes, to sign in | Account management | No |
| Photos | Yes, when a shop's photo is taken | App functionality | No |
| Other business data (orders, collections) | Yes | App functionality | No |

* Data is encrypted in transit: yes (HTTPS).
* Users can ask for their data to be deleted: through their business, and
  the privacy policy says how.
* No ads, no analytics.

## Location declarations in Play Console

Google treats the trail as background location, though it runs as a
foreground service started from the app.

**Background location / foreground service declaration:**
"Field salespeople start their working day in the app. From then until they
end the day, the app records the phone's location about every five minutes,
with the screen off, so their manager can see the day's route and visits.
A notification shows for as long as it records. Nothing is recorded before
the day is started or after it ends."

**Foreground service type:** location, started by the user's Start my day.

**Video** (about 30 seconds, recorded on an Android phone):
1. Sign in, open Today, tap Start my day.
2. The day's notice, then the location explanation, then Android's prompt.
3. The notification showing; turn the screen off for a moment, back on.
4. Tap End my day; the notification goes away.

**Battery optimisation:** the app asks to be left out of battery
optimisation (`REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`), which Google allows
only where the app's core use needs it. If Google questions it, the answer is
the trail above; if it's refused, the store build drops that one request
and the battery screen only gives the steps.

## Field test, before the store

Install the signed APK (README, Releasing) on two or three salespeople's
phones, of different makers, for two or three working days.

* [ ] Sign in by password and by emailed code.
* [ ] Start my day: the notice, the location explanation, the battery steps.
* [ ] With the screen off for an hour while walking a beat, the trail on the
      web (Field Sales › Team) has a point about every five minutes.
* [ ] Check in at a shop near its pin (not off-site) and far from it
      (off-site).
* [ ] Take an order, sell from the bag, collect cash and UPI; the web shows
      each one.
* [ ] Turn on airplane mode, visit two shops with an order and a no-order,
      turn it off: both visits arrive once.
* [ ] End my day: the notification goes; no points after it on the web.
* [ ] Battery used over the day, from the phone's battery settings.
* [ ] Sign out: signing in as someone else shows nothing of the first person.

Then: internal testing in Play Console with the same people, closed testing,
production.
