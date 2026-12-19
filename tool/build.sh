#!/usr/bin/env bash
# Builds the release APK. The shop key is the Supabase row level security gate,
# so it is not in the repository: export it first.
#   export SUTAR_SHOP_KEY=shop_...
#   tool/build.sh
set -euo pipefail
if [ -z "${SUTAR_SHOP_KEY:-}" ]; then
  echo "SUTAR_SHOP_KEY is not set; cloud sync would ship switched off." >&2
  exit 1
fi
cd "$(dirname "$0")/.."
flutter build apk --release --target-platform android-arm64 \
  --dart-define=SUTAR_SHOP_KEY="$SUTAR_SHOP_KEY"
