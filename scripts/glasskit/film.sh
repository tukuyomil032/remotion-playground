#!/bin/bash
# Films the GlassKit scenes and prepares them for Remotion.
# Usage: film.sh [scene ...]   (default: all)
# The stage window floats over the others while it films, but takes no focus.
set -euo pipefail
cd "$(dirname "$0")/stage"
swift build -c release
out="../../../public/glasskit"
raw=".build/raw"
mkdir -p "$out" "$raw"
for scene in "${@:-bar tear crumbs parts}"; do for name in $scene; do
  # Rolling numbers and dents keep their own speed, so those scenes film at 1x.
  case $name in bar|tear) slow=2 ;; *) slow=1 ;; esac
  .build/release/Stage "$name" --out "$raw/$name.mov" --slow $slow
  ffmpeg -v error -y -i "$raw/$name.mov" -vf "setpts=PTS/$slow,fps=60,scale=2304:-2:flags=lanczos" -an \
    -c:v libx264 -preset medium -crf 12 -g 30 -pix_fmt yuv420p \
    -color_primaries bt709 -color_trc bt709 -colorspace bt709 "$out/$name.mp4"
done; done
