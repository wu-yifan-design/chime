#!/usr/bin/env bash
# Collect technical facts about a video. This script does not judge taste.
# Usage: chime-inspect.sh <media> <session-dir> [scene-threshold]
set -euo pipefail

need() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "missing required tool: $1" >&2
    exit 1
  }
}

need ffmpeg
need ffprobe
need python3

media=${1:?usage: chime-inspect.sh <media> <session-dir> [scene-threshold]}
session=${2:?usage: chime-inspect.sh <media> <session-dir> [scene-threshold]}
thresh=${3:-0.3}

if [[ ! -f "$media" ]]; then
  echo "not a file: $media" >&2
  exit 1
fi

inspect="$session/inspect"
mkdir -p "$inspect" "$session/notes" "$session/stems" "$session/out"

ffprobe -v error -print_format json -show_format -show_streams "$media" >"$inspect/ffprobe.json"

duration=$(ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$media" || true)
if [[ -z "$duration" || "$duration" == "N/A" ]]; then
  echo "could not read duration" >&2
  exit 1
fi
printf '%s\n' "$duration" >"$inspect/duration.txt"

has_audio=$(ffprobe -v error -select_streams a:0 -show_entries stream=index -of csv=p=0 "$media" || true)
has_video=$(ffprobe -v error -select_streams v:0 -show_entries stream=index -of csv=p=0 "$media" || true)

rm -f "$inspect/NO_AUDIO" "$inspect/NO_VIDEO"

if [[ -n "$has_audio" ]]; then
  ffmpeg -y -hide_banner -loglevel error -i "$media" -vn -ac 2 -ar 48000 -c:a pcm_s16le "$inspect/audio.wav"
else
  printf '%s\n' "no audio stream; inspect/audio.wav is generated silence matching the container duration" >"$inspect/NO_AUDIO"
  ffmpeg -y -hide_banner -loglevel error -f lavfi -t "$duration" -i "anullsrc=r=48000:cl=stereo" -c:a pcm_s16le "$inspect/audio.wav"
fi

ffmpeg -hide_banner -i "$inspect/audio.wav" -af volumedetect -f null - >"$inspect/volumedetect.txt" 2>&1 || true
ffmpeg -hide_banner -i "$inspect/audio.wav" -af ebur128=peak=true -f null - >"$inspect/ebur128.txt" 2>&1 || true
ffmpeg -hide_banner -i "$inspect/audio.wav" -af astats -f null - >"$inspect/astats.txt" 2>&1 || true
ffmpeg -hide_banner -i "$inspect/audio.wav" -af silencedetect=noise=-35dB:d=0.25 -f null - >"$inspect/silence.txt" 2>&1 || true

tail -n 30 "$inspect/ebur128.txt" >"$inspect/ebur128-summary.txt"
grep -E 'silence_(start|end)' "$inspect/silence.txt" >"$inspect/silence-events.txt" || true

ffmpeg -y -hide_banner -loglevel error -i "$inspect/audio.wav" -filter_complex "showwavespic=s=1600x240:colors=white" "$inspect/waveform.png"
ffmpeg -y -hide_banner -loglevel error -i "$inspect/audio.wav" -lavfi "showspectrumpic=s=1600x512:legend=1" "$inspect/spectrogram.png"

if [[ -n "$has_video" ]]; then
  fps=$(ffprobe -v error -select_streams v:0 -show_entries stream=r_frame_rate -of default=nw=1:nk=1 "$media")
  printf '%s\n' "$fps" >"$inspect/fps.txt"
  ffmpeg -hide_banner -i "$media" -filter:v "select='gt(scene,${thresh})',showinfo" -an -f null - >"$inspect/scenes.raw" 2>&1 || true
  python3 - "$inspect/scenes.raw" "$inspect/scene-candidates.txt" "$thresh" <<'PY'
import re
import sys

raw = open(sys.argv[1], errors="replace").read()
times = re.findall(r"pts_time:([0-9.]+)", raw)
with open(sys.argv[2], "w", encoding="utf-8") as handle:
    handle.write(f"# scene threshold {sys.argv[3]}; candidate cut times in seconds; confirm against the picture\n")
    for stamp in times:
        handle.write(stamp + "\n")
PY
else
  printf '%s\n' "no video stream; picture timing cannot be checked from this file" >"$inspect/NO_VIDEO"
fi

{
  echo "media=$media"
  echo "duration=$duration"
  echo "scene_threshold=$thresh"
  echo "has_audio=$([[ -n "$has_audio" ]] && echo yes || echo no)"
  echo "has_video=$([[ -n "$has_video" ]] && echo yes || echo no)"
} >"$inspect/manifest.txt"

echo "wrote $inspect"
