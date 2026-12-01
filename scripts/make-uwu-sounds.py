"""Generate The Commune's crit voice clips from scratch.

The sounds ship inside the addon, so they cannot be lifted from a sample pack
or a text-to-speech voice whose output we are not licensed to redistribute.
These clips are built here instead: a synthetic glottal source shaped by
formant resonators, which is the same recipe a speech synthesiser uses, but
entirely our own and therefore MIT-licensable along with the rest of the addon.

Run with a Python that has numpy and soundfile available:

    python scripts/make-uwu-sounds.py TheCommune/Sounds

The output is deterministic: the same script always writes the same bytes.
"""

import os
import sys

import numpy as np
import soundfile as sf

RATE = 44100


def ramp(points, total):
    """Interpolate (time, value) breakpoints onto a per-sample curve."""
    times = np.array([p[0] for p in points], dtype=float)
    values = np.array([p[1] for p in points], dtype=float)
    clock = np.linspace(0.0, times[-1], total)
    return np.interp(clock, times, values)


def source(f0, rate=RATE):
    """A band-limited pulse train, the stand-in for vocal folds."""
    phase = np.cumsum(f0) / rate
    wave = np.zeros_like(f0)
    harmonic = 1
    while harmonic * f0.max() < rate / 2.0:
        # 1/n keeps the spectrum speech-like; the extra tilt above 2 kHz stops
        # the clip from sounding like a buzzer.
        tilt = 1.0 / (1.0 + (harmonic * f0.mean() / 2000.0) ** 2)
        wave += (tilt / harmonic) * np.sin(2.0 * np.pi * harmonic * phase)
        harmonic += 1
    return wave


def resonate(signal, centre, bandwidth, rate=RATE):
    """One formant: a two-pole resonator that can glide while it rings."""
    decay = float(np.exp(-np.pi * bandwidth / rate))
    angle = 2.0 * np.pi * centre / rate
    feedback = 2.0 * decay * np.cos(angle)
    squared = decay * decay
    gain = (1.0 - decay) * np.sqrt(1.0 - 2.0 * decay * np.cos(2.0 * angle) + squared)
    out = np.zeros_like(signal)
    previous, before = 0.0, 0.0
    for index in range(signal.size):
        value = gain[index] * signal[index] + feedback[index] * previous - squared * before
        before, previous = previous, value
        out[index] = value
    return out


def syllable(seconds, pitch, formants, dip):
    total = int(seconds * RATE)
    f0 = ramp(pitch, total)
    # A little vibrato; a dead-steady pitch reads as a synthesiser, not a voice.
    clock = np.linspace(0.0, seconds, total)
    f0 = f0 * (1.0 + 0.015 * np.sin(2.0 * np.pi * 5.2 * clock))
    voice = source(f0)
    # Quiet breath keeps the consonant glide from sounding like a pure tone.
    noise = np.sin(np.cumsum(np.full(total, 0.37))) * 0.0
    body = np.zeros(total)
    for centre, bandwidth, level in formants:
        body += level * resonate(voice + noise, ramp(centre, total), bandwidth)
    envelope = ramp(dip, total)
    attack = int(0.035 * RATE)
    release = int(0.11 * RATE)
    envelope[:attack] *= np.linspace(0.0, 1.0, attack) ** 1.5
    envelope[total - release:] *= np.linspace(1.0, 0.0, release) ** 1.7
    return body * envelope


def normalise(signal, peak=0.62):
    highest = float(np.max(np.abs(signal)))
    if highest <= 0.0:
        raise SystemExit("silent clip")
    return signal * (peak / highest)


# "uwu": a back rounded vowel, a tighter glide, then the vowel again. The second
# formant dropping to ~600 Hz and climbing back is what the ear hears as the w.
UWU = dict(
    seconds=0.58,
    pitch=[(0.0, 296.0), (0.18, 338.0), (0.40, 320.0), (0.58, 246.0)],
    formants=[
        ([(0.0, 322.0), (0.26, 282.0), (0.34, 282.0), (0.58, 318.0)], 58.0, 1.00),
        ([(0.0, 850.0), (0.26, 598.0), (0.34, 598.0), (0.58, 840.0)], 92.0, 0.52),
        ([(0.0, 2380.0), (0.58, 2380.0)], 160.0, 0.10),
        ([(0.0, 3300.0), (0.58, 3300.0)], 220.0, 0.04),
    ],
    dip=[(0.0, 1.0), (0.26, 0.70), (0.34, 0.74), (0.58, 1.0)],
)

# "owo": the same glide between a more open rounded vowel, so F1 moves further.
OWO = dict(
    seconds=0.60,
    pitch=[(0.0, 286.0), (0.20, 330.0), (0.42, 308.0), (0.60, 238.0)],
    formants=[
        ([(0.0, 486.0), (0.27, 296.0), (0.36, 296.0), (0.60, 476.0)], 62.0, 1.00),
        ([(0.0, 862.0), (0.27, 614.0), (0.36, 614.0), (0.60, 852.0)], 95.0, 0.55),
        ([(0.0, 2420.0), (0.60, 2420.0)], 165.0, 0.10),
        ([(0.0, 3320.0), (0.60, 3320.0)], 225.0, 0.04),
    ],
    dip=[(0.0, 1.0), (0.27, 0.68), (0.36, 0.73), (0.60, 1.0)],
)


def main():
    target = sys.argv[1] if len(sys.argv) > 1 else os.path.join("TheCommune", "Sounds")
    if not os.path.isdir(target):
        os.makedirs(target)
    for name, recipe in (("uwu", UWU), ("owo", OWO)):
        clip = normalise(syllable(**recipe))
        path = os.path.join(target, name + ".ogg")
        sf.write(path, clip.astype(np.float32), RATE, format="OGG", subtype="VORBIS")
        print("%-28s %5.2f s  %6d bytes  peak %.2f" % (
            path, clip.size / float(RATE), os.path.getsize(path), float(np.max(np.abs(clip)))))


if __name__ == "__main__":
    main()
