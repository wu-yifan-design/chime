---
name: chime-library
description: Search open-source and openly licensed sound-effect and music libraries for a planned chime replacement, check each license, and record source, license, and attribution. Use after chime-plan when a replace or new cue needs a real recorded sound, before chime-sfx or chime-music builds that stem.
---

# chime-library

中文摘要：为计划里要替换或新增的声音，检索开放许可的音效库和音乐库（默认走 Openverse 的公开接口，不需要密钥，不花钱）。逐条判断许可证：优先 CC0 / 公有领域；CC BY 可以用但必须署名；NC 禁止商用；ND 不允许剪辑混音。下载后把来源、许可证、署名写进 `notes/sources.md`。库里的声音也要去掉廉价感：剪短、对上画面、不要原样整段铺进去。

## When to use this

Use this skill when the plan marks a source as `open-library`, or when local synthesis is too crude for a specific planned sound (a real door, a real kettle, a real footstep on wood) and the user has not forbidden outside material.

Skip it when every planned source is `original`, `local-synth`, `user-recording`, or `silence`.

## Rules

- Free and openly licensed only. Do not buy packs, do not start a paid trial, do not spend generation credits.
- Search results are candidates, not cleared sounds. The license in an index can be stale. Open the landing page and confirm the license before the file goes into a delivered video. If you cannot confirm it, write `license: unconfirmed` and do not deliver that file.
- Record every downloaded file in `notes/sources.md`: file, title, creator, license and version, license class, whether attribution is required, landing URL, what it was used for, and a hash.
- A library sound is raw material. Trim it to the gesture, place its attack on the picture event, match the space, and vary repeats. Dropping in a full library clip with its own tail and room is how stock sound gets back in.
- Do not use a library whoosh to replace a library whoosh. If the plan mutes a whoosh, the replacement is usually silence.
- Respect the library. Send a descriptive User-Agent, keep requests few, and do not crawl.

## Licenses

| License | Class | Use in chime |
| --- | --- | --- |
| CC0, Public Domain Mark (PDM) | public-domain | Preferred. No attribution required, but still record the source. |
| CC BY (any version) | attribution | Allowed. Write the credit line into `notes/sources.md` and give it to the user for the video description or credits. |
| CC BY-SA | share-alike | Only if the user agrees. Adaptations may have to be shared under the same license, which can affect the video. |
| CC BY-ND | no-derivatives | Do not use in a mix. Trimming, fading, and mixing are edits. |
| CC BY-NC, CC BY-NC-SA, CC BY-NC-ND | non-commercial | Not for commercial or monetized videos. Only if the user confirms the use is non-commercial, and never for ND. |
| Unknown, custom, "free download", unclear pack terms | unknown | Do not use until the license is confirmed. |

Default search is limited to licenses that allow commercial use (`license_type=commercial`), which still includes CC BY.

## Search

```bash
python3 scripts/chime-library.py search "kettle set down on stove" --out library/s2
```

Useful options:

- `--license cc0,pdm` — only public-domain results
- `--license cc0,by` — public domain plus attribution
- `--source freesound` — limit to one provider
- `--include-all` — show every license, for review only; do not fetch from this list without checking
- `--limit 20`

The script writes `library/<id>/candidates.json` and `candidates.md`. Each row has title, creator, license, license class, duration, source, landing page, and the Openverse id.

Check the classifier on any license string:

```bash
python3 scripts/chime-library.py classify cc0 by by-sa by-nc-nd
```

Other sources, if Openverse is down or returns nothing useful: search Wikimedia Commons audio by hand and read the license on the file page. The Freesound API needs a registered key; do not create one unless the user asks.

## Choose

For each planned sound, pick at most a few candidates and judge them:

1. Does it match the visible cause and material (metal on metal, wood floor, ceramic)?
2. Is it one gesture, or a long recording that needs cutting?
3. Is the space close to the shot size?
4. Is the license usable, and confirmed on the landing page?

Write the choice and the reason into the plan line or `notes/sources.md`. If nothing fits, fall back to local synthesis, a user recording, or silence, and say so.

## Download and record

```bash
python3 scripts/chime-library.py fetch <openverse-id> --candidates library/s2 --dest library/files --sources notes/sources.md --used-for "s2 kettle contact"
```

The fetch step refuses licenses that are not usable by default. `--allow-sa` and `--allow-nc` exist only for when the user has agreed; `by-nc-nd` is always refused.

It saves the original download, converts a 48 kHz stereo WAV next to it, writes `<id>.source.json`, and appends a row to `notes/sources.md`. For CC BY it prints the credit line.

Openverse file links are often previews (for Freesound, an mp3 preview). Listen or inspect before relying on one; if the quality is too low, look for the original on the landing page under the same license, or choose another candidate.

## Prepare for the stem

Trim to the gesture and remove leading silence so the start time means something:

```bash
ffmpeg -y -i library/files/<id>.wav -af "silenceremove=start_periods=1:start_threshold=-45dB,atrim=0:0.6,afade=t=out:st=0.45:d=0.15" stems/sfx-parts/<id>-trim.wav
```

Set thresholds and times from this file, not from the example. Then hand the part to `chime-sfx` or `chime-music` for placement.

## Stop

Stop when each `open-library` plan line has a chosen file with a confirmed, usable license recorded in `notes/sources.md`, or a written fallback. Then continue with `chime-sfx`.
