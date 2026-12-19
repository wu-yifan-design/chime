#!/usr/bin/env bash
# Mix stems, then loudness-normalize the result.
# Usage: chime-mix.sh <out.wav> <target_I> <stems.tsv>
# stems.tsv columns, tab-separated:
#   wav_path    gain_db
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

out=${1:?usage: chime-mix.sh <out.wav> <target_I> <stems.tsv>}
target=${2:?usage: chime-mix.sh <out.wav> <target_I> <stems.tsv>}
stems=${3:?usage: chime-mix.sh <out.wav> <target_I> <stems.tsv>}

if [[ ! -f "$stems" ]]; then
  echo "missing stems file: $stems" >&2
  exit 1
fi

script_dir=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

inputs=()
filter=""
labels=""
count=0

while IFS=$'\t' read -r path gain || [[ -n "${path:-}" ]]; do
  [[ -z "${path:-}" || "$path" == \#* ]] && continue
  gain=${gain:-0}
  if [[ ! -f "$path" ]]; then
    echo "missing stem: $path" >&2
    exit 1
  fi
  inputs+=(-i "$path")
  filter+="[${count}:a]aformat=sample_rates=48000:channel_layouts=stereo,volume=${gain}dB[s${count}];"
  labels+="[s${count}]"
  count=$((count + 1))
done <"$stems"

if (( count < 1 )); then
  echo "no stems in $stems" >&2
  exit 1
fi

filter+="${labels}amix=inputs=${count}:duration=longest:dropout_transition=0:normalize=0,alimiter=limit=0.95:level=false[out]"

ffmpeg -y -hide_banner -loglevel error "${inputs[@]}" -filter_complex "$filter" -map "[out]" -c:a pcm_s16le "$work/premaster.wav"
bash "$script_dir/chime-loudnorm.sh" "$work/premaster.wav" "$out" "$target"
