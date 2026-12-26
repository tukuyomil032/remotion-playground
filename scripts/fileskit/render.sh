#!/bin/bash
# Renders the FilesKit film, then fits it in the 10 MB GitHub takes per video.
set -euo pipefail
cd "$(dirname "$0")/../.."
master=out/fileskit-master.mp4
final=out/fileskit-promo.mp4
log=out/fileskit-pass
bunx remotion render src/index.ts FilesKitPromo "$master" --codec=h264 --crf=12 --color-space=bt709 --gl=angle --concurrency=4 --log=error
encode=(-c:v libx264 -preset slow -b:v 2200k -pix_fmt yuv420p -color_range tv -color_primaries bt709 -color_trc bt709 -colorspace bt709 -passlogfile "$log" -an)
ffmpeg -nostdin -v error -y -i "$master" -vf scale=out_range=tv "${encode[@]}" -pass 1 -f mp4 /dev/null
ffmpeg -nostdin -v error -y -i "$master" -vf scale=out_range=tv "${encode[@]}" -pass 2 -movflags +faststart "$final"
rm -f "$log"-0.log "$log"-0.log.mbtree
