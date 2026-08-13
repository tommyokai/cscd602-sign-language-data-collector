#!/usr/bin/env bash
# Pulls the GhSL Collector app's on-device data folder (GhSL_Data) off a
# cabled/paired iPhone via Xcode's devicectl, for when the in-app
# "Share participant ZIP" / Google Drive upload isn't available (e.g. no
# network in the field). Requires Xcode command line tools and a device
# that is trusted/paired (Settings > General > VPN & Device Management,
# or the "Trust This Computer" prompt).
#
# NOTE: the app has no path_provider dependency, so on a real iOS device
# its hand-rolled _documentsDirectory() in lib/services/collector_storage.dart
# falls back to Directory.systemTemp (NSTemporaryDirectory / "/tmp" inside
# the app container) instead of Documents. That means recordings live under
# the app's tmp folder, which iOS is allowed to purge under storage
# pressure — this script pulls from there, but the app itself should be
# fixed to use path_provider's getApplicationDocumentsDirectory() so data
# isn't at risk of automatic deletion between field sessions.
#
# Usage:
#   ./scripts/pull_device_data.sh [device-name] [destination-dir]
#
# Examples:
#   ./scripts/pull_device_data.sh
#   ./scripts/pull_device_data.sh "Tommy Okai’s iPhone" ~/Desktop/ghsl_pull
set -euo pipefail

BUNDLE_ID="com.niiarmah.datacollector"
DEVICE_NAME="${1:-}"
DEST_DIR="${2:-$HOME/Desktop/GhSL_Data_pull_$(date +%Y%m%d_%H%M%S)}"

if [[ -z "$DEVICE_NAME" ]]; then
  echo "No device name given — available paired devices:"
  xcrun devicectl list devices
  echo
  read -rp "Enter the device name exactly as shown above: " DEVICE_NAME
fi

echo "Checking that GhSL Collector is installed on \"$DEVICE_NAME\"..."
xcrun devicectl device info apps \
  --device "$DEVICE_NAME" \
  --bundle-id "$BUNDLE_ID"

mkdir -p "$DEST_DIR"

echo
echo "Pulling app data (GhSL_Data) to: $DEST_DIR"
echo "This can take a few minutes for a full participant session (hundreds of MB of video)."
xcrun devicectl device copy from \
  --device "$DEVICE_NAME" \
  --domain-type appDataContainer \
  --domain-identifier "$BUNDLE_ID" \
  --source /tmp/GhSL_Data \
  --destination "$DEST_DIR"

echo
echo "Done. Contents:"
echo "  $DEST_DIR/exports/         <- pre-built participant ZIPs, if any exist already"
echo "  $DEST_DIR/Phrases/         <- raw video takes per phrase"
echo "  $DEST_DIR/Participants/    <- per-participant folders"
echo "  $DEST_DIR/database/        <- participants.csv, sessions, manifest data"
video_count=$(find "$DEST_DIR" -name "*.mp4" | wc -l | tr -d ' ')
echo "Pulled $video_count video file(s)."
