#!/usr/bin/env bash
#
# build-font-quicksand.sh — (Re)generate the self-hosted Quicksand variable subset.
#
# Quicksand is a rounded display/heading face (used for headings on the Zelena
# Japka storefront + commerce admin). Variable, single wght axis 300..700, OFL.
# Produces a SINGLE woff2 covering Latin + Latin Extended, matching the Ubuntu
# Sans subset ranges so the two faces have consistent language coverage.
#
# Output: fonts/quicksand-v-latin.woff2
#
# Requirements: python3, and fonttools[woff] + brotli (installed into a venv).
# Quicksand is licensed under the SIL Open Font License 1.1 (OFL); the subset is
# a permitted derivative — keep fonts/Quicksand-LICENSE.txt next to it.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${ROOT}/fonts/quicksand-v-latin.woff2"
LICENSE_OUT="${ROOT}/fonts/Quicksand-LICENSE.txt"

# Canonical variable Quicksand + its OFL, from the google/fonts repo (ofl/).
TTF_URL="https://github.com/google/fonts/raw/main/ofl/quicksand/Quicksand%5Bwght%5D.ttf"
OFL_URL="https://github.com/google/fonts/raw/main/ofl/quicksand/OFL.txt"

# Same Latin + Latin Extended union as the Ubuntu Sans build (en/de/sl + EU).
UNICODES="U+0000-00FF,U+0131,U+0152-0153,U+02BB-02BC,U+02BD-02C5,U+02C6,U+02C7-02CC,U+02CE-02D7,U+02DA,U+02DC,U+02DD-02FF,U+0100-02BA,U+0304,U+0308,U+0329,U+1D00-1DBF,U+1E00-1E9F,U+1EF2-1EFF,U+2000-206F,U+2020,U+20A0-20AB,U+20AC,U+20AD-20C0,U+2113,U+2122,U+2191,U+2193,U+2212,U+2215,U+2C60-2C7F,U+A720-A7FF,U+FEFF,U+FFFD"

# Quicksand ships weights 300..700.
WGHT_RANGE="300:700"

FEATURES="ccmp,locl,mark,mkmk,kern,liga,clig,calt,rlig,frac,dnom,numr"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cd "$WORK"

echo "→ setting up fonttools venv"
python3 -m venv venv
./venv/bin/pip install -q "fonttools[woff]" brotli

echo "→ downloading variable Quicksand + OFL"
curl -sL "$TTF_URL" -o full.ttf
curl -sL "$OFL_URL" -o OFL.txt

echo "→ clamping wght to ${WGHT_RANGE}"
./venv/bin/fonttools varLib.instancer full.ttf "wght=${WGHT_RANGE}" -o wght.ttf

echo "→ subsetting to Latin + Latin Extended, woff2"
./venv/bin/pyftsubset wght.ttf \
  --unicodes="$UNICODES" \
  --layout-features="$FEATURES" \
  --flavor=woff2 \
  --output-file="$OUT"

cp OFL.txt "$LICENSE_OUT"

echo "✓ wrote $OUT ($(du -h "$OUT" | cut -f1))"
