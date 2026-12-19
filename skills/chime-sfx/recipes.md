# Local effect recipes

These gestures are raw material. They are synthesized at runtime. They are not recordings, and they are not a library to ship inside a video without shaping, timing, and a listen.

All outputs are 48 kHz stereo WAV.

## Script

```bash
bash scripts/chime-synth.sh thump out.wav 62 0.40 1
bash scripts/chime-synth.sh step out.wav 4
bash scripts/chime-synth.sh click out.wav 2
bash scripts/chime-synth.sh whoosh out.wav 0.70 1
bash scripts/chime-synth.sh blip out.wav 880 660
bash scripts/chime-synth.sh roomtone out.wav 12 3
```

The last number on thump, step, click, whoosh, and roomtone is a seed. Change it when the same cause happens again.

## What each gesture is for

- `thump` — a dull contact: a kettle set down, a bag on a table, a soft body hit. Lower the frequency for a heavier object. Do not use it as a trailer impact on every cut.
- `step` — a foot or a small hard contact. Vary the seed on every repeat.
- `click` — a switch, a UI tick, a small latch. Keep it short.
- `whoosh` — a camera move or a designed pass-by. It is the wrong default for a hard cut.
- `blip` — a small interface confirmation. Skip it if the picture has no interface.
- `roomtone` — a low bed for a quiet interior. It should sit under the mix, not announce itself.

## ffmpeg equivalents

Contact:

```bash
ffmpeg -y -f lavfi -t 0.40 -i "sine=frequency=62:sample_rate=48000" \
  -f lavfi -t 0.14 -i "anoisesrc=color=brown:sample_rate=48000:amplitude=0.5:seed=1" \
  -filter_complex "[0:a]afade=t=in:d=0.005,afade=t=out:st=0.03:d=0.37,lowpass=f=140,aformat=channel_layouts=stereo[s];[1:a]afade=t=out:st=0.01:d=0.10,lowpass=f=500,aformat=channel_layouts=stereo[n];[s][n]amix=inputs=2:normalize=0:duration=longest,alimiter=limit=0.89" \
  -c:a pcm_s16le thump.wav
```

Whoosh, then trim to the planned length:

```bash
ffmpeg -y -f lavfi -t 1.6 -i "anoisesrc=color=pink:sample_rate=48000:amplitude=0.5:seed=1" \
  -af "asetrate=22050,aresample=48000,atempo=1.5,highpass=f=200,lowpass=f=4200,afade=t=in:d=0.25,afade=t=out:st=0.35:d=0.35,atrim=0:0.70,asetpts=PTS-STARTPTS,aformat=channel_layouts=stereo" \
  -c:a pcm_s16le whoosh.wav
```

Room tone:

```bash
ffmpeg -y -f lavfi -t 12 -i "anoisesrc=color=brown:sample_rate=48000:amplitude=0.04:seed=3" \
  -af "highpass=f=40,lowpass=f=500,aformat=channel_layouts=stereo" \
  -c:a pcm_s16le roomtone.wav
```

## Shape after synthesis

The gesture is not finished when the file exists.

- Trim leading silence so the start time means something. These recipes start at the attack, except `whoosh`, whose swell is part of the sound.
- Set level in the cue list or the mix, not by normalizing every effect to full scale.
- For a farther sound, low-pass and lower the level:

```bash
ffmpeg -y -i close.wav -af "lowpass=f=1800,volume=-8dB" far.wav
```

- For a shorter room, cut the tail with a fade. Do not add a long hall to a close shot.

## Placement

```bash
bash scripts/chime-place.sh 12 stems/sfx-cues.tsv stems/sfx.wav
```

`sfx-cues.tsv` is tab-separated: start seconds, file path, optional gain in dB.

The place script cuts any tail that runs past the picture duration. If a tail matters, shorten the gesture before placing it.

## User recordings

If the user records a real tap, footstep, or room, convert it and use that instead of the synth gesture:

```bash
ffmpeg -y -i user-tap.m4a -ac 2 -ar 48000 -c:a pcm_s16le stems/sfx-parts/tap.wav
```

Ask them to confirm they may use that recording in this video. Recordings from openly licensed libraries are allowed through `skills/chime-library/SKILL.md`, with source, license, and attribution recorded.
