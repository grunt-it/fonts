#!/usr/bin/env bash
#
# build-font-inter-text.sh — (Re)generate a small Inter variable subset for shop/text sites.
#
# Same upstream as build-font-inter.sh, but cut to what a German/English/Slovenian text site needs:
# weights 400..800 and Basic Latin + Latin-1 + Latin Extended-A + common punctuation, euro, arrow.
# Drops Latin Extended-B/Additional, IPA, phonetic and currency blocks, and most OpenType features.
#
# Output: fonts/inter-v4-text.woff2 (licence: fonts/Inter-LICENSE.txt, shared with the full build)
set -euo pipefail

VERSION="4.1"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${ROOT}/fonts/inter-v4-text.woff2"
LICENSE_OUT="${ROOT}/fonts/Inter-LICENSE.txt"
ZIP_URL="https://github.com/rsms/inter/releases/download/v${VERSION}/Inter-${VERSION}.zip"

# U+0020-007E Basic Latin, U+00A0-00FF Latin-1, U+0100-017F Latin Extended-A (sl, hr, cs, pl, hu, ...),
# U+0131 dotless i, U+0152-0153 OE, U+2010-2015 dashes, U+2018-201E quotes (incl. German low quotes),
# U+2020-2022 dagger/bullet, U+2026 ellipsis, U+2030 per mille, U+2039-203A guillemets, U+20AC euro,
# U+2122 TM, U+2190-2193 arrows, U+2212 minus, U+FEFF/FFFD housekeeping.
UNICODES="U+0020-007E,U+00A0-00FF,U+0100-017F,U+0131,U+0152-0153,U+2010-2015,U+2018-201E,U+2020-2022,U+2026,U+2030,U+2039-203A,U+20AC,U+2122,U+2190-2193,U+2212,U+FEFF,U+FFFD"

WGHT_RANGE="400:800"
# kern + ligatures + localized forms + tabular figures (price columns) + case-sensitive forms.
FEATURES="ccmp,locl,kern,liga,calt,tnum,case"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cd "$WORK"

python3 -m venv venv
./venv/bin/pip install -q "fonttools[woff]" brotli

curl -sL "$ZIP_URL" -o inter.zip
unzip -o -q inter.zip
VARTTF="$(find . -name 'InterVariable.ttf' -not -name '*Italic*' | head -1)"
[ -n "$VARTTF" ] || { echo "ERROR: InterVariable.ttf not found in release zip"; exit 1; }
cp "$VARTTF" full.ttf

./venv/bin/fonttools varLib.instancer full.ttf opsz=16 "wght=${WGHT_RANGE}" -o wght.ttf 2>/dev/null || \
  ./venv/bin/fonttools varLib.instancer full.ttf "wght=${WGHT_RANGE}" -o wght.ttf

./venv/bin/pyftsubset wght.ttf \
  --unicodes="$UNICODES" \
  --layout-features="$FEATURES" \
  --flavor=woff2 \
  --output-file="$OUT"

LIC="$(find . -maxdepth 1 -iname 'LICENSE*' -o -maxdepth 1 -iname 'OFL*' 2>/dev/null | head -1 || true)"
if [ -n "$LIC" ]; then cp "$LIC" "$LICENSE_OUT"; fi

echo "wrote $OUT ($(du -h "$OUT" | cut -f1))"
