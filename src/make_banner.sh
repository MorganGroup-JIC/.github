#!/usr/bin/env bash
# Build profile/banner.webp: the static banner (banner-base.svg) with the looping
# side-by-side turntable video in the box on the right.
#
# Usage: src/make_banner.sh path/to/turntable.mp4
# Needs: rsvg-convert (librsvg), ffmpeg, img2webp (webp)   e.g. brew install librsvg ffmpeg webp
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
video="$1"
W=1600                      # output width; the SVG is 1200 x 300
k=$(echo "$W / 1200" | bc -l)
px() { printf '%.0f' "$(echo "$1 * $k" | bc -l)"; }
bx=$(px 630); by=$(px 35); bw=$(px 540); bh=$(px 230); r=$(px 12)
bw=$((bw / 2 * 2)); bh=$((bh / 2 * 2))
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT

# Render with the fonts in src/fonts (fontconfig backend, so no fonts need installing)
cat > "$tmp/fonts.conf" <<FCEOF
<?xml version="1.0"?><!DOCTYPE fontconfig SYSTEM "fonts.dtd">
<fontconfig><dir>$here/fonts</dir><include ignore_missing="yes">/opt/homebrew/etc/fonts/fonts.conf</include><cachedir>$tmp/fc-cache</cachedir></fontconfig>
FCEOF
export FONTCONFIG_FILE="$tmp/fonts.conf" PANGOCAIRO_BACKEND=fc
rsvg-convert -w "$W" "$here/banner-base.svg" -o "$tmp/base.png"
cat > "$tmp/mask.svg" <<EOF
<svg xmlns="http://www.w3.org/2000/svg" width="$bw" height="$bh"><rect width="$bw" height="$bh" fill="#000"/><rect width="$bw" height="$bh" rx="$r" fill="#fff"/></svg>
EOF
rsvg-convert "$tmp/mask.svg" -o "$tmp/mask.png"

mkdir "$tmp/f"
ffmpeg -v error -loop 1 -framerate 30 -i "$tmp/base.png" -i "$video" -i "$tmp/mask.png" -filter_complex \
  "[1:v]scale=${bw}:${bh}:flags=lanczos,format=rgba[v];[2:v]format=gray[m];[v][m]alphamerge[vr];[0:v][vr]overlay=${bx}:${by}:format=auto:shortest=1,format=rgba" \
  "$tmp/f/%03d.png"

img2webp -loop 0 -lossy -q 72 -m 6 -d 33 "$tmp"/f/*.png -o "$here/../profile/banner.webp" >/dev/null
ls -la "$here/../profile/banner.webp"
