---
name: chime-diagnose
description: Diagnose slop in a generated video's sound effects and music. Use after chime-inspect, to name cheap, repetitive, mistimed, or stock audio and to list what the picture actually needs, before any keep-or-replace decision.
---

# chime-diagnose

中文摘要：对照画面听现有声音，给 slop 起名字，并列出画面真正需要的声音。这一步只诊断，还不决定替换方案。

## Goal

Write `notes/diagnosis.md` from `templates/diagnosis.md`. Each finding needs a time range, a lane, a pattern name, and the picture event it relates to.

Use the pattern names in [patterns.md](patterns.md). If nothing in that list fits, describe the problem in plain words and do not force a label.

## Listen in this order

1. Play the whole video once with sound. Do not stop to fix anything.
2. Play it again and mark times: music entrances, repeated gestures, hits, silences, speech.
3. Listen to `inspect/audio.wav` alone. Note beds, loops, and anything that has no picture cause.
4. Watch the picture muted, or step through frames. List actions that should make a sound: feet, hands, objects, doors, weather, machines, UI, impacts.
5. Compare the two lists. A sound with no picture cause, and a picture cause with no sound, are both findings.

If you cannot play audio, say `listen: blocked` at the top of the notes. You may still write hypotheses from the waveform, the spectrogram, silence intervals, and frames. Mark every such finding `hypothesis`. Ask the user to confirm the listen pass. Do not write "I heard" unless audio was actually played, by you or by the user in this session.

## Lanes

Keep these separate, even when the file has only one mixed track:

- `voice` — speech, if any
- `music` — score, bed, song, sting
- `sfx` — effects tied to an action or a designed accent
- `ambience` — room, air, weather, crowd, machine bed

On a mixed track, assign a finding to the lane it seems to belong to, and mark `source: mixed`. Do not invent separated stems.

## What to record

For each finding:

- id, such as `m1` or `s2`
- time in and time out, copied from the player, the silence log, or a frame time you computed
- lane
- pattern name
- picture event, or `no picture cause`
- evidence: listened, user-confirmed, or hypothesis from a named proxy
- why it reads as slop, in one or two sentences

Then write a short needs list: the sounds and the musical role the picture asks for. Include "no music" when that is what the shot wants.

## Proxies

Use these only as support:

- loudness that stays high and flat for the whole file can support a wallpaper or overcooked-master hypothesis
- a burst at many candidate cuts can support a whoosh-on-every-cut hypothesis
- no level change near a visible contact can support a diegetic-hole hypothesis
- a repeating block in the waveform can support a loop-tell hypothesis

A proxy is not a listen. Write the proxy you used.

## Example shape

`examples/worked-example.md` shows the note shape. Its times and listen notes are labeled example notes. Do not copy them into a real session.

## Stop

Stop when every marked problem and every picture need is written down, including problems you are unsure about. Do not choose keep, mute, repair, replace, or remix yet. Then open `chime-plan`.
