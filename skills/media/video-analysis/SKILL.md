---
name: video-analysis
description: "Analyze video content via ffmpeg frame extraction + faster-whisper transcription. Token-efficient alternative to multimodal models."
version: 1.0.0
author: Hermes Agent
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [video, ffmpeg, whisper, transcription, multimodal]
    related_skills: [ocr-and-documents, youtube-content]
---

# Video Analysis (ffmpeg + faster-whisper)

## When to use

Use this skill when the user wants to analyze video content — extract frames,
transcribe audio, summarize what happens in a video, or answer questions about
video content. This is the token-efficient approach using local tools instead
of multimodal models (Qwen-Omni, etc).

**Trigger phrases:** "分析视频", "视频里说了什么", "看看这个视频", "video analysis",
"what's in this video", "extract frames", "transcribe video audio"

## Prerequisites

- **ffmpeg** — frame extraction and audio extraction
- **faster-whisper** — audio transcription (`pip install faster-whisper`)
- **vision_analyze** tool — for analyzing extracted frame images
- **Tesseract OCR** (optional) — for text on screen (`tesseract` with chi_sim+eng)

Check availability:
```bash
ffmpeg -version | head -1
python -c "import faster_whisper; print('whisper OK')"
```

## Workflow

### Step 1: Get video info

```bash
ffprobe -v quiet -print_format json -show_format -show_streams "VIDEO_PATH"
```

Extract duration, resolution, codec info. Calculate optimal frame interval.

### Step 2: Extract keyframes

**Strategy: fewer frames = fewer tokens. Default: 1 frame per 5 seconds.**

```bash
# Extract 1 frame every N seconds (adjust N based on video length)
# Short video (<60s): every 3s
# Medium video (1-5min): every 5s  
# Long video (5-30min): every 10-15s
# Very long (30min+): every 30s

ffmpeg -i "VIDEO_PATH" -vf "fps=1/N" -q:v 2 "OUTPUT_DIR/frame_%04d.jpg"
```

For scene-change based extraction (fewer but more meaningful frames):
```bash
ffmpeg -i "VIDEO_PATH" -vf "select='gt(scene,0.3)',scale=1280:-1" -vsync vfr -q:v 2 "OUTPUT_DIR/scene_%04d.jpg"
```

**Token budget guide:**
| Video length | fps interval | Frames | ~Vision tokens |
|-------------|-------------|--------|----------------|
| 30 seconds  | 3s          | ~10    | ~30K           |
| 2 minutes   | 5s          | ~24    | ~72K           |
| 5 minutes   | 10s         | ~30    | ~90K           |
| 30 minutes  | 30s         | ~60    | ~180K          |

### Step 3: Extract and transcribe audio

```bash
# Extract audio track
ffmpeg -i "VIDEO_PATH" -vn -acodec pcm_s16le -ar 16000 -ac 1 "OUTPUT_DIR/audio.wav"
```

Then transcribe with faster-whisper:
```python
from faster_whisper import WhisperModel

model = WhisperModel("base", device="cpu", compute_type="int8")
segments, info = model.transcribe("OUTPUT_DIR/audio.wav", language="zh")

transcript = []
for seg in segments:
    transcript.append(f"[{seg.start:.1f}s-{seg.end:.1f}s] {seg.text}")

print("\n".join(transcript))
```

**Model size guide:**
| Model   | Size  | Speed    | Quality    | Use when          |
|---------|-------|----------|------------|-------------------|
| tiny    | 75MB  | Fastest  | OK         | Quick scan        |
| base    | 140MB | Fast     | Good       | Default choice    |
| small   | 460MB | Medium   | Better     | Important content |
| medium  | 1.5GB | Slow     | Best       | Critical accuracy |

For Chinese content, use `language="zh"`. For mixed content, omit language param.

### Step 4: Analyze frames with vision_analyze

Use `vision_analyze` on selected frames. Don't analyze every frame — pick
representative ones based on the transcript timestamps or visual variety.

```python
# Batch analyze: pick every Nth frame to stay within token budget
import os, glob

frames = sorted(glob.glob("OUTPUT_DIR/frame_*.jpg"))
# Pick max 15 frames for analysis
step = max(1, len(frames) // 15)
selected = frames[::step]
```

Then call `vision_analyze` for each selected frame with a specific question
about what's happening at that point in the video.

### Step 5: Combine and summarize

Merge the transcript and visual analysis into a coherent summary:
- Timeline of key events (from transcript timestamps + frame analysis)
- Key topics discussed (from transcript)
- Visual content description (from frame analysis)
- Answer user's specific questions about the video

## Quick Commands

### Full analysis (frames + audio)
```bash
# One-liner: extract frames + audio
mkdir -p /tmp/vid_analysis && \
ffmpeg -i "VIDEO" -vf "fps=1/5" -q:v 2 "/tmp/vid_analysis/frame_%04d.jpg" && \
ffmpeg -i "VIDEO" -vn -acodec pcm_s16le -ar 16000 -ac 1 "/tmp/vid_analysis/audio.wav"
```

### Audio-only (podcast, lecture, meeting)
```bash
ffmpeg -i "VIDEO" -vn -acodec pcm_s16le -ar 16000 -ac 1 "/tmp/audio.wav"
```
Then transcribe with faster-whisper (Step 3 above).

### Frames-only (silent video, slides, demo)
```bash
ffmpeg -i "VIDEO" -vf "fps=1/5" -q:v 2 "/tmp/frames/frame_%04d.jpg"
```
Then use `vision_analyze` on selected frames.

### Specific time range
```bash
# Extract from 1:30 to 3:00
ffmpeg -ss 00:01:30 -to 00:03:00 -i "VIDEO" -vf "fps=1/3" -q:v 2 "/tmp/range_frames/frame_%04d.jpg"
```

### Screenshot at specific timestamp
```bash
ffmpeg -ss 00:02:15 -i "VIDEO" -frames:v 1 -q:v 2 "/tmp/screenshot.jpg"
```

## OCR for on-screen text

When video contains text (slides, subtitles, code):
```bash
# Extract frame at timestamp
ffmpeg -ss 00:01:30 -i "VIDEO" -frames:v 1 -q:v 2 "/tmp/frame_text.jpg"

# OCR with Chinese + English
tesseract "/tmp/frame_text.jpg" "/tmp/frame_text_out" \
  --tessdata-dir C:/Users/china/tessdata -l chi_sim+eng
```

## Pitfalls

- **Long videos**: Don't extract too many frames. Calculate budget first:
  video_duration / interval should be ≤ 30 frames max for cost control.
- **Audio extraction fails**: Some codecs need `-acodec copy` first, then convert.
- **Whisper hallucination**: On silent segments, whisper may produce garbage.
  Filter segments with `no_speech_probability > 0.5`.
- **Chinese accuracy**: Always specify `language="zh"` for Chinese content.
  Auto-detect sometimes picks wrong language for short clips.
- **GPU vs CPU**: faster-whisper on CPU with `compute_type="int8"` is fine
  for most videos. Only use GPU for very long videos (>30min).
- **Temp cleanup**: Always clean up extracted files after analysis to save disk.
- **File paths with spaces**: Wrap in quotes in ffmpeg commands.
- **Windows paths**: Use forward slashes in ffmpeg (`C:/Users/...` not `C:\Users\...`).

## Example: Analyze a meeting recording

```bash
# 1. Get info
ffprobe -v quiet -print_format json -show_format "meeting.mp4" | python -c "
import sys, json; d=json.load(sys.stdin); print(f'Duration: {float(d[\"format\"][\"duration\"]):.0f}s')"

# 2. Extract frames (every 10s for a 10min meeting = ~60 frames, pick 15)
mkdir -p /tmp/meeting && ffmpeg -i "meeting.mp4" -vf "fps=1/10" -q:v 2 "/tmp/meeting/f_%04d.jpg"

# 3. Extract audio
ffmpeg -i "meeting.mp4" -vn -acodec pcm_s16le -ar 16000 -ac 1 "/tmp/meeting/audio.wav"

# 4. Transcribe (in Python)
python -c "
from faster_whisper import WhisperModel
m = WhisperModel('base', device='cpu', compute_type='int8')
segs, info = m.transcribe('/tmp/meeting/audio.wav', language='zh')
for s in segs:
    if s.no_speech_probability < 0.5:
        print(f'[{s.start:.0f}s] {s.text}')
"

# 5. Analyze 5-10 key frames with vision_analyze
# (use vision_analyze tool on selected frames)

# 6. Clean up
rm -rf /tmp/meeting
```
