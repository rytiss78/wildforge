"""Original four-second Starwater ident. Run with Python and NumPy."""
from pathlib import Path
import wave
import numpy as np

rate = 48000
t = np.arange(rate * 4) / rate
tau = 2 * np.pi
mix = np.zeros((len(t), 2))
rng = np.random.default_rng(407)


def add(signal, pan=0.):
    mix[:, 0] += signal * np.sqrt((1 - pan) / 2)
    mix[:, 1] += signal * np.sqrt((1 + pan) / 2)


def ring(start, pitch, strength, pan, decay):
    a = np.maximum(0, t - start)
    for ratio, amp in [(1, 1), (2.003, .31), (3.97, .15), (6.28, .065)]:
        env = (1 - np.exp(-a * 850)) * np.exp(-a * decay * ratio ** .45)
        add(strength * amp * env * np.sin(tau * a * pitch * ratio), pan)


# Wind over water, then a short stereo sweep into the first spark.
for side in [-1, 1]:
    noise = rng.normal(size=t.size)
    air = np.convolve(noise, np.hanning(160) / 14, mode='same')
    add(.055 * air * np.sin(np.pi * t / 4), side)
    sweep = np.exp(-((t - .55) / .16) ** 2)
    add(.19 * air * sweep, np.clip(3 * t - 1.65, -.9, .4))
    add(.16 * air * np.exp(-((t - 1.08) / .16) ** 2), side)
ring(.65, 880, .16, .15, 3.8)
ring(.72, 1318.51, .08, -.3, 5.)

# Low impact, a struck fifth and a receding trail of glass harmonics.
a = np.maximum(0, t - 1.16)
add(.92 * np.sin(tau * (55 * a + 2.4 * (1 - np.exp(-a * 34)))) * np.exp(-a * 5))
add(.21 * rng.normal(size=t.size) * (a > 0) * np.exp(-a * 48))
for i, hz in enumerate([110, 164.81, 220, 329.63, 440, 659.25]):
    ring(1.16 + i * .023, hz, .46 / (1 + i * .45), (-1) ** i * .35, 1.3 + i * .18)
for i, hz in enumerate([880, 1318.51, 1760, 987.77, 1318.51]):
    ring(1.36 + .133 * i, hz, .065, (-1) ** i * .68, 3.8)
for delay, gain in [(.127, .19), (.291, .12), (.507, .08)]:
    n = round(delay * rate)
    mix[n:] += mix[:-n, ::-1] * gain
mix *= np.clip(t / .12, 0, 1)[:, None] * np.clip((4 - t) / .48, 0, 1)[:, None]
path = Path(__file__).resolve().parents[1] / 'native/assets/audio/intro/starwater.wav'
with wave.open(str(path), 'wb') as out:
    out.setparams((2, 2, rate, 0, 'NONE', 'NONE'))
    out.writeframes(np.round(mix * (24000 / abs(mix).max())).astype('<i2').tobytes())
