---
name: chime-sync
description: Place sound effects and music against picture after the chime stems exist. Use when hits, footsteps, cuts, and musical entrances must be timed to frames, including pre-laps and repeated actions.
---

# chime-sync

中文摘要：把音效和音乐对上画面。接触声对准接触的那一帧，重复动作不要机械地同一落点。候选剪辑点必须回到画面上确认。

## Goal

Update the cue lists and rewrite `stems/sfx.wav`, `stems/music.wav`, and `stems/ambience.wav` so planned events land on the picture. Write the final times into `notes/plan.md` or a short `notes/sync.md`.

## Frame time

Read the frame rate from `inspect/fps.txt`. It may be a fraction such as `24/1` or `24000/1001`.

```bash
python3 - <<'PY'
from fractions import Fraction
fps = Fraction(open("inspect/fps.txt").read().strip())
frame = 78
print(float(frame / fps))
PY
```

Use the frame you confirmed on the picture. A candidate time from `inspect/scene-candidates.txt` is only a place to look.

Extract the frame before you lock a hit:

```bash
ffmpeg -y -ss 3.25 -i "/path/to/video.mp4" -frames:v 1 inspect/hit-3.25.png
```

If you cannot view frames or video, mark sync `blocked` and ask the user to confirm the contact frames. Do not claim a hit is on the frame.

## Conventions

These are starting conventions, not measurements:

- A contact sound belongs on the frame of contact. Align the attack of the gesture with that frame. The local thump, step, and click recipes start at the attack.
- A whoosh may lead a camera move. It should not lead a hard cut into a quiet shot.
- Ambience may start a few frames before a new space on a soft transition. It should not leak early if the cut is a surprise.
- Music may enter after the picture has established the shot. It does not have to start on frame 1.

One frame at 24 fps is about 42 ms. If a contact is off by several frames, move it. Do not hide the miss under a louder mix.

## Repeated actions

For footsteps or repeated taps, spot each visible contact. Do not copy one interval across the shot unless the picture itself is that regular. Change seed or level on each repeat, as the effect skill requires.

## Build the cue list

Tab-separated, start time in seconds, path, optional gain in dB:

```text
# start_seconds	path	gain_db
3.250	stems/sfx-parts/thump.wav	-4
```

Then place again:

```bash
bash scripts/chime-place.sh "$(cat inspect/duration.txt)" stems/sfx-cues.tsv stems/sfx.wav
bash scripts/chime-place.sh "$(cat inspect/duration.txt)" stems/music-cues.tsv stems/music.wav
```

If music is a continuous repaired bed rather than cues, trim or pad it to the picture duration:

```bash
ffmpeg -y -i stems/music.wav -af "apad,atrim=0:$(cat inspect/duration.txt),asetpts=PTS-STARTPTS" stems/music-fit.wav
```

## Check the placement

Make a temporary mux and watch the hit points, or ask the user to watch them:

```bash
bash scripts/chime-mux.sh "/path/to/video.mp4" stems/sfx.wav /tmp/chime-sfx-check.mp4
```

Watching effects without the old bed is useful. It is not the final mix.

If a hit is late or early, change the cue time and place again. Do not fix sync in the loudness step.

## Stop

Stop when every planned picture-locked event has a confirmed time, or a blocked note naming the frames the user must confirm. Then open `chime-mix`.
