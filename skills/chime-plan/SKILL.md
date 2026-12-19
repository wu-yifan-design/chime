---
name: chime-plan
description: Decide what to keep, mute, repair, replace, or remix in a video's sound effects and music. Use after chime-diagnose, and before any new audio is made or any region is muted.
---

# chime-plan

中文摘要：针对每条诊断，决定保留、静音、修补、替换或重混，并写出配乐和音效的编排。音效和音乐分开写。计划写完之前不要改声音。

## Goal

Write `notes/plan.md` from `templates/plan.md`. Every diagnosis id gets one decision. Every picture need gets a line, even when the decision is to add nothing.

## Decisions

Use only these words:

- `keep` — already specific, in time, and in the right space
- `mute` — remove it; silence or the remaining track is the repair
- `repair` — keep the same material, then trim, fade, offset, shorten, filter, or change level
- `replace` — remove it and put a new sound or cue in its place
- `remix` — keep some elements and change arrangement, level, entrance, or exit

`mute` is a successful decision. Do not replace a muted bed just to avoid silence.

## Lanes stay separate

Write the music decisions first, then ambience, then sound effects, then voice.

Voice decisions are usually `keep` or `repair`. Do not replace speech unless the user asked for that. If voice and music are glued together on one track, say so in the plan. The fallback is:

- if there is no speech, mute or replace the mixed bed as a whole
- if there is speech, do not mute the whole track
- separate stems only with a tool the user already has, or after the user agrees to a local separator
- if separation is unavailable, repair what can be repaired by time and level, and write down what remains stuck together

## How to choose

Prefer the smallest change that removes the slop.

- wallpaper-bed, trailer-swell, library-whoosh, tail-clutter: start with `mute` or `repair` by shortening. Replace only if the picture still needs a cue.
- diegetic-hole: `replace` with one sound for that cause, or `keep` the hole if the shot is stronger silent. Write which one.
- late-hit: `repair` by moving the existing sound if the sound itself is usable; otherwise `replace`.
- emotion-mismatch: `mute` or `replace`. A level change will not fix the wrong gesture.
- overcooked-master: `repair` in the mix if the content is worth keeping; `remix` if the balance between lanes is the problem.
- speech under a loud bed: `repair` or `remix` the music and effects. Do not solve it by crushing the voice.

## Plan lines

Each line needs:

- diagnosis id, or `need-…` for a picture need that had no finding
- lane
- time range
- decision
- action, concrete enough to execute: "mute 0 to end", "one contact sound, peak on the set-down frame", "two-note motif only under the last shot"
- source: `original`, `local-synth`, `open-library`, `user-recording`, `silence`, or `optional-generation`

`optional-generation` is allowed only when the user opted in for this job and it costs nothing. `open-library` means `chime-library` will search openly licensed libraries and record the source and license.

## Arrangement

After the per-finding decisions, write the arrangement for the whole cut in `notes/plan.md`:

- music: where it enters, where it leaves, which shots stay without music, and how it behaves under speech
- sound effects: which picture events get a sound, which stay silent, and how dense effects may be
- accents: any designed accent, named with its frame; no accent by default on plain cuts
- balance: which lane leads in each section

For each specific effect the diagnosis named, the plan line says what changes about that effect: remove, shorten, move, soften, vary, or replace, and with what.

## Timing intent

For every replace or repair that has a picture cause, write the sync intent now: which frame the sound belongs to, and whether the sound may lead the picture. The sync skill will place it. Do not leave "put a whoosh somewhere in the middle".

## User constraints

If the user asked to keep the original music, mark that music `keep` or `repair`, and limit replacement to effects and mix. If the user asked for no music, the music decision is `mute` or `silence`, and the music skill writes a silent stem.

## Stop

Stop when the plan can be executed without a new taste decision. If any line uses `open-library`, open `chime-library` next; otherwise open `chime-sfx`. If the user asked for diagnosis only, stop here and deliver `notes/diagnosis.md` and `notes/plan.md`.
