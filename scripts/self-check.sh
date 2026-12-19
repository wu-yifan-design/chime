#!/usr/bin/env bash
# Technical check of the local scripts. Uses a generated fixture, not a real video.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

need() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "missing required tool: $1" >&2
    exit 1
  }
}

need ffmpeg
need ffprobe
need python3

fixture="$work/fixture.mp4"
ffmpeg -y -hide_banner -loglevel error \
  -f lavfi -t 4 -i "testsrc=size=320x240:rate=24" \
  -f lavfi -t 4 -i "sine=frequency=220:sample_rate=48000" \
  -c:v libx264 -pix_fmt yuv420p -c:a aac -shortest "$fixture"

session="$work/session"
bash "$root/scripts/chime-inspect.sh" "$fixture" "$session"

test -f "$session/inspect/audio.wav"
test -f "$session/inspect/waveform.png"
test -f "$session/inspect/ebur128-summary.txt"
test -f "$session/inspect/scene-candidates.txt"
grep -q "duration=" "$session/inspect/manifest.txt"

bash "$root/scripts/chime-synth.sh" thump "$work/thump.wav" 58 0.35 4
bash "$root/scripts/chime-synth.sh" step "$work/step.wav" 9
bash "$root/scripts/chime-synth.sh" click "$work/click.wav" 2
bash "$root/scripts/chime-synth.sh" whoosh "$work/whoosh.wav" 0.7 5
bash "$root/scripts/chime-synth.sh" blip "$work/blip.wav"
bash "$root/scripts/chime-synth.sh" roomtone "$work/room.wav" 4 3
bash "$root/scripts/chime-synth.sh" motif "$work/motif.wav" 220:0.25 0:0.1 277:0.25 330:0.45
bash "$root/scripts/chime-synth.sh" silence "$work/silence.wav" 4

whoosh_dur=$(ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$work/whoosh.wav")
python3 -c "import sys; d=float('$whoosh_dur'); sys.exit(0 if abs(d-0.7)<0.02 else 1)"

motif_dur=$(ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$work/motif.wav")
python3 -c "import sys; d=float('$motif_dur'); sys.exit(0 if abs(d-1.05)<0.05 else 1)"

printf '1.000\t%s\t-4\n2.400\t%s\t-8\n' "$work/thump.wav" "$work/step.wav" >"$work/cues.tsv"
bash "$root/scripts/chime-place.sh" 4 "$work/cues.tsv" "$work/sfx.wav"

placed=$(ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$work/sfx.wav")
python3 -c "import sys; d=float('$placed'); sys.exit(0 if abs(d-4)<0.05 else 1)"

# The placed bed should be louder around the first hit than in the opening silence.
ffmpeg -hide_banner -ss 0 -t 0.4 -i "$work/sfx.wav" -af volumedetect -f null - >"$work/open.txt" 2>&1
ffmpeg -hide_banner -ss 1.0 -t 0.3 -i "$work/sfx.wav" -af volumedetect -f null - >"$work/hit.txt" 2>&1
python3 - "$work/open.txt" "$work/hit.txt" <<'PY'
import re, sys
def mean(path):
    text = open(path, errors="replace").read()
    match = re.search(r"mean_volume:\s*(-?inf|-?[0-9.]+)", text)
    if not match or match.group(1) == "-inf":
        return -120.0
    return float(match.group(1))
opening = mean(sys.argv[1])
hit = mean(sys.argv[2])
if not hit > opening + 6:
    raise SystemExit(f"expected the hit window to be louder than the opening, got {hit} vs {opening}")
PY

printf '%s\t-18\n%s\t-6\n%s\t-14\n' "$work/room.wav" "$work/sfx.wav" "$work/motif.wav" >"$work/stems.tsv"
bash "$root/scripts/chime-mix.sh" "$work/mix.wav" -14 "$work/stems.tsv"
test -f "$work/mix.wav"
test -s "$work/mix.wav.measure.txt"

bash "$root/scripts/chime-mux.sh" "$fixture" "$work/mix.wav" "$work/out.mp4"
vcodec=$(ffprobe -v error -select_streams v:0 -show_entries stream=codec_name -of default=nw=1:nk=1 "$work/out.mp4")
acodec=$(ffprobe -v error -select_streams a:0 -show_entries stream=codec_name -of default=nw=1:nk=1 "$work/out.mp4")
[[ "$vcodec" == "h264" ]]
[[ "$acodec" == "aac" ]]

bash "$root/scripts/chime-ab.sh" "$fixture" "$work/out.mp4" "$work/ab.wav"
test -s "$work/ab.wav"

# A file with no audio stream should still inspect.
silent="$work/silent.mp4"
ffmpeg -y -hide_banner -loglevel error -f lavfi -t 1.5 -i "testsrc=size=160x120:rate=12" -c:v libx264 -pix_fmt yuv420p -an "$silent"
bash "$root/scripts/chime-inspect.sh" "$silent" "$work/silent-session"
test -f "$work/silent-session/inspect/NO_AUDIO"

# Library skill: license classifier, offline.
lib="$root/scripts/chime-library.py"
test -f "$root/skills/chime-library/SKILL.md"
python3 "$lib" classify cc0 pdm by by-sa by-nd by-nc by-nc-sa by-nc-nd something-odd >"$work/classify.txt"
python3 - "$work/classify.txt" <<'PY'
import sys
rows = {line.split("\t")[0]: line.split("\t")[1] for line in open(sys.argv[1]).read().splitlines()}
want = {"cc0": "public-domain", "pdm": "public-domain", "by": "attribution", "by-sa": "share-alike",
        "by-nd": "no-derivatives", "by-nc": "non-commercial", "by-nc-sa": "non-commercial",
        "by-nc-nd": "non-commercial", "something-odd": "unknown"}
bad = {k: rows.get(k) for k, v in want.items() if rows.get(k) != v}
if bad:
    raise SystemExit(f"license classifier mismatch: {bad}")
PY

# The old blanket ban on library downloads must not come back.
if grep -rn -i -E "do not download (a library|music or sound libraries|stock music|songs)" "$root" --include='*.md' >/dev/null; then
  echo "found an old 'do not download' rule" >&2
  exit 1
fi

echo "self-check passed"
