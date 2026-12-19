#!/usr/bin/env bash
# Loudness-match two files and join them with a short gap, for A/B listening.
# Usage: chime-ab.sh <before> <after> <out.wav>
# The -16 LUFS match is only for comparison. It is not the delivery target.
set -euo pipefail

need() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "missing required tool: $1" >&2
    exit 1
  }
}

need ffmpeg

before=${1:?usage: chime-ab.sh <before> <after> <out.wav>}
after=${2:?usage: chime-ab.sh <before> <after> <out.wav>}
out=${3:?usage: chime-ab.sh <before> <after> <out.wav>}

script_dir=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

ffmpeg -y -hide_banner -loglevel error -i "$before" -vn -ac 2 -ar 48000 -c:a pcm_s16le "$work/a.wav"
ffmpeg -y -hide_banner -loglevel error -i "$after" -vn -ac 2 -ar 48000 -c:a pcm_s16le "$work/b.wav"

bash "$script_dir/chime-loudnorm.sh" "$work/a.wav" "$work/a-match.wav" -16
bash "$script_dir/chime-loudnorm.sh" "$work/b.wav" "$work/b-match.wav" -16

ffmpeg -y -hide_banner -loglevel error \
  -i "$work/a-match.wav" \
  -f lavfi -t 0.6 -i "anullsrc=r=48000:cl=stereo" \
  -i "$work/b-match.wav" \
  -filter_complex "[0:a][1:a][2:a]concat=n=3:v=0:a=1" \
  -c:a pcm_s16le "$out"

echo "wrote $out"
echo "order: before, 0.6s gap, after. Comparison loudness is -16 LUFS when the clip is long enough to measure."
