#!/usr/bin/env bash
# Build the docs and copy them into a local xite folder, ready to sign.
#
#   scripts/build-xite.sh "<data folder>/data/<xite address>"
#
# The xite's content.json is left alone: open the xite in EpixNet afterwards
# and choose Sign & Publish in the sidebar. Files that no longer exist in the
# build are removed from the xite folder, so point this at the docs xite only.
set -euo pipefail

XITE_DIR="${1:?usage: scripts/build-xite.sh <path to the xite folder>}"
if [ ! -f "$XITE_DIR/content.json" ]; then
  echo "error: $XITE_DIR has no content.json, so it does not look like a xite folder" >&2
  exit 1
fi

# Resolve relative destinations from the caller's directory before changing it.
XITE_DIR=$(cd -- "$XITE_DIR" && pwd -P)
cd "$(dirname "$0")/.."
STAGE=$(mktemp -d)
trap 'rm -rf -- "$STAGE"' EXIT
NO_MKDOCS_2_WARNING=1 mkdocs build --strict --site-dir "$STAGE"

# Strip web-only output before mirroring. macOS openrsync can delete even
# protected files with --delete-excluded. Plain exclusions protect the
# destination's signing files from both replacement and deletion.
find "$STAGE" -type f -name '*.map' -delete
rm -rf -- "$STAGE/assets/javascripts/lunr" "$STAGE/partials"
rm -f -- "$STAGE/sitemap.xml" "$STAGE/sitemap.xml.gz"
rsync -a --delete \
  --exclude='/content.json' \
  --exclude='/.sign-cache.json' \
  --exclude='/.git' \
  "$STAGE/" "$XITE_DIR/"

echo "Copied the build to $XITE_DIR"
echo "Next: open the xite in EpixNet, review it, then Sign & Publish from the sidebar."
