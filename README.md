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

## Build

```bash
flutter pub get
flutter test
export SUTAR_SHOP_KEY=shop_...   # Supabase row level security key, not in the repo
tool/build.sh
```

Requires Flutter 3.27 and JDK 17. The release APK is published to the update
feed the app reads; `version` in `pubspec.yaml` is what the updater compares.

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
