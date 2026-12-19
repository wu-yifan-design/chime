---
name: chime-sfx
description: Build or repair sound effects for a generated video after a chime plan exists. Use when effects must be kept, muted, replaced, or synthesized locally, separately from the music lane.
---

# chime-sfx

中文摘要：只处理音效，按编排放置，并逐个去掉具体效果的廉价感。按计划保留、静音、修补或替换。来源可以是本地合成、`chime-library` 找到的开放许可音效，或使用者提供且有权使用的录音。不要做音乐。

## Goal

Produce `stems/sfx.wav` and, when the plan uses one, `stems/ambience.wav`. Both files match the picture duration. If the plan adds no effects, write a silent `sfx.wav` of that duration and say so.

Read [recipes.md](recipes.md) for the local gestures and the ffmpeg commands.

## Rules

- One sound for one visible cause, unless the plan asks for a designed accent.
- Do not add a whoosh to a cut unless the plan names that cut and the picture is a move or a designed transition.
- Change repeated footsteps and clicks. Use a different seed, a small pitch change, or a small level change. Do not stamp one file down the timeline.
- Match space to shot size. A close action can be drier and nearer. A wide exterior should not sound like a small booth. Local gestures are crude; level, filtering, and a short room tail are the tools you have.
- Do not use music notes as sound effects.
- Library sounds come only through `chime-library`, with source and license recorded in `notes/sources.md`. Trim and shape them like any other gesture.

## Sources, in order

1. The original effect, if the plan says `keep` or `repair` and the sound can be isolated by time. On a mixed track, a time region is not a clean stem. Say that in the notes.
2. A recording the user supplies and confirms they may use.
3. An openly licensed library sound chosen by `chime-library`, trimmed to the gesture.
4. Local synthesis from `scripts/chime-synth.sh` or the commands in `recipes.md`.
5. Silence.
6. Optional generation, only if the user opted in and it costs nothing. If that path fails or is declined, return to local synthesis or silence.

## Build

1. Make a silent bed of the picture duration:

```bash
bash scripts/chime-synth.sh silence stems/sfx.wav "$(cat inspect/duration.txt)"
```

2. For each planned effect, synthesize or trim the source into `stems/sfx-parts/`.
3. Write `stems/sfx-cues.tsv` with the intended start time. The sync skill may move these times. Put the current best time here so the file is audible.
4. Place the parts:

```bash
bash scripts/chime-place.sh "$(cat inspect/duration.txt)" stems/sfx-cues.tsv stems/sfx.wav
```

5. If the plan keeps ambience, build `stems/ambience.wav` for the full duration. Change the ambience when the visible space changes. A single room tone under every shot is a finding, not a default.

## Repair

Repair means the original material stays. Typical repairs:

- trim a tail that covers the next shot
- fade a whoosh out
- high-pass a muddy effect
- lower a stamp that repeats
- leave a hole where the plan says mute

Write the ffmpeg command you actually ran into the session notes.

## Optional tools

If `sox` is already installed, it may shape a gesture. If it is missing, stay with ffmpeg.

A generative effect model is optional. It is not the default, and it is not required for a pass.

## Stop

Stop when the effect and ambience stems exist, each planned effect id is accounted for, and no music has been written into these files. Then open `chime-music`.
