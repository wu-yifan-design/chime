#!/usr/bin/env bash
# Place one-shots on a silent bed of a fixed duration.
# Usage: chime-place.sh <duration_seconds> <cues.tsv> <out.wav>
# cues.tsv columns, tab-separated:
#   start_seconds    wav_path    [gain_db]
# Lines starting with # and blank lines are ignored.
set -euo pipefail

need() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "missing required tool: $1" >&2
    exit 1
  }
}

need ffmpeg
need python3

duration=${1:?usage: chime-place.sh <duration_seconds> <cues.tsv> <out.wav>}
cues=${2:?usage: chime-place.sh <duration_seconds> <cues.tsv> <out.wav>}
out=${3:?usage: chime-place.sh <duration_seconds> <cues.tsv> <out.wav>}

if [[ ! -f "$cues" ]]; then
  echo "missing cues file: $cues" >&2
  exit 1
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

ffmpeg -y -hide_banner -loglevel error -f lavfi -t "$duration" -i "anullsrc=r=48000:cl=stereo" -c:a pcm_s16le "$work/bed.wav"
current="$work/bed.wav"
index=0

while IFS=$'\t' read -r start path gain || [[ -n "${start:-}" ]]; do
  [[ -z "${start:-}" || "$start" == \#* ]] && continue
  gain=${gain:-0}
  if [[ ! -f "$path" ]]; then
    echo "missing cue file: $path" >&2
    exit 1
  fi
  delay_ms=$(python3 -c "print(int(round(float('$start') * 1000)))")
  if (( delay_ms < 0 )); then
    echo "cue start must be >= 0: $start" >&2
    exit 1
  fi
  index=$((index + 1))
  next="$work/mix-${index}.wav"
  ffmpeg -y -hide_banner -loglevel error -i "$current" -i "$path" \
    -filter_complex "[1:a]aformat=sample_rates=48000:channel_layouts=stereo,volume=${gain}dB,adelay=${delay_ms}|${delay_ms}[c];[0:a][c]amix=inputs=2:duration=first:dropout_transition=0:normalize=0" \
    -c:a pcm_s16le "$next"
  current="$next"
done <"$cues"

ffmpeg -y -hide_banner -loglevel error -i "$current" -af "alimiter=limit=0.95:level=false" -c:a pcm_s16le "$out"
echo "wrote $out ($index cues)"
