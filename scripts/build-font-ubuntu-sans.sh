#!/usr/bin/env bash
#
# build-font-ubuntu-sans.sh — (Re)generate the self-hosted Ubuntu Sans variable subset.
#
# Produces a SINGLE woff2 covering Latin + Latin Extended (en/de/sl + most EU
# languages), with the weight axis clamped to 200..700 and the width axis
# instanced to 100 (the range we actually use). Dropping the Cyrillic/Greek
# subsets + width axis keeps the file tiny (~65 KB) for one request.
#
# Output: fonts/ubuntu-sans-v4-latin.woff2
#
# Requirements: python3, and fonttools[woff] + brotli (installed into a venv).
# Ubuntu Sans is licensed under the Ubuntu Font Licence 1.0 (UFL); the subset
# is a permitted derivative — keep fonts/UbuntuSans-LICENSE.txt next to it.
#
# Re-run to widen glyph coverage or bump the upstream version.
set -euo pipefail

VERSION="1.006"                 # Canonical Ubuntu-Sans-fonts release (font "v4")
ZIP_URL="https://github.com/canonical/Ubuntu-Sans-fonts/releases/download/v${VERSION}/UbuntuSans-fonts-${VERSION}.zip"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${ROOT}/fonts/ubuntu-sans-v4-latin.woff2"
LICENSE_OUT="${ROOT}/fonts/UbuntuSans-LICENSE.txt"

# Union of @fontsource-variable/ubuntu-sans latin + latin-ext unicode-ranges.
UNICODES="U+0000-00FF,U+0131,U+0152-0153,U+02BB-02BC,U+02BD-02C5,U+02C6,U+02C7-02CC,U+02CE-02D7,U+02DA,U+02DC,U+02DD-02FF,U+0100-02BA,U+0304,U+0308,U+0329,U+1D00-1DBF,U+1E00-1E9F,U+1EF2-1EFF,U+2000-206F,U+2020,U+20A0-20AB,U+20AC,U+20AD-20C0,U+2113,U+2122,U+2191,U+2193,U+2212,U+2215,U+2C60-2C7F,U+A720-A7FF,U+FEFF,U+FFFD"

# Weight axis range (Tailwind medium/semibold/bold + raw 200).
WGHT_RANGE="200:700"

# Keep meaningful shaping features; drop the rest to keep GPOS small.
FEATURES="ccmp,locl,mark,mkmk,kern,liga,clig,calt,rlig,frac,dnom,numr"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cd "$WORK"

echo "→ setting up fonttools venv"
python3 -m venv venv
./venv/bin/pip install -q "fonttools[woff]" brotli

echo "→ downloading Ubuntu Sans ${VERSION}"
curl -sL "$ZIP_URL" -o ubsans.zip
unzip -o -q ubsans.zip "UbuntuSans-fonts-${VERSION}/variable/*" "UbuntuSans-fonts-${VERSION}/*LICEN*" || \
  unzip -o -q ubsans.zip "UbuntuSans-fonts-${VERSION}/variable/*"
cp "UbuntuSans-fonts-${VERSION}/variable/UbuntuSans[wdth,wght].ttf" full.ttf

echo "→ instancing wdth=100, clamping wght to ${WGHT_RANGE}"
./venv/bin/fonttools varLib.instancer full.ttf wdth=100 "wght=${WGHT_RANGE}" -o wght.ttf

echo "→ subsetting to Latin + Latin Extended, woff2"
./venv/bin/pyftsubset wght.ttf \
  --unicodes="$UNICODES" \
  --layout-features="$FEATURES" \
  --flavor=woff2 \
  --output-file="$OUT"

# Preserve the licence alongside the redistributed font (UFL requirement).
LIC="$(find "UbuntuSans-fonts-${VERSION}" -iname '*LICEN*' 2>/dev/null | head -1 || true)"
if [ -n "$LIC" ]; then cp "$LIC" "$LICENSE_OUT"; fi

echo "✓ wrote $OUT ($(du -h "$OUT" | cut -f1))"
