#!/usr/bin/env sh
# Rebuild the shipped bundle.
#
# app.js is the source (readable, commented). app.min.js is what the page
# actually loads: terser reprints the same AST with comments and whitespace
# gone — no name mangling, no compression, so the semantics are byte-for-byte
# the ones app.js describes. Measured: 1.20 MB → 705 KB raw, 347 KB → 186 KB
# gzip (−46%) on the single biggest asset the game ships.
#
# The first line carries a sha256 of app.js. tests/jscheck.js compares it, so a
# commit that edits app.js without re-running this script fails the check
# instead of silently shipping the previous bundle.
#
#   ./scripts/build-js.sh            # uses npx --yes terser
#   TERSER=/path/to/terser ./scripts/build-js.sh
set -eu
cd "$(dirname "$0")/.."

TERSER="${TERSER:-npx --yes terser}"
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT

$TERSER app.js --format comments=false -o "$TMP"
SRC_SHA="$(sha256sum app.js | cut -d' ' -f1)"

{
  printf '/* app.min.js — generated from app.js by scripts/build-js.sh. Do not edit.\n'
  printf '   source-sha256: %s */\n' "$SRC_SHA"
  cat "$TMP"
} > app.min.js

printf 'app.min.js  %s bytes  (source-sha256 %s)\n' "$(wc -c < app.min.js)" "$SRC_SHA"
