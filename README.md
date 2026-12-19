# chime

## 中文概览

chime 是一套给 agent 用的 skill，定位是两件事：一是**配乐和音效的编排**，决定音乐什么时候进、什么时候停、哪里留白，音效放在哪个动作上、放多密、各声部怎么平衡；二是**具体效果的去廉价感（unslop）**，处理某一个具体的声音，比如某一切换上的 whoosh、某一记晚到的撞击、某一段循环痕迹明显的铺底。

生成视频的声音经常有同一种问题：从头铺到尾的配乐、每个剪辑点都来一下的 whoosh、该响的动作没有声音、撞击比画面晚、整条音轨又响又平。chime 把这种声音叫做 slop。目标是让声音变得有意图：该留的留下，该静音的静音，该修的修，该换的换，并且对上画面。

这套 skill 给两类人用：

- 手里有生成视频、觉得声音廉价或对不上画面的人。
- 要替这些人改声音的 agent。

默认只用本机工具：`ffmpeg`、`ffprobe`，以及解析测量结果和检索开放音效库用的 `python3`。不要求付费 API，也不花生成额度。生成式音频服务如果要用，必须由使用者在这一次任务里明确同意，并且不产生费用；不同意就走本地合成、开放许可的音效库、使用者自己提供且有权使用的录音，或者静音。

仓库里不附带音乐，也不附带音效库。需要真实录音时，由 `chime-library` 检索开放许可的库，并记录来源、许可证和署名。

前后对比怎么实测，见 [examples/listening-test.md](examples/listening-test.md)。

### 怎么跑

1. 把视频路径交给 agent，并说明要按 chime 处理声音。
2. agent 先读 [`skills/chime/SKILL.md`](skills/chime/SKILL.md)，再按顺序打开后面的 skill。
3. 工作目录放在仓库外，例如 `sessions/my-clip/`。原始视频不要覆盖。
4. 先检查、再诊断、再决定，然后才做音效、音乐、对画面、混音和复查。

只想先看问题、还不想改文件时，做到 `chime-plan` 就可以停。

诊断和前后决定的写法见 [`examples/checklist.md`](examples/checklist.md) 和 [`examples/worked-example.md`](examples/worked-example.md)。示例里的时间和听感都标明是示例笔记，不是从某条真实视频测出来的。

本机脚本自检：

```bash
make check
```

## What chime is

chime is a skill suite for two jobs on a generated video: arranging the music and the sound effects, and unslopping specific effects.

Arrangement means deciding where music enters and leaves, where the track stays quiet, which picture events get a sound, how dense the effects are, and how the lanes balance. Unslopping a specific effect means fixing one named sound: a whoosh on one cut, a late hit, a repeated stamp, a bed with an audible loop.

"Unslop" here means finding sound that is cheap, repetitive, overproduced, poorly timed, or obviously stock, then keeping, muting, repairing, replacing, or remixing it so the audio follows the picture.

The skills are the product. The shell scripts only repeat the ffmpeg steps the skills already describe.

## Who it is for

Use chime when the picture is already chosen and the soundtrack is the problem: a generated clip, a batch of generated shots, or a cut whose music and effects were filled in automatically.

chime does not generate the picture, and it does not replace a full dialogue edit. If speech is present, the mix has to keep that speech intelligible. The job is still the effects and the music.

## How an agent should use the skills

Start with `skills/chime/SKILL.md`. Do not jump to synthesis.

| Order | Skill | What it produces |
| --- | --- | --- |
| 1 | `chime` | Session folder, scope, and the order of work |
| 2 | `chime-inspect` | Probe facts, extracted audio, waveform, cut candidates |
| 3 | `chime-diagnose` | Named slop, tied to times and picture events |
| 4 | `chime-plan` | Keep, mute, repair, replace, or remix, per lane |
| 5 | `chime-library` | Optional: openly licensed candidates for planned replacements, with license class and a source record |
| 6 | `chime-sfx` | Effect stems, or an explicit decision to add none |
| 7 | `chime-music` | Music stem, a repaired bed, or silence |
| 8 | `chime-sync` | Cues placed against picture, with offsets checked |
| 9 | `chime-mix` | Balanced mix, loudness, and a new video with the picture copied |
| 10 | `chime-check` | Technical gates and a listening pass against the diagnosis |

Sound effects and music stay on separate lanes until the mix. Timing against picture is its own step, because both lanes can be well made and still land late.

If a check fails, go back to the skill named in the failure. Do not paper over a sync miss with more music.

## Local tools and optional extras

Required:

- `ffmpeg`
- `ffprobe`
- `python3`

Optional, and never required:

- `sox`, if it is already installed, for shaping a gesture
- `rubberband`, if this ffmpeg build has it, for changing duration without changing pitch
- a local speech or stem separator the user already has
- a generative audio API, only after the user opts in for this job and only if it costs nothing
- network access to Openverse, used by `chime-library`; without it, search a library by hand or skip it

If an optional tool is missing, use the fallback written in the skill. Do not install a paid service to finish the job.

## Rights

Searching and using openly licensed sound-effect and music libraries is allowed. Record the source, the license, and any required attribution for every downloaded file in `notes/sources.md`. Do not treat a random "free" pack as cleared, and do not spend money or paid generation credits.

| License | Rule |
| --- | --- |
| CC0, Public Domain Mark | Preferred. Record the source anyway. |
| CC BY | Allowed if the attribution is recorded and delivered with the video. |
| CC BY-SA | Only with the user's agreement, because share-alike can affect the video. |
| CC BY-ND | Do not use in a mix; edits are derivatives. |
| CC BY-NC, BY-NC-SA, BY-NC-ND | No commercial use. Only if the user confirms non-commercial use, and never ND. |
| Unknown or custom | Do not use until confirmed. |

Allowed sources:

- the original audio, when the plan says to keep or repair it
- gestures synthesized locally by the scripts in this repo
- openly licensed library sounds and music found by `chime-library`, with the record above
- a recording the user supplies and confirms they may use in this video
- silence

## Layout

```text
skills/                 one folder per skill, each with SKILL.md
scripts/                ffmpeg helpers used by the skills
templates/              blank session notes
examples/               checklist, a labeled worked example, and the before/after listening test plan
```

Session output does not belong in git. Write it beside the source video, or under a local `sessions/` folder, which is ignored.
