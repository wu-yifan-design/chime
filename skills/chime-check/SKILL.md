---
name: chime-check
description: Check an unslopped video soundtrack against the chime diagnosis and plan. Use after chime-mix, to verify sync, loudness, clipping, lane decisions, and a before/after listen, and to send failures back to the right skill.
---

# chime-check

中文摘要：先做技术检查，再对照诊断做听感检查。前后对比要先把响度匹配，避免只是因为更响就觉得更好。听不了就标明未完成，不要编造听感。

## Goal

Write `notes/check.md` from `templates/check.md`. The result is `pass`, `fail`, or `blocked`.

## Technical gates

Run these on the output and record the tool lines:

```bash
ffprobe -v error -show_entries format=duration -show_streams out/picture.mp4
ffmpeg -i out/mix.wav -af ebur128=peak=true -f null -
ffmpeg -i out/mix.wav -af volumedetect -f null -
ffmpeg -i out/mix.wav -af astats -f null -
```

Fail and return to `chime-mix` if:

- the output has no audio stream
- audio and picture durations differ by more than one frame
- true peak or sample peak is at or above full scale
- the measured loudness misses the agreed target by a wide margin and no reason was recorded

Fail and return to `chime-sync` if a planned contact is visibly off its frame.

The source file must still be the original. Fail if it was overwritten.

## Diagnosis gates

Read `notes/diagnosis.md` and `notes/plan.md`. For each finding, the check note says whether the plan was carried out: kept, muted, repaired, replaced, or remixed.

Fail and return to the skill that owns the miss:

- a muted whoosh or bed is still present → `chime-sfx` or `chime-music`
- a planned contact sound is missing → `chime-sfx`
- music still runs as wallpaper after a mute or shorten decision → `chime-music`
- speech is harder to follow than in the source → `chime-mix`
- a new sound is as repetitive as the old one → `chime-sfx` or `chime-music`
- a library file used without a row in `notes/sources.md`, or with an NC, ND, or unknown license → `chime-library`

A finding can pass because the plan kept it and the check agrees it was worth keeping. Write that reason.

## Before and after

Match loudness before comparing, so the louder file does not win:

```bash
bash scripts/chime-ab.sh "/path/to/source.mp4" out/picture.mp4 out/ab.wav
```

The comparison file plays the source, a short gap, then the new mix. The script's comparison loudness is only for this listen. It is not the delivery master.

Listen for:

- the named slop is gone or intentionally kept
- actions that needed a sound have one, or are intentionally silent
- hits land with the picture
- music, if any, has an entrance and an exit that belong to the cut
- the new track does not introduce a new loop, a new stamp, or a new trailer habit

## If you cannot listen

Mark the taste pass `blocked`. Deliver the technical results, the A/B file, and a short list of moments the user should hear. Do not mark the job `pass` on technical gates alone when the task was to unslop the sound.

## Stop

- `pass` — technical gates and the listen pass both hold
- `fail` — name the skill to reopen, fix that, and run this check again
- `blocked` — technical gates hold, and the user still needs to hear the result

For a full before/after evaluation across several clips, including blind listening and PASS/FAIL/UNKNOWN rows, use `examples/listening-test.md`.

Hand back `out/picture.mp4`, `out/ab.wav`, and the notes.
