#!/usr/bin/env bash
# Two-pass loudness normalize, or peak-limit a clip shorter than 3 seconds.
# Usage: chime-loudnorm.sh <in.wav> <out.wav> <integrated_lufs>
# Writes <out>.loudnorm.json when a two-pass measure ran.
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

src=${1:?usage: chime-loudnorm.sh <in.wav> <out.wav> <integrated_lufs>}
out=${2:?usage: chime-loudnorm.sh <in.wav> <out.wav> <integrated_lufs>}
target=${3:?usage: chime-loudnorm.sh <in.wav> <out.wav> <integrated_lufs>}

duration=$(ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$src")
short=$(python3 -c "print(1 if float('$duration') < 3 else 0)")

if [[ "$short" == "1" ]]; then
  ffmpeg -y -hide_banner -loglevel error -i "$src" -af "alimiter=limit=0.8414:level=false" -c:a pcm_s16le "$out"
  echo "short clip (${duration}s): skipped integrated loudness; peak-limited near -1.5 dBFS"
  exit 0
fi

log=$(mktemp)
trap 'rm -f "$log"' EXIT

ffmpeg -hide_banner -i "$src" -af "loudnorm=I=${target}:TP=-1.5:LRA=11:print_format=json" -f null - >"$log" 2>&1

filter=$(python3 - "$log" "$target" "$out.loudnorm.json" <<'PY'
import json
import sys

text = open(sys.argv[1], errors="replace").read()
start = text.rfind("{")
end = text.rfind("}")
if start < 0 or end < start:
    raise SystemExit("loudnorm did not print JSON")
data = json.loads(text[start : end + 1])
open(sys.argv[3], "w", encoding="utf-8").write(json.dumps(data, indent=2) + "\n")

raw = str(data.get("input_i", ""))
if raw in {"-inf", "inf", "nan", ""}:
    print("SILENCE")
    raise SystemExit(0)
try:
    measured = float(raw)
except ValueError:
    print("SILENCE")
    raise SystemExit(0)
if measured < -70:
    print("SILENCE")
    raise SystemExit(0)

target = sys.argv[2]
print(
    "loudnorm=I={}:TP=-1.5:LRA=11:measured_I={}:measured_TP={}:measured_LRA={}:measured_thresh={}:offset={}:linear=true:print_format=summary".format(
        target,
        data["input_i"],
        data["input_tp"],
        data["input_lra"],
        data["input_thresh"],
        data["target_offset"],
    )
)
PY
)

if [[ "$filter" == "SILENCE" ]]; then
  cp "$src" "$out"
  echo "input is near silence; left level unchanged"
  exit 0
fi

ffmpeg -y -hide_banner -loglevel error -i "$src" -af "$filter" -c:a pcm_s16le "$out"
ffmpeg -hide_banner -i "$out" -af ebur128=peak=true -f null - >"${out}.measure.txt" 2>&1 || true
echo "wrote $out"
tail -n 16 "${out}.measure.txt" || true
