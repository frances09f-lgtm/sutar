#!/usr/bin/env bash
# Builds one of the two SUTAR release APKs from this one codebase.
#
#   export SUTAR_SHOP_KEY=shop_...     # Supabase row level security gate, not in the repo
#   tool/build.sh abhijeet             # -> build/dist/SUTAR.apk        (com.twwios.sutar)
#   tool/build.sh aditya               # -> build/dist/SUTAR-Aditya.apk (com.twwios.sutar.aditya)
#
# Both builds read the same Supabase ledger and are signed with the same
# release key (android/key.properties), so they install side by side and each
# one updates itself from its own feed.
set -euo pipefail

FLAVOUR="${1:-}"
case "$FLAVOUR" in
  abhijeet)
    APK_NAME="SUTAR.apk"
    FEED_URL="https://raw.githubusercontent.com/frances09f-lgtm/sutar/main/feed/latest.json"
    ;;
  aditya)
    APK_NAME="SUTAR-Aditya.apk"
    FEED_URL="https://raw.githubusercontent.com/frances09f-lgtm/sutar/main/feed/aditya/latest.json"
    ;;
  *)
    echo "usage: tool/build.sh abhijeet|aditya" >&2
    exit 2
    ;;
esac

if [ -z "${SUTAR_SHOP_KEY:-}" ]; then
  echo "SUTAR_SHOP_KEY is not set; cloud sync would ship switched off." >&2
  exit 1
fi

cd "$(dirname "$0")/.."

flutter pub get
flutter build apk --release --flavor "$FLAVOUR" --target-platform android-arm64 \
  --dart-define=SUTAR_SHOP_KEY="$SUTAR_SHOP_KEY" \
  --dart-define=SUTAR_FEED_URL="$FEED_URL"

mkdir -p build/dist
cp "build/app/outputs/flutter-apk/app-$FLAVOUR-release.apk" "build/dist/$APK_NAME"
echo "built build/dist/$APK_NAME"
