#!/usr/bin/env bash
# Build a local gesture. These are raw materials, not a sound library.
# Usage:
#   chime-synth.sh thump    <out.wav> [freq_hz] [duration] [seed]
#   chime-synth.sh step     <out.wav> [seed]
#   chime-synth.sh click    <out.wav> [seed]
#   chime-synth.sh whoosh   <out.wav> [duration] [seed]
#   chime-synth.sh blip     <out.wav> [freq_high] [freq_low]
#   chime-synth.sh roomtone <out.wav> <duration> [seed]
#   chime-synth.sh tone     <out.wav> <freq_hz> <duration>
#   chime-synth.sh silence  <out.wav> <duration>
#   chime-synth.sh motif    <out.wav> <freq:seconds> [freq:seconds ...]
# A motif frequency of 0 is a rest.
set -euo pipefail

need() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "missing required tool: $1" >&2
    exit 1
  }
}

need ffmpeg
need python3

kind=${1:?usage: chime-synth.sh <kind> <out.wav> ...}
out=${2:?usage: chime-synth.sh <kind> <out.wav> ...}
shift 2

case "$kind" in
  thump)
    freq=${1:-62}
    dur=${2:-0.40}
    seed=${3:-1}
    body=$(python3 -c "print(max(0.05, float('$dur') * 0.35))")
    fade_start=$(python3 -c "print(max(0.02, float('$dur') * 0.08))")
    fade_dur=$(python3 -c "print(max(0.05, float('$dur') - float('$fade_start')))")
    ffmpeg -y -hide_banner -loglevel error \
      -f lavfi -t "$dur" -i "sine=frequency=${freq}:sample_rate=48000" \
      -f lavfi -t "$body" -i "anoisesrc=color=brown:sample_rate=48000:amplitude=0.5:seed=${seed}" \
      -filter_complex "[0:a]afade=t=in:d=0.005,afade=t=out:st=${fade_start}:d=${fade_dur},lowpass=f=140,aformat=channel_layouts=stereo[s];[1:a]afade=t=out:st=0.01:d=0.10,lowpass=f=500,aformat=channel_layouts=stereo[n];[s][n]amix=inputs=2:normalize=0:duration=longest,alimiter=limit=0.89" \
      -c:a pcm_s16le "$out"
    ;;
  step)
    seed=${1:-1}
    freq=$(python3 -c "print(70 + (int('$seed') % 7) * 4)")
    ffmpeg -y -hide_banner -loglevel error \
      -f lavfi -t 0.16 -i "sine=frequency=${freq}:sample_rate=48000" \
      -f lavfi -t 0.05 -i "anoisesrc=color=brown:sample_rate=48000:amplitude=0.45:seed=${seed}" \
      -f lavfi -t 0.03 -i "anoisesrc=color=white:sample_rate=48000:amplitude=0.35:seed=$((seed + 17))" \
      -filter_complex "[0:a]afade=t=in:d=0.003,afade=t=out:st=0.02:d=0.12,lowpass=f=180,aformat=channel_layouts=stereo[s];[1:a]afade=t=out:st=0.008:d=0.04,lowpass=f=700,aformat=channel_layouts=stereo[n];[2:a]highpass=f=1500,afade=t=out:st=0.004:d=0.02,aformat=channel_layouts=stereo,volume=0.35[c];[s][n][c]amix=inputs=3:normalize=0:duration=longest,alimiter=limit=0.89" \
      -c:a pcm_s16le "$out"
    ;;
  click)
    seed=${1:-1}
    ffmpeg -y -hide_banner -loglevel error \
      -f lavfi -t 0.06 -i "anoisesrc=color=white:sample_rate=48000:amplitude=0.7:seed=${seed}" \
      -af "highpass=f=1800,afade=t=out:st=0.004:d=0.04,aformat=channel_layouts=stereo" \
      -c:a pcm_s16le "$out"
    ;;
  whoosh)
    dur=${1:-0.70}
    seed=${2:-1}
    fade_out_start=$(python3 -c "print(max(0.05, float('$dur') * 0.5))")
    fade_out_dur=$(python3 -c "print(max(0.05, float('$dur') - float('$fade_out_start')))")
    ffmpeg -y -hide_banner -loglevel error \
      -f lavfi -t 1.6 -i "anoisesrc=color=pink:sample_rate=48000:amplitude=0.5:seed=${seed}" \
      -af "asetrate=22050,aresample=48000,atempo=1.5,highpass=f=200,lowpass=f=4200,afade=t=in:d=0.25,afade=t=out:st=${fade_out_start}:d=${fade_out_dur},atrim=0:${dur},asetpts=PTS-STARTPTS,aformat=channel_layouts=stereo" \
      -c:a pcm_s16le "$out"
    ;;
  blip)
    high=${1:-880}
    low=${2:-660}
    ffmpeg -y -hide_banner -loglevel error \
      -f lavfi -t 0.12 -i "sine=frequency=${high}:sample_rate=48000" \
      -f lavfi -t 0.14 -i "sine=frequency=${low}:sample_rate=48000" \
      -filter_complex "[0:a]afade=t=in:d=0.004,afade=t=out:st=0.08:d=0.04[a];[1:a]afade=t=in:d=0.004,afade=t=out:st=0.08:d=0.06[b];[a][b]concat=n=2:v=0:a=1,aformat=channel_layouts=stereo,volume=0.35" \
      -c:a pcm_s16le "$out"
    ;;
  roomtone)
    dur=${1:?roomtone needs a duration}
    seed=${2:-3}
    ffmpeg -y -hide_banner -loglevel error \
      -f lavfi -t "$dur" -i "anoisesrc=color=brown:sample_rate=48000:amplitude=0.04:seed=${seed}" \
      -af "highpass=f=40,lowpass=f=500,aformat=channel_layouts=stereo" \
      -c:a pcm_s16le "$out"
    ;;
  tone)
    freq=${1:?tone needs a frequency}
    dur=${2:?tone needs a duration}
    fade_out=$(python3 -c "print(max(0.0, float('$dur') - 0.03))")
    ffmpeg -y -hide_banner -loglevel error \
      -f lavfi -t "$dur" -i "sine=frequency=${freq}:sample_rate=48000" \
      -af "afade=t=in:d=0.01,afade=t=out:st=${fade_out}:d=0.03,aformat=channel_layouts=stereo,volume=0.25" \
      -c:a pcm_s16le "$out"
    ;;
  silence)
    dur=${1:?silence needs a duration}
    ffmpeg -y -hide_banner -loglevel error \
      -f lavfi -t "$dur" -i "anullsrc=r=48000:cl=stereo" \
      -c:a pcm_s16le "$out"
    ;;
  motif)
    if [[ $# -lt 1 ]]; then
      echo "motif needs at least one freq:seconds pair" >&2
      exit 1
    fi
    python3 - "$out" "$@" <<'PY'
import subprocess
import sys

out = sys.argv[1]
pairs = sys.argv[2:]
inputs = []
filters = []
labels = []
for index, spec in enumerate(pairs):
    if ":" not in spec:
        raise SystemExit(f"motif part must look like freq:seconds, got {spec}")
    freq_text, dur_text = spec.split(":", 1)
    freq = float(freq_text)
    dur = float(dur_text)
    if dur <= 0:
        raise SystemExit(f"motif duration must be positive: {spec}")
    if freq == 0:
        inputs += ["-f", "lavfi", "-t", f"{dur:.4f}", "-i", "anullsrc=r=48000:cl=stereo"]
        filters.append(f"[{index}:a]aformat=channel_layouts=stereo[n{index}]")
    else:
        fade_out = max(0.0, dur - 0.02)
        inputs += ["-f", "lavfi", "-t", f"{dur:.4f}", "-i", f"sine=frequency={freq}:sample_rate=48000"]
        filters.append(
            f"[{index}:a]aformat=channel_layouts=stereo,afade=t=in:d=0.01,afade=t=out:st={fade_out:.4f}:d=0.02,volume=0.22[n{index}]"
        )
    labels.append(f"[n{index}]")

graph = ";".join(filters) + ";" + "".join(labels) + f"concat=n={len(pairs)}:v=0:a=1[out]"
cmd = ["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", *inputs, "-filter_complex", graph, "-map", "[out]", "-c:a", "pcm_s16le", out]
subprocess.run(cmd, check=True)
PY
    ;;
  *)
    echo "unknown kind: $kind" >&2
    exit 1
    ;;
esac

echo "wrote $out"
