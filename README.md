# SUTAR (सुतार)

Customer ledger for a timber yard, built as a Flutter Android app.

The yard owner records what each customer bought in wood, what has been paid and
what is still pending. Sizes are in **मन** (1 मन = 40 kg) and money in rupees.

## What the app does

- **Customers** - every customer with what they owe, or what they have paid once
  the account is settled. A customer with no entries shows `New`, never `Paid`.
- **Pending** - only the customers who still owe, highest first. Tapping one
  opens the quick payment sheet: name, buying date, size in मन, amount pending
  and one green **PAID** button that records the full amount.
- **Summary** - wood value, money received, pending total and a month report.
- **Add transaction** - PAID or PENDING, date, size in मन (with kg shown),
  total amount, part payment taken with the lot, notes, live balance preview.
- **Rate per मन** - the shop's default price for one मन (default ₹360). Typing
  the size fills the amount from it; typing a different amount keeps it for that
  lot, and clearing the amount goes back to the rate.
- **Settings** - shop name, rate per मन, cloud sync status, backup/restore,
  report export, date format, totals period, weight unit, language, dark mode.
- **Updates** - the app checks a release feed and installs the new APK itself.

There is no advance/credit concept: a payment beyond the pending amount simply
settles the account at zero.

## Data

- Local SQLite on the phone is the source of truth, so the app works offline.
- A Supabase project holds the online copy; records push quietly in the
  background and the header shows the sync state.
- Backup and restore use a JSON file; reports export as CSV.

## Look

Warm timber-brown theme, light and dark, an engraved tree mark in the header and
as the launcher icon. English by default, Marathi on request, both remembered
across restarts. Green means paid, red means pending.

## Two builds, one app

The same code ships as two apps so two people can work at once:

| Build | Package | Launcher name | Install file |
| --- | --- | --- | --- |
| `abhijeet` | `com.twwios.sutar` | SUTAR | `SUTAR.apk` |
| `aditya` | `com.twwios.sutar.aditya` | SUTAR Aditya | `SUTAR-Aditya.apk` |

Both are signed with the same release key, so each one installs over itself.
They are different apps to Android, so both live on one phone at the same
time, and they share one Supabase ledger: whoever records a sale, the other
phone pulls it on its next sync.

The flavour is the only difference: `applicationId`, the launcher name and the
launcher icon come from `android/app/build.gradle` and
`android/app/src/aditya/res/`. Everything else is the same code.

## Build

```bash
flutter pub get
flutter test
export SUTAR_SHOP_KEY=shop_...   # Supabase row level security key, not in the repo
tool/build.sh abhijeet           # -> build/dist/SUTAR.apk
tool/build.sh aditya            # -> build/dist/SUTAR-Aditya.apk
```

Signing: put the release keystore at `android/app/sutar-release.jks` and its
passwords in `android/key.properties` (`storeFile`, `storePassword`,
`keyAlias`, `keyPassword`). Without that file the build falls back to the debug
key and will not install over the shop's app.

Requires Flutter 3.27 and JDK 17. `version` in `pubspec.yaml` is what each
updater compares; bump it for every release.

### From GitHub Actions

A `v*` tag builds both APKs on GitHub's runners and publishes them itself. No
local toolchain needed.

Cutting a release:

1. Bump `version` in `pubspec.yaml` (for example `1.0.12+13`) and commit it to
   `main`. The number after `+` is the Android `versionCode`; it must be bigger
   than the last release or Android refuses the install.
2. Tag that commit and push the tag:

   ```bash
   git tag v1.0.12
   git push origin v1.0.12
   ```

3. The **Build APKs** run builds both flavours, prints each APK's package name
   and signing certificate, attaches both to a release named `SUTAR v1.0.12`,
   and rewrites `feed/aditya/latest.json` so Aditya's app offers the update.

Repo secrets the workflow needs (already set on the repo):
`SUTAR_KEYSTORE_BASE64` (the keystore file, base64), `SUTAR_KEYSTORE_PASSWORD`,
`SUTAR_KEY_ALIAS` (`sutar`) and `SUTAR_SHOP_KEY`. The run fails loudly if the
keystore is missing, rather than shipping a debug-signed APK.

### Update feeds

Both apps read a JSON file in this repo, so a tag refreshes both feeds and
nobody edits them by hand.

- SUTAR (the yard app) reads `feed/latest.json`.
- SUTAR Aditya reads `feed/aditya/latest.json`.

The release job rewrites both files (`version`, `notes`, `url`, `size`) on every
tag. Each file points at that release's own APK, so one release never lands on
the other phone. The updater needs `version` (higher than the installed one),
`url` (the APK) and `size`; `notes` is what the popup shows.

The old Cloudflare Worker at `sutar-apk.frances09f.workers.dev` still holds the
1.0.10 files. Builds before 1.0.12 read it, so the first build on the new feed
has to be installed by hand once; after that the app updates itself.

## Layout

```
lib/
  data/       database, Supabase sync, updater, sample data
  l10n/       English strings and the Marathi table
  models/     customer, transaction, balance status
  screens/    customers, pending, summary, details, forms, settings
  state/      ledger store, settings store and their scopes
  theme/      palette and text styles
  utils/      formatters, periods, backup
  widgets/    shared fields, buttons, tiles, chips
test/         unit, widget and golden tests (test/goldens)
```
