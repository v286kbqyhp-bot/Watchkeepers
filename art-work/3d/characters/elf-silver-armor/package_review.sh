#!/bin/sh
# Pass a local ffmpeg executable as argument 1. Run from repository root.
set -eu
ffmpeg_bin=${1:-ffmpeg}
preview_dir=art-work/2d/characters/elf-silver-armor
"$ffmpeg_bin" -hide_banner -loglevel error -y -framerate 14 -i "$preview_dir/frames/%03d.png" -vf 'split[a][b];[a]palettegen=stats_mode=full[p];[b][p]paletteuse=dither=bayer:bayer_scale=3' -loop 0 "$preview_dir/attack-preview.gif"
"$ffmpeg_bin" -hide_banner -loglevel error -y -framerate 14 -i "$preview_dir/frames/%03d.png" -c:v libx264 -pix_fmt yuv420p -crf 18 -movflags +faststart "$preview_dir/attack-preview.mp4"
"$ffmpeg_bin" -hide_banner -loglevel error -y -framerate 14 -i "$preview_dir/frames/%03d.png" -vf 'scale=256:256,tile=6x4' -frames:v 1 "$preview_dir/attack-contact.png"
