#!/usr/bin/env bash
# Run with the docs virtual environment active. Only touches a temporary xite.
set -euo pipefail
build=$(cd "$(dirname "$0")" && pwd)/build-xite.sh
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cd "$work"
mkdir xite

if "$build" xite >/dev/null 2>&1; then
  echo "Expected a missing manifest to stop the build" >&2
  exit 1
fi

echo '{"title":"Local test"}' > xite/content.json
echo '{"cached":true}' > xite/.sign-cache.json
mkdir xite/.git
touch xite/.git/config xite/obsolete.html xite/old.js.map
"$build" xite

grep -qx '{"title":"Local test"}' xite/content.json
grep -qx '{"cached":true}' xite/.sign-cache.json
test -f xite/.git/config
test -s xite/index.html
test -s xite/search/search_index.json
test ! -e xite/obsolete.html
test ! -e xite/partials
test ! -e xite/assets/javascripts/lunr
test -z "$(find xite -name '*.map' -o -name 'sitemap.xml*')"
echo "Xite packaging checks passed"
