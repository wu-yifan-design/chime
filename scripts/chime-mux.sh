#!/usr/bin/env bash
# Replace a video's audio. Copies the video stream. Pads or trims audio to the picture duration.
# Usage: chime-mux.sh <video> <audio.wav> <out.mp4>
# Exit 2 if the video stream cannot be copied.
set -euo pipefail

need() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "missing required tool: $1" >&2
    exit 1
  }
}

need ffmpeg
need ffprobe

video=${1:?usage: chime-mux.sh <video> <audio.wav> <out.mp4>}
audio=${2:?usage: chime-mux.sh <video> <audio.wav> <out.mp4>}
out=${3:?usage: chime-mux.sh <video> <audio.wav> <out.mp4>}

duration=$(ffprobe -v error -select_streams v:0 -show_entries stream=duration -of default=nw=1:nk=1 "$video" || true)
if [[ -z "$duration" || "$duration" == "N/A" ]]; then
  duration=$(ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$video")
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

ffmpeg -y -hide_banner -loglevel error -i "$audio" \
  -af "aformat=sample_rates=48000:channel_layouts=stereo,apad,atrim=0:${duration},asetpts=PTS-STARTPTS" \
  -c:a pcm_s16le "$work/fit.wav"

if ffmpeg -y -hide_banner -loglevel error -i "$video" -i "$work/fit.wav" \
  -map 0:v:0 -map 1:a:0 -c:v copy -c:a aac -b:a 192k -movflags +faststart "$out"; then
  echo "wrote $out (video copied)"
  exit 0
fi

echo "video stream copy failed; re-encode only after the check skill says to" >&2
exit 2
