---
name: chime-inspect
description: Inspect a generated video and its existing audio before any sound edit. Use after chime, to collect duration, streams, loudness, silence, waveform, spectrogram, and candidate cuts without judging taste yet.
---

# chime-inspect

中文摘要：只收集事实。抽出音轨，记下时长、响度、静音段、波形和候选剪辑点。这一步不做审美判断。

## Goal

Produce a factual record of the file. Diagnosis comes later. Do not write "this sounds cheap" in the inspect notes.

## Run

```bash
bash scripts/chime-inspect.sh "/path/to/video.mp4" "/path/to/session"
```

The optional third argument is the scene-score threshold. The default `0.3` only proposes candidate cuts. It is not proof that a cut happened.

If the script cannot run, collect the same facts yourself:

```bash
ffprobe -v error -print_format json -show_format -show_streams "/path/to/video.mp4"
ffmpeg -y -i "/path/to/video.mp4" -vn -ac 2 -ar 48000 -c:a pcm_s16le inspect/audio.wav
ffmpeg -i inspect/audio.wav -af volumedetect -f null -
ffmpeg -i inspect/audio.wav -af ebur128=peak=true -f null -
ffmpeg -i inspect/audio.wav -af astats -f null -
ffmpeg -i inspect/audio.wav -af silencedetect=noise=-35dB:d=0.25 -f null -
ffmpeg -y -i inspect/audio.wav -filter_complex "showwavespic=s=1600x240:colors=white" inspect/waveform.png
ffmpeg -y -i inspect/audio.wav -lavfi "showspectrumpic=s=1600x512:legend=1" inspect/spectrogram.png
ffmpeg -i "/path/to/video.mp4" -filter:v "select='gt(scene,0.3)',showinfo" -an -f null -
```

The silence threshold `-35dB` and the minimum duration `0.25` are starting probes. If the log marks the whole file as silence, or marks nothing on a file that clearly has gaps, rerun with a threshold you record in the notes.

## What to write

Fill `notes/inspect.md` from `templates/inspect.md`.

Record, from this file's tool output:

- container duration, video codec, frame rate, audio codec, sample rate, channel count
- whether an audio stream exists
- integrated loudness, loudness range, and true peak, with the units the tool printed
- sample peak and mean volume from `volumedetect` or `astats`
- silence intervals
- candidate cut times
- paths of `waveform.png` and `spectrogram.png`

If there is no audio stream, say that. The inspect script writes silence so later steps have a bed. Missing audio is an empty soundtrack, not a clean one.

If there is no video stream, say that picture timing cannot be checked.

## Look, do not conclude

Open the waveform and the spectrogram if you can view images. Note visible facts only: a flat band from start to end, a repeating block, a burst on many cuts, long empty regions. Write those as observations. The names of slop patterns belong in the diagnosis.

Watch the picture if you can. If you cannot, extract frames and say that the watch pass is incomplete:

```bash
ffmpeg -y -ss 0 -i "/path/to/video.mp4" -frames:v 1 inspect/frame-000.png
```

Pull more frames at candidate cuts and at visible actions. Do not treat a scene score as a watched cut.

## Speech and stems

If you hear or see speech, mark speech-likely regions. `silencedetect` is a rough gate, not a transcript. A local recognizer is optional. Do not claim word times unless that tool actually ran.

Do not split voice, music, and effects unless a real stem or a separator the user already has produced those files. A single mixed track stays one track until the plan says otherwise.

## Stop

Stop when `notes/inspect.md` contains the facts above and the inspect files exist. Then open `chime-diagnose`.
