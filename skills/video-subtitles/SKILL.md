---
name: video-subtitles
description: Burn Chinese/English subtitles into video with ffmpeg drawtext — timed overlays, CJK fonts on Windows, multi-timestamp renders.
category: media
---

# Video Subtitles

Burn Chinese/English subtitles into video files with ffmpeg drawtext filter. Timed text overlays positioned anywhere on the frame.

## Triggers

- "add subtitles", "burn subtitles", "加字幕", "剪辑加上字幕"
- "put text at X seconds", "overlay text at specific time"
- Any request for hardcoded on-screen captions at specific timestamps

## Workflow

### 1. Gather requirements

Ask or extract:
- Video path
- Subtitle text per timestamp
- Position (default: top-right `x=w-tw-20:y=18`)
- Duration per subtitle (or use next subtitle's start as end)

### 2. Find a CJK font (Windows)

```bash
ls "C:\Windows\Fonts" | grep -i -E "yahei|simhei|simsun|kaiu|ming|hei"
```

Best choices: `simhei.ttf` (SimHei, good coverage), `msyh.ttc` (Microsoft YaHei).

### 3. Test with a short clip first

```bash
ffmpeg -y -ss 8 -t 5 -i "input.mp4" \
  -vf "drawtext=fontfile='C\:/Windows/Fonts/simhei.ttf':text='测试 Test':fontsize=36:fontcolor=white:box=1:boxcolor=black@0.6:boxborderw=10:x=w-tw-20:y=20" \
  "test_out.mp4" -loglevel error
```

Verify the text renders and positioning is correct before full render.

### 4. Full render with multiple overlays

Chain drawtext filters with commas. Each gets an `enable='between(t,start,end)'`:

```bash
ffmpeg -y -i "input.mp4" -vf "
drawtext=fontfile='C\:/Windows/Fonts/simhei.ttf':text='第一条字幕':fontsize=30:fontcolor=white:box=1:boxcolor=black@0.55:boxborderw=8:x=w-tw-20:y=18:enable='between(t,10,25)',
drawtext=fontfile='C\:/Windows/Fonts/simhei.ttf':text='第二条字幕':fontsize=30:fontcolor=white:box=1:boxcolor=black@0.55:boxborderw=8:x=w-tw-20:y=18:enable='between(t,25,30)'
" "output.mp4" -loglevel error
```

### 5. Verify

Spot-check by extracting frames at subtitle midpoints:

```bash
ffmpeg -y -ss 12 -i "output.mp4" -vframes 1 "verify.jpg" -loglevel error
tesseract verify.jpg stdout --tessdata-dir C:/Users/china/tessdata -l chi_sim+eng
```

## Drawtext parameters

| Param | Example | Notes |
|-------|---------|-------|
| `fontfile` | `C\:/Windows/Fonts/simhei.ttf` | Forward slashes, colon escaped |
| `text` | `'字幕内容'` | Single-quoted, Chinese OK |
| `fontsize` | `32` | 30-36 good for 1080p |
| `fontcolor` | `white` | Named or `#FFFFFF` |
| `box` | `1` | Background box behind text |
| `boxcolor` | `black@0.55` | Black with 55% opacity |
| `boxborderw` | `8` | Padding around text |
| `x` | `w-tw-20` | Right-aligned, 20px margin |
| `y` | `18` | 18px from top |
| `enable` | `'between(t,10,25)'` | Show from 10s to 25s |

## Position presets

| Location | x | y |
|----------|---|---|
| Top-right | `w-tw-20` | `18` |
| Top-left | `20` | `18` |
| Bottom-right | `w-tw-20` | `h-th-20` |
| Bottom-center | `(w-tw)/2` | `h-th-40` |
| Center | `(w-tw)/2` | `(h-th)/2` |

## Pitfalls

- **Font path on Windows**: Use forward slashes with colon escaped: `C\:/Windows/Fonts/xxx.ttf`. Backslashes may fail in MSYS bash.
- **Long renders**: Adding drawtext re-encodes the video. For 5-minute 1080p, expect ~1-3 minutes.
- **Single quotes in MSYS**: Wrap the entire `-vf` argument in double quotes, drawtext parameters in single quotes.
- **Missing font**: If SimHei is missing, install it or use any available CJK font. Check `ls "C:\Windows\Fonts" | grep -i hei`.
- **OCR verification**: On Windows, Tesseract needs `--tessdata-dir` pointing to the directory containing both `chi_sim.traineddata` and `eng.traineddata`.
