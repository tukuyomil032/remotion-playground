#!/bin/bash
# Films the bar scene in front of a still backdrop and makes the seamless
# README loop: loop.sh <out.webp>. Needs ffmpeg, img2webp and uv.
set -euo pipefail
out="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
cd "$(dirname "$0")"
swift build -c release --package-path stage
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/raw" "$work/clean"
stage/.build/release/Stage bar --still --slow 2 --out "$work/bar.mov"
# The bar rests in the same place at 0.6 and 10.4 s, so the cut between them does
# not show.
ffmpeg -nostdin -v error -i "$work/bar.mov" -vf "setpts=PTS/2,fps=30,
  trim=0.6:10.4,setpts=PTS-STARTPTS,crop=2880:1080:0:410,scale=1600:600:flags=lanczos" "$work/raw/%04d.png"
uv run -q --no-project --with pillow --with numpy python loop.py "$work/raw" "$work/clean"
img2webp -loop 0 -kmin 0 -kmax 0 -lossy -q 90 -m 4 -d 33 "$work"/clean/*.png -o "$out"
