#!/usr/bin/env bash
#
# build-font-inter.sh — (Re)generate the self-hosted Inter variable subset.
#
# Inter is a clean, clinical sans-serif designed for screen readability (used
# for the Veridian Pharmaceuticals site — pharmaceutical/medical UI).
# Variable, single wght axis 100..900, OFL. We clamp to 200..700 (the range
# grunt sites use) and subset to Latin + Latin Extended.
#
# Output: fonts/inter-v4-latin.woff2
#
# Requirements: python3, and fonttools[woff] + brotli (installed into a venv).
# Inter is licensed under the SIL Open Font License 1.1 (OFL); the subset is
# a permitted derivative — keep fonts/Inter-LICENSE.txt next to it.
set -euo pipefail

VERSION="4.1"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${ROOT}/fonts/inter-v4-latin.woff2"
LICENSE_OUT="${ROOT}/fonts/Inter-LICENSE.txt"

# Inter variable TTF from the rsms/inter GitHub releases.
# The release zip contains InterVariable.ttf (roman) and InterVariable-Italic.ttf.
ZIP_URL="https://github.com/rsms/inter/releases/download/v${VERSION}/Inter-${VERSION}.zip"

# Same Latin + Latin Extended union as the Ubuntu Sans / Quicksand builds.
UNICODES="U+0000-00FF,U+0131,U+0152-0153,U+02BB-02BC,U+02BD-02C5,U+02C6,U+02C7-02CC,U+02CE-02D7,U+02DA,U+02DC,U+02DD-02FF,U+0100-02BA,U+0304,U+0308,U+0329,U+1D00-1DBF,U+1E00-1E9F,U+1EF2-1EFF,U+2000-206F,U+2020,U+20A0-20AB,U+20AC,U+20AD-20C0,U+2113,U+2122,U+2191,U+2193,U+2212,U+2215,U+2C60-2C7F,U+A720-A7FF,U+FEFF,U+FFFD"

# Weight axis range (Inter ships 100..900; clamp to what we use).
WGHT_RANGE="200:700"

# Keep meaningful shaping features; skip stylistic sets / character variants
# to keep the file small. They can be re-added if needed.
FEATURES="ccmp,locl,mark,mkmk,kern,liga,clig,calt,rlig,frac,dnom,numr,case,cpsp"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cd "$WORK"

echo "→ setting up fonttools venv"
python3 -m venv venv
./venv/bin/pip install -q "fonttools[woff]" brotli

echo "→ downloading Inter ${VERSION}"
curl -sL "$ZIP_URL" -o inter.zip
unzip -o -q inter.zip

# Find the variable TTF (roman, not italic)
VARTTF="$(find . -name 'InterVariable.ttf' -not -name '*Italic*' | head -1)"
if [ -z "$VARTTF" ]; then
  # Fallback: older releases use Inter[opsz,wght].ttf or similar
  VARTTF="$(find . -name 'Inter*wght*' -name '*.ttf' -not -name '*Italic*' | head -1)"
fi
if [ -z "$VARTTF" ]; then
  echo "ERROR: could not find Inter variable TTF in the release zip"
  ls -laR .
  exit 1
fi
echo "  found: $VARTTF"
cp "$VARTTF" full.ttf

# Inter may have an opsz (optical size) axis — instance it to 16 (body text default)
# and drop it, keeping only the wght axis. If opsz doesn't exist, instancer ignores it.
echo "→ instancing opsz=16 (if present), clamping wght to ${WGHT_RANGE}"
./venv/bin/fonttools varLib.instancer full.ttf opsz=16 "wght=${WGHT_RANGE}" -o wght.ttf 2>/dev/null || \
  ./venv/bin/fonttools varLib.instancer full.ttf "wght=${WGHT_RANGE}" -o wght.ttf

echo "→ subsetting to Latin + Latin Extended, woff2"
./venv/bin/pyftsubset wght.ttf \
  --unicodes="$UNICODES" \
  --layout-features="$FEATURES" \
  --flavor=woff2 \
  --output-file="$OUT"

# Preserve the licence alongside the redistributed font (OFL requirement).
# Inter's zip has LICENSE.txt at the root; use -maxdepth to avoid matching pip's dist-info.
LIC="$(find . -maxdepth 1 -iname 'LICENSE*' -o -maxdepth 1 -iname 'OFL*' 2>/dev/null | head -1 || true)"
if [ -n "$LIC" ]; then cp "$LIC" "$LICENSE_OUT"; fi

echo "✓ wrote $OUT ($(du -h "$OUT" | cut -f1))"
