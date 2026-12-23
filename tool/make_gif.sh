#!/bin/sh
# Builds docs/gameplay.gif from the frames written by tool/render_gif_test.dart.
set -e
mkdir -p docs
ffmpeg -loglevel error -y -framerate 20 -i build/gif/f%04d.png \
  -vf "scale=640:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=96:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle" \
  -loop 0 docs/gameplay.gif
ls -la docs/gameplay.gif
