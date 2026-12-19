---
name: chime
description: Arrange music and sound effects on a generated video, and unslop specific effects. Use when a video's audio sounds generic, stock, overproduced, mistimed, or obviously AI, and the task is to inspect, diagnose, plan, repair, remix, and check the soundtrack with local tools.
---

# chime

中文摘要：定位是配乐和音效的编排，加上具体效果的去廉价感。先检查视频和现有声音，再诊断哪些地方像 slop，然后决定保留、静音、修补、替换或重混。需要真实录音时可以检索开放许可的音效库，并记录来源和许可证。音效和音乐分开做，对上画面后再混音和复查。

## When to use this

Use this skill when the picture stays and the soundtrack needs to be arranged on purpose. Two jobs: arrange music and sound effects across the cut, and fix specific effects that sound cheap, wrong, or late. Typical requests: the music is wallpaper, every cut has the same whoosh, actions are silent, hits are late, or the whole mix is loud and flat.

If the user only wants a diagnosis, stop after `chime-plan` and hand over the notes.

## Order

Read and follow these skills in order. Open the next skill only when the current notes exist.

1. `skills/chime-inspect/SKILL.md` — facts about the file and the existing audio
2. `skills/chime-diagnose/SKILL.md` — what sounds like slop, and what the picture actually needs
3. `skills/chime-plan/SKILL.md` — keep, mute, repair, replace, or remix, plus the arrangement
4. `skills/chime-library/SKILL.md` — optional, search openly licensed libraries for planned replacements
5. `skills/chime-sfx/SKILL.md` — sound effects only
6. `skills/chime-music/SKILL.md` — music only
7. `skills/chime-sync/SKILL.md` — place events against picture
8. `skills/chime-mix/SKILL.md` — balance, loudness, mux
9. `skills/chime-check/SKILL.md` — technical gates and listening

Do not synthesize, mute, or remix before the plan is written.

## Session folder

Create a session folder. Do not modify the source file.

```text
<session>/
  source path recorded in notes/inspect.md
  inspect/          script output from chime-inspect
  notes/
    inspect.md
    diagnosis.md
    plan.md
    sources.md      every library file used, with source, license, attribution
    check.md
  library/          optional, chime-library candidates and downloads
  stems/
    voice.wav       only if a real voice stem exists
    ambience.wav
    sfx.wav
    music.wav
  out/
    mix.wav
    picture.mp4
    ab.wav
```

Copy the matching template from `templates/` when you start a notes file.

## Rules for every step

- Use `ffmpeg`, `ffprobe`, and the scripts in `scripts/`. The commands in each skill are the fallback if a script fails.
- Do not spend money or paid generation credits. A generation service is optional and stays off unless the user opts in for this job and it costs nothing. The fallback is synthesis, an openly licensed library sound, a user-supplied recording they may use, or silence.
- Openly licensed music and sound libraries may be searched and used through `chime-library`. Prefer CC0 and public domain; CC BY is allowed with attribution; do not use ND, and do not use NC unless the user confirms non-commercial use. Record source, license, and attribution in `notes/sources.md`.
- Do not invent measurements, listen notes, or cut times. Copy numbers from this session's tool output. Label a guess as a guess.
- If you cannot play audio or watch the picture, say so. Technical proxies can support a hypothesis. They do not finish the taste pass.
- Keep speech intelligible when speech is present. chime repairs effects and music; it does not bury dialogue to make room for a new bed.
- Silence is a valid result. A generated video does not need a score.

## Done

The job is done when `notes/check.md` records a pass, or records a blocked taste pass and the exact questions the user still needs to hear. The deliverable is `out/picture.mp4` plus the notes. Keep the original video.
