#!/usr/bin/env sh
# install-holyarrs-requests.sh
#
# Builds the open-source "HolyArrs Requests" Jellyfin plugin from source and
# installs it into a local Jellyfin server running in Docker.
#
# Works with Jellyfin 12 (plugin targets targetAbi 12.0.0.0 / net10.0).
# Dependency: the "File Transformation" plugin must be installed (auto-installed
# by this script when missing).
#
# Usage:
#   sudo ./install-holyarrs-requests.sh [JELLYFIN_CONFIG_DIR]
#
#   JELLYFIN_CONFIG_DIR defaults to /volume1/docker/jellyfin/config
#   (Synology DSM + Container Manager layout as used by the author).
#
# Requirements: docker, curl, unzip, internet access.
set -eu

PLUGIN_REPO="https://github.com/strikerromanov/Holyarrs-Requests-Jelllyfin-Plugin"
FT_RELEASE="https://github.com/IAmParadox27/jellyfin-plugin-file-transformation/releases/download/3.0.3.0/Release-12.4.0.zip"
SDK_IMAGE="mcr.microsoft.com/dotnet/sdk:10.0"
PLUGIN_DIR_NAME="Holyarr"   # folder name inside Jellyfin's plugins dir

CONFIG_DIR="${1:-/volume1/docker/jellyfin/config}"
PLUGINS_DIR="$CONFIG_DIR/plugins"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

echo "==> Work dir: $WORK"

# --- sanity checks -----------------------------------------------------------
for bin in docker curl unzip; do
  command -v "$bin" >/dev/null || { echo "ERROR: '$bin' not found in PATH"; exit 1; }
done
[ -d "$PLUGINS_DIR" ] || { echo "ERROR: plugins dir not found: $PLUGINS_DIR"; exit 1; }

# --- clone and build ---------------------------------------------------------
echo "==> Cloning plugin source..."
git clone --depth 1 "$PLUGIN_REPO" "$WORK/plugin"

echo "==> Building in $SDK_IMAGE (this downloads the image on first run)..."
docker run --rm -v "$WORK/plugin":/src -w /src/src "$SDK_IMAGE" \
  dotnet publish -c Release -o /src/out

# --- locate Jellyfin's plugins folder ---------------------------------------
DEST="$PLUGINS_DIR/$PLUGIN_DIR_NAME"
mkdir -p "$DEST"

# --- install the plugin ------------------------------------------------------
echo "==> Installing plugin into $DEST"
cp "$WORK"/plugin/out/Jellyfin.Plugin.HolyArrsRequests.dll "$DEST/"
cp "$WORK"/plugin/out/Jellyfin.Plugin.HolyArrsRequests.deps.json "$DEST/" 2>/dev/null || true

# --- File Transformation dependency ------------------------------------------
if [ -z "$(find "$PLUGINS_DIR" -maxdepth 2 -iname '*FileTransformation*.dll' 2>/dev/null)" ]; then
  echo "==> Installing File Transformation dependency (Jellyfin 12 build)..."
  curl -sSL -o "$WORK/ft.zip" "$FT_RELEASE"
  unzip -o "$WORK/ft.zip" -d "$DEST" 'Jellyfin.Plugin.FileTransformation.*'
else
  echo "==> File Transformation already installed, skipping."
fi

# --- ownership / perms -------------------------------------------------------
# Best effort: match the owner of the plugins dir so the Jellyfin container can read it.
OWNER="$(stat -c '%U:%G' "$PLUGINS_DIR" 2>/dev/null || true)"
[ -n "$OWNER" ] && chown -R "$OWNER" "$DEST" || true

echo
echo "==> Done. Now configure the plugin:"
echo "    1. Restart Jellyfin (docker restart jellyfin, or rebuild the project"
echo "       in Synology Container Manager — a Restart alone is enough for plugins)."
echo "    2. Jellyfin Dashboard -> Plugins -> HolyArrs Requests -> Settings:"
echo "       enter your HolyArrs URL (e.g. http://<nas-ip>:6262) and its API key."
echo "    3. Verify via the API: GET /HolyArrsRequests/Search?query=test"
echo
echo "NOTE (Jellyfin 12): the plugin's config file is named by plugin NAME"
echo "     (configurations/HolyArrsRequests.xml), not by assembly name."
