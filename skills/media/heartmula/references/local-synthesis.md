# Local Audio Synthesis (No GPU, No API)

Generate simple melodies using numpy + scipy + ffmpeg. Instrumental only (sine waves, no vocals).

## Working Script Pattern

```python
import numpy as np
from scipy.io import wavfile
import subprocess, os

sr = 44100

def note(freq, dur, sr=44100, attack=0.02, decay=3.0):
    t = np.linspace(0, dur, int(sr * dur))
    sig = np.sin(2*np.pi*freq*t) * 1.0
    sig += np.sin(2*np.pi*freq*2*t) * 0.4   # 2nd harmonic
    sig += np.sin(2*np.pi*freq*3*t) * 0.2   # 3rd harmonic
    sig += np.sin(2*np.pi*freq*4*t) * 0.1   # 4th harmonic
    env = np.exp(-decay * t / dur)
    attack_samples = int(sr * attack)
    if attack_samples > 0:
        env[:attack_samples] *= np.linspace(0, 1, attack_samples)
    return sig * env

def chord(notes, dur, sr=44100, volume=0.3):
    out = np.zeros(int(sr * dur))
    for f in notes:
        out += note(f, dur, sr, decay=4.0)
    return out * volume / len(notes)

# Note frequencies
C4, D4, E4, F4, G4, A4, B4 = 261.63, 293.66, 329.63, 349.23, 392.00, 440.00, 493.88
C5, D5, E5, F5, G5, A5 = 523.25, 587.33, 659.25, 698.46, 784.00, 880.00

bpm = 110
beat = 60.0 / bpm

# Chord progression (C - Am - F - G, repeat 4x)
chord_prog = [
    ([C4, E4, G4, C5], beat*2),
    ([A4, C5, E5], beat*2),
    ([F4, A4, C5, F5], beat*2),
    ([G4, B4, D5], beat*2),
]

# Melody: list of (freq, duration) tuples
melody_line = [
    (E5, beat*0.8), (E5, beat*0.4), (F5, beat*0.4), (G5, beat*0.8),
    # ... add more notes
]

# Build tracks
chord_audio = np.concatenate([chord(ns, d) for ns, d in chord_prog * 4])
mel_audio = np.concatenate([note(f, d, decay=2.0) * 0.5 for f, d in melody_line])

# Align lengths
max_len = max(len(chord_audio), len(mel_audio))
chord_audio = np.pad(chord_audio, (0, max_len - len(chord_audio)))
mel_audio = np.pad(mel_audio, (0, max_len - len(mel_audio)))

# Mix + fade out
mixed = mel_audio * 0.7 + chord_audio * 0.5
fade_samples = int(sr * 2.0)
fade = np.ones(len(mixed))
fade[-fade_samples:] = np.linspace(1, 0, fade_samples)
mixed *= fade
mixed = mixed / np.max(np.abs(mixed)) * 0.85

# Save
wavfile.write("/root/output.wav", sr, (mixed * 32767).astype(np.int16))
subprocess.run(["ffmpeg", "-y", "-i", "/root/output.wav", "-b:a", "192k", "/root/output.mp3"],
               capture_output=True)
```

## Tips
- **Harmonics**: Adding 2nd/3rd/4th harmonics makes it sound less like a pure tone, more ukulele/bell-like
- **Decay values**: Higher = shorter pluck (staccato), lower = longer sustain (pad-like)
- **Chord voicing**: Spread across octaves for richer sound
- **Duration**: Keep under 30s — longer gets repetitive with simple synthesis
- **ffmpeg required**: `which ffmpeg` to check; if missing, output WAV only

## Limitations
- No vocals, no lyrics — instrumental only
- Basic timbre — sounds like simple synth/bells, not real instruments
- For real AI music with vocals, use Suno.ai (free, browser-based) or HeartMuLa with GPU
