---
name: chime-mix
description: Mix repaired sound effects, ambience, music, and voice for a generated video, set loudness, and mux the new audio onto the original picture. Use after chime-sync.
---

# chime-mix

中文摘要：把人声、音效、环境和音乐分开调平衡，再做响度，并把新声音封装回原画面。视频流尽量直接复制。响度数字以这次测量为准。

## Goal

Write `out/mix.wav` and `out/picture.mp4`. Keep the source video untouched.

## Stems

Mix only stems that exist:

- `voice` if a real voice stem exists
- `sfx`
- `ambience`
- `music`

If the original speech is still glued to the old bed, the plan should already say what file carries that speech. Do not add the full original mix on top of a new bed. That doubles the slop.

Pad or trim every stem to the picture duration before mixing.

## Starting balance

These are starting points for a first listen, not measured truths:

- speech, when present, stays easy to follow
- a contact effect is clear at the moment of the action
- music sits under speech and under important effects
- ambience is noticeable when the other lanes drop, and does not hiss in the foreground

Write the gains you actually used. If you cannot listen, use conservative gains, mark the balance `unheard`, and leave the taste decision to the check skill.

Example stem list, with gains chosen for that session:

```text
# path	gain_db
stems/voice.wav	0
stems/sfx.wav	-3
stems/ambience.wav	-16
stems/music.wav	-12
```

```bash
bash scripts/chime-mix.sh out/mix.wav -14 stems/mix.tsv
```

The `-14` is a starting integrated target for ordinary web playback, in LUFS. If the user or the delivery spec names another target, use that. True peak should land at or below about -1.5 dBTP when the loudness pass runs. Copy the measured result from the tool output. Do not write the target down as if it were the measurement.

Clips shorter than 3 seconds are peak-limited by the script instead of being forced to an integrated target. Say that in the notes.

## Ducking

Prefer a few manual dips where speech or a key effect needs room. A sidechain that moves on every syllable causes duck-pump.

If you use `sidechaincompress`, keep the reduction small, then listen or ask the user whether the music pumps. If it pumps, undo it and use manual dips.

Manual dip example, with times taken from this session:

```bash
ffmpeg -y -i stems/music.wav -af "volume=enable='between(t,2.0,4.5)':volume=0.4" stems/music-dipped.wav
```

## Mux

```bash
bash scripts/chime-mux.sh "/path/to/video.mp4" out/mix.wav out/picture.mp4
```

The script copies the video stream and fits the audio to the picture duration. If it exits with code 2, the copy failed. Re-encode only then, and record the codec you used:

```bash
ffmpeg -y -i "/path/to/video.mp4" -i out/mix.wav -map 0:v:0 -map 1:a:0 -c:v libx264 -crf 18 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart out/picture.mp4
```

## Stop

Stop when `out/mix.wav` and `out/picture.mp4` exist, the gains and the measured loudness are written down, and the source file is unchanged. Then open `chime-check`.
