---
name: chime-music
description: Repair or replace music on a generated video after a chime plan exists. Use when a score or bed must be kept, muted, shortened, remixed, or rebuilt locally, separately from sound effects.
---

# chime-music

中文摘要：只处理音乐，重点是编排：在哪里进、在哪里停、哪里留白。能静音就不要硬配一段新的铺底。需要音乐时，用很短的本地动机、`chime-library` 找到的开放许可音乐，或使用者有权使用的录音。音效不在这一步做。

## Goal

Produce `stems/music.wav` for the full picture duration. Silence is a valid music stem.

## Rules

- Do not lay a new bed from the first frame to the last unless the plan explicitly keeps or rebuilds that shape.
- Enter late and leave early when the picture does not need music underneath.
- One idea is enough: a short motif, a single held tone, or silence. A full arrangement is how wallpaper gets rebuilt.
- Do not punctuate every cut.
- If footsteps, cuts, or UI ticks already carry the rhythm, do not add a second grid on top.
- Music from an openly licensed library is allowed through `chime-library`, with source and license recorded. Arrange it: cut it to the planned entrance and exit, and do not lay a full track under the whole video.
- Do not put sound effects in the music stem.

## Sources, in order

1. The original music, if the plan says `keep`, `repair`, or `remix` and the music can be separated from voice. On a mixed track, say what you could not separate.
2. A recording the user supplies and confirms they may use.
3. Openly licensed music chosen by `chime-library`, arranged to the plan.
4. A local motif or tone from `scripts/chime-synth.sh`.
5. Silence.
6. Optional generation, only if the user opted in and it costs nothing. If the user declines, or the service is unavailable, use a local motif or silence.

## Silence

```bash
bash scripts/chime-synth.sh silence stems/music.wav "$(cat inspect/duration.txt)"
```

Use this when the plan mutes the bed and asks for no replacement.

## Local motif

A motif is a few notes and rests. Frequency `0` is a rest.

```bash
bash scripts/chime-synth.sh motif stems/music-parts/motif.wav 220:0.30 0:0.12 277:0.30 330:0.55
```

Choose intervals that stay small. A fifth or a minor third is enough. Avoid stacking a preset chord under every shot.

Place the motif with the sync skill, the same way effects are placed. Until then, a temporary placement is fine:

```bash
bash scripts/chime-place.sh "$(cat inspect/duration.txt)" stems/music-cues.tsv stems/music.wav
```

Fade the entrance and the exit. A hard start on frame 1 is usually the old problem again.

```bash
ffmpeg -y -i stems/music.wav -af "afade=t=in:d=0.15,afade=t=out:st=10.5:d=0.8" stems/music-faded.wav
```

Set the fade times from the plan, not from this example command.

## Repair the original bed

When the plan says `repair` or `remix`, typical moves are:

- cut the bed out of a shot that should be dry
- fade in after the opening, and fade out before the end
- lower the bed under speech
- shorten a sting so it ends with the reveal
- high-pass or low-pass a harsh bed

```bash
ffmpeg -y -i inspect/audio.wav -af "afade=t=in:st=1.2:d=0.4,afade=t=out:st=8.0:d=0.6,volume=-8dB" stems/music.wav
```

That command is only honest when the original track is music, or when the plan accepts that voice and effects in the same file will be faded too. If speech is in the same file, do not fade the whole mix and call it a music repair.

## Tempo

If cuts are irregular, do not force a drum grid. If the picture has a clear repeating action, the motif may follow that spacing. Write the spacing you used. Do not invent a BPM from a file you did not measure.

`rubberband` can change duration without changing pitch when this ffmpeg build has it. If it is missing, `atempo` changes duration and keeps pitch within its range. Do not time-stretch a bed just to fill the runtime.

## Stop

Stop when `stems/music.wav` exists, matches the plan, and contains no new sound effects. Then open `chime-sync`.
