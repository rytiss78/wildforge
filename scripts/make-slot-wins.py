"""Render short Rare and Epic payouts between the reel clunks and the jackpot."""
from math import exp, sin, tau
from pathlib import Path
from array import array
import sys
import wave

RATE = 44100
OUT = Path(__file__).resolve().parents[1] / "native/assets/audio/effects"


def payout(tier, notes, spacing):
    samples = [0.] * int(RATE * (spacing * (len(notes) - 1) + .64))
    for step, chord in enumerate(notes):
        start = int(RATE * (.06 + step * spacing))
        for midi in chord:
            frequency = 440 * 2 ** ((midi - 69) / 12)
            for i in range(int(.56 * RATE)):
                t = i / RATE
                phase = tau * frequency * t
                attack = min(1, t / .004, (.56 - t) / .04)
                bell = sin(phase) + .27 * sin(phase * 2.003) + .16 * sin(phase * 3.98) * exp(-23 * t)
                samples[start + i] += attack * bell * exp(-9 * t) / len(chord) ** .5
    scale = 24000 / max(map(abs, samples))
    pcm = array("h", (round(s * scale) for s in samples))
    if sys.byteorder == "big":
        pcm.byteswap()
    with wave.open(str(OUT / f"slot-win-{tier}.wav"), "wb") as stream:
        stream.setparams((1, 2, RATE, 0, "NONE", "NONE"))
        stream.writeframes(pcm.tobytes())


payout(1, [[76], [79], [72, 84]], .10)
payout(2, [[72], [76], [79], [84], [88], [79, 84, 91]], .085)
