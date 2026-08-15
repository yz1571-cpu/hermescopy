# Pure Python Audio Analysis (songsee not available)

When songsee CLI isn't installed, use numpy + scipy for quick audio analysis.

## Dependencies

```bash
pip install numpy scipy
```

## Quick Analysis Script

```python
import numpy as np
import wave
from scipy import signal
from scipy.fft import fft, fftfreq

# Read WAV
with wave.open('audio.wav', 'rb') as w:
    frames = w.readframes(w.getnframes())
    sr = w.getframerate()
    data = np.frombuffer(frames, dtype=np.int16).astype(np.float32) / 32768.0

# Basic stats
print(f"Duration: {len(data)/sr:.2f}s, Sample rate: {sr}Hz")
print(f"Max amplitude: {np.max(np.abs(data)):.4f}")
print(f"RMS: {np.sqrt(np.mean(data**2)):.4f}")
print(f"Loudness: {20*np.log10(np.sqrt(np.mean(data**2))+1e-10):.1f} dBFS")

# FFT frequency analysis
N = len(data)
yf = fft(data)
xf = fftfreq(N, 1.0/sr)
freqs = xf[:N//2]
amps = 2.0/N * np.abs(yf[:N//2])

# Top frequencies
top_idx = np.argsort(amps)[-10:][::-1]
for idx in top_idx:
    if freqs[idx] > 20:
        print(f"  {freqs[idx]:.1f} Hz — amp: {amps[idx]:.4f}")

# Band energy distribution
bands = [(20,60),(60,250),(250,500),(500,2000),(2000,4000),(4000,8000),(8000,sr/2)]
names = ['Sub-bass','Bass','Low-mid','Mid','Upper-mid','Presence','Brilliance']
total = np.sum(amps**2)
for name, (lo,hi) in zip(names, bands):
    mask = (freqs >= lo) & (freqs < hi)
    pct = np.sum(amps[mask]**2) / total * 100
    print(f"  {name}: {pct:.1f}%")

# BPM estimation via autocorrelation on low-pass filtered signal
b, a = signal.butter(4, 200/(sr/2), btype='low')
filtered = signal.filtfilt(b, a, data[:sr*10])
corr = np.correlate(filtered, filtered, mode='full')
corr = corr[len(corr)//2:]
peaks, _ = signal.find_peaks(corr, height=0.3*np.max(corr), distance=sr//4)
if len(peaks) > 1:
    bpm = 60.0 / (np.mean(np.diff(peaks)) / sr)
    print(f"Estimated BPM: {bpm:.0f}")
```

## Convert to WAV first

If input is M4A/MP3:
```bash
ffmpeg -i input.m4a -ar 22050 -ac 1 output.wav
```

## Audio Style Transfer (EQ Matching)

Match one track's frequency profile to another. Workflow:

1. **Analyze both tracks** — get band energy distribution for each
2. **Design per-band filters** — boost/cut each band to match target profile
3. **Apply effects** — saturation (tanh), reverb (delay), normalize

```python
# Style transfer: reshape source to match target spectrum
nyquist = sr / 2
bands = [
    (20, 60, 3.0),      # sub-bass: boost 3x
    (60, 250, 1.2),     # bass: slight boost
    (250, 500, 0.8),    # low-mid: attenuate
    (500, 2000, 0.4),   # mid: heavy cut
    (2000, sr/2, 0.1),  # highs: near-mute
]
output = np.zeros_like(audio)
for lo, hi, gain in bands:
    b, a = signal.butter(2, [lo/nyquist, hi/nyquist], btype='band')
    output += signal.filtfilt(b, a, audio) * gain

# Saturation (tape warmth)
output = np.tanh(output * 1.5) / 1.5

# Simple reverb (delay + decay)
delay_ms = 80
delay_samples = int(sr * delay_ms / 1000)
delayed = np.zeros_like(output)
delayed[delay_samples:] = output[:-delay_samples] * 0.3
output = output + delayed

# Normalize
output = output / np.max(np.abs(output)) * 0.9
```

## Pitfalls

- **AudD API unreliable for Chinese/CJK music** — often returns wrong songs. Don't trust identification without human confirmation.
- **BPM autocorrelation can return NaN** — add `if len(peaks) > 1` guard; fails on quiet or uniform signals.
- **Bilibili yt-dlp** downloads separate video+audio; needs ffmpeg merge. Low res without login.
- **File transfer to phone** — use bridge + HTTP server (`python3 -m http.server 8080`) then curl from Termux to PRoot localhost.

## When to use this vs songsee

- **songsee**: visual output (spectrogram PNG), multi-panel analysis
- **Python fallback**: numeric stats, style transfer, no display needed, ARM64 without Go
