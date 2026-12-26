#!/bin/bash
# Films the scenes of the FilesKit film into public/fileskit/. Run build.sh first.
# film.sh [scene...]   TAKES=3 films each scene three times and keeps the smoothest.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
film="${FILESKIT_FILM_DIR:-$HOME/Documents/dev/JS/App/MC-Vector/native/.build/film}"
app="$film/FilesKit Film.app/Contents/MacOS/MCVector"
out="$here/../../public/fileskit"
raw="$film/raw"
mkdir -p "$raw" "$out"
[ -d "$film/data-master" ] || (cd "$here" && uv run --with pillow --with numpy demo.py "$film/data-master")
[ $# -gt 0 ] || set -- views find work toolbar

for scene in "$@"; do
  best=0
  for take in $(seq "${TAKES:-3}"); do
    # Every take starts from the same files and settings.
    rm -rf "$film/data"
    cp -Rcp "$film/data-master" "$film/data"
    defaults delete com.tukuyomi032.fileskit.film 2>/dev/null || true
    result="$(MCVECTOR_DATA_DIR="$film/data" MC_VECTOR_E2E=1 "$app" "$scene" --out "$raw/take.mov" 2>"$raw/$scene.err" | tail -1)"
    echo "$scene take $take: $result"
    case "$result" in *MISSING*) continue ;; esac
    frames="$(sed -E 's/.*frames=([0-9]+).*/\1/' <<<"$result")"
    if [ "$frames" -gt "$best" ]; then best="$frames"; mv -f "$raw/take.mov" "$raw/$scene.mov"; fi
  done
  [ "$best" -gt 0 ] || { echo "$scene: no usable take"; exit 1; }
  # The stage plays at half speed (FilmStage.slow). A window at rest sends no
  # pictures, so the last one is held for the film to run past it.
  ffmpeg -v error -y -i "$raw/$scene.mov" -vf "setpts=PTS/2,fps=60,tpad=stop_mode=clone:stop_duration=3,scale=2304:-2:flags=lanczos,setsar=1" \
    -c:v libx264 -crf 12 -preset medium -pix_fmt yuv420p \
    -color_primaries bt709 -color_trc bt709 -colorspace bt709 -movflags +faststart -an "$out/$scene.mp4"
done
