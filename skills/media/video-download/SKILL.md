---
name: video-download
description: "Download videos/audio from Bilibili, YouTube, and other platforms via yt-dlp."
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [video, download, yt-dlp, bilibili, youtube, media]
---

# Video Download

Download video/audio from platforms supported by yt-dlp (Bilibili, YouTube, Twitter, etc.).

## Prerequisites

```bash
pip install yt-dlp
apt-get install -y ffmpeg   # REQUIRED for merging split streams
```

**ffmpeg is critical** — most platforms serve video and audio as separate streams. Without ffmpeg, yt-dlp downloads both but cannot merge them, leaving you with two separate files.

## Quick Commands

```bash
# Best quality MP4 (auto-merge)
yt-dlp -f 'bestvideo[ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best' -o "%(title)s.%(ext)s" URL

# Audio only (best quality)
yt-dlp -x --audio-format m4a -o "%(title)s.%(ext)s" URL

# Specific resolution
yt-dlp -f 'bestvideo[height<=720]+bestaudio/best[height<=720]' URL

# With cookies (higher quality, Bilibili/YouTube premium)
yt-dlp --cookies cookies.txt URL
```

## Platform-Specific Notes

### Bilibili (bilibili.com / b23.tv)

- **Short links** (`b23.tv/xxx`): yt-dlp resolves redirects automatically
- **Without login**: typically gets 360p/480p only — video stream is ~400KB for a 20s clip
- **For 1080p+**: need cookies from a logged-in session:
  1. Export cookies from browser (use "Get cookies.txt LOCALLY" extension)
  2. `yt-dlp --cookies cookies.txt URL`
- **Stream splitting**: Bilibili always serves video+audio separately. ffmpeg merge is mandatory.
- **Anthology/multi-part**: yt-dlp downloads each part separately; use `--yes-playlist` to get all

### YouTube

- Works out of the box for most videos
- Age-restricted or members-only content needs cookies
- For transcripts, prefer the `youtube-content` skill instead

### Twitter/X

- Use `--cookies-from-browser chrome` or export cookies for protected content
- Some videos require `--no-check-certificates` flag on older yt-dlp versions

## Common Pitfalls

1. **"merging of multiple formats but ffmpeg is not installed"** — Install ffmpeg first, then re-run. Or manually merge:
   ```bash
   ffmpeg -i video.f30066.mp4 -i audio.f30280.m4a -c copy merged.mp4
   ```

2. **Low quality output** — Usually means no cookies. Check file size: if a 1-minute video is <5MB, it's probably 360p.

3. **Long lines get mangled in Termux** — Use heredoc or write a small script file instead of pasting long yt-dlp commands directly.

4. **Bilibili WBI signature errors** — Update yt-dlp: `pip install -U yt-dlp`

5. **Geo-restricted content** — May need `--geo-bypass` or a proxy: `--proxy socks5://host:port`

## Post-Download

- Convert format: `ffmpeg -i input.mkv -c:v libx264 -c:a aac output.mp4`
- Extract audio: `ffmpeg -i video.mp4 -vn -acodec pcm_s16le audio.wav`
- Check info: `ffprobe -v quiet -print_format json -show_format -show_streams file.mp4`
