"""Environmental foley for Echo Landing. Run with NumPy, SciPy and SoundFile.

The eight surfaces add weight or texture to the original brushed footstep.
These are the contact sounds only. The game plays a separately chosen brush
with them on the same animation frame. No samples or network access needed.
"""
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

AUDIO = Path(__file__).resolve().parents[1] / "audio"
RATE = 44100
TAU = np.pi * 2
SURFACES = ("tile", "cloth", "board", "deck", "grit", "earth", "leaf", "damp")


def noise(rng, t, lo, hi):
    sos = signal.butter(2, [lo, hi], btype="bandpass", fs=RATE, output="sos")
    a = signal.sosfilt(sos, rng.standard_normal(len(t)))
    return a / max(.00001, a.std())


def env(t, attack, decay):
    u = np.maximum(0, t)
    return (1 - np.exp(-u / attack)) * np.exp(-u / decay)


def impact(t, rng, at, size, colour):
    """Low, dull compression of the sole followed by a small toe contact."""
    u = t - at
    rate = rng.uniform(.92, 1.08)
    hit = noise(rng, t, 95 * rate, 260 * rate) * env(u, .0032, .022)
    hit += .56 * noise(rng, t, 290 * rate, 590 * rate) * env(u, .002, .018)
    hit += .33 * noise(rng, t, 660, colour) * env(u, .0016, .013)
    return hit * size


def resonate(t, rng, modes, decay, start=.004):
    u = t - start
    y = np.zeros_like(t)
    for freq, volume in modes:
        rate = freq * rng.uniform(.93, 1.07)
        phase = rng.uniform(0, TAU)
        y += np.sin(u * TAU * rate + phase) * volume * env(u, .001, decay)
    return y


def grains(t, rng, count, span, freq, length, after=.016, bubble=False):
    y = np.zeros_like(t)
    for _ in range(count):
        at = int((after + span * rng.beta(1.2, 2.1)) * RATE)
        n = round(length * RATE * rng.uniform(.5, 1.5))
        u = t[:min(n, len(y) - at)]
        f = rng.uniform(*freq)
        v = noise(rng, u, f * .7, f * 1.25)
        if bubble:
            v *= .2
            v += np.sin(TAU * f * u * (1 + u * rng.uniform(4, 15)))
        y[at:at + len(u)] += rng.uniform(.4, 1.0) * v * env(u, .00065, length * .2)
    return y


def foot(surface, rng):
    t = np.arange(round(.213 * RATE)) / RATE
    toe = rng.uniform(.032, .054)
    y = impact(t, rng, .002, .92, 1320) + impact(t, rng, toe, .45, 1660)
    y += .21 * noise(rng, t, 340, 1700) * env(t, .009, .046)
    if surface == "tile":
        y += .37 * resonate(t, rng, [(408, 1), (793, .6), (1040, .4)], .013)
        y += .54 * noise(rng, t, 810, 2290) * env(t - .004, .0006, .010)
        y += .24 * noise(rng, t, 600, 2600) * env(t - toe, .002, .017)
    if surface == "cloth":
        y += 1.13 * noise(rng, t, 120, 245) * env(t, .004, .028)
        y += .31 * noise(rng, t, 500, 1400) * env(t, .009, .047)
    if surface == "board":
        y += .54 * resonate(t, rng, [(152, 1.1), (289, .9), (525, .5)], .037)
        y += .69 * resonate(t, rng, [(410, 1.1), (1164, .62), (1380, .7)], .014)
        y += .27 * resonate(t, rng, [(314, .9), (730, .7)], .028, toe)
    if surface == "deck":
        y += .76 * resonate(t, rng, [(115, 1.2), (217, .63), (505, .4)], .043)
        y += .47 * resonate(t, rng, [(940, .5), (1510, .41), (2250, .27)], .028)
        y += .5 * noise(rng, t, 580, 1420) * env(t - toe, .0005, .030)
        y += .23 * resonate(t, rng, [(510, .6), (1520, .3)], .022, toe)
    if surface == "grit":
        y += .5 * noise(rng, t, 450, 1510) * env(t, .001, .023)
        y += .93 * grains(t, rng, 38, .096, (700, 3400), .011, .003)
        y += .29 * grains(t, rng, 7, .092, (1300, 5700), .009, .06)
    if surface in ("earth", "damp"):
        y += .97 * noise(rng, t, 145, 430) * env(t, .003, .029)
        y += .59 * noise(rng, t, 460, 1840) * env(t - .007, .004, .037)
        y += .58 * grains(t, rng, 42, .108, (360, 2100), .012, .005)
        if surface == "damp":
            y += .68 * grains(t, rng, 22, .122, (550, 1690), .018, .015, True)
            y += .4 * noise(rng, t, 670, 2600) * env(t - toe, .011, .037)
    if surface == "leaf":
        y += .49 * noise(rng, t, 720, 3650) * env(t, .008, .052)
        y += .75 * grains(t, rng, 60, .136, (950, 4600), .016, .008)
        y += .37 * noise(rng, t, 480, 1930) * env(t - .079, .007, .039)
    y *= np.minimum(1, (t[-1] - t) / .026)
    y = signal.sosfilt(signal.butter(2, 78, btype="highpass", fs=RATE, output="sos"), y)
    y = .62 * np.tanh(y / (10.7 * y.std()))
    y *= 10 ** (rng.uniform(-.5, .5) / 20)
    return y


def render(folder=AUDIO):
    folder.mkdir(exist_ok=True, parents=True)
    for i, surface in enumerate(SURFACES):
        for k in range(1, 6):
            rng = np.random.default_rng(17736 + 30 * i + k)
            path = folder / f"sole_{surface}_{k}.ogg"
            sf.write(path, foot(surface, rng), RATE, subtype="VORBIS", compression_level=.26)


if __name__ == "__main__":
    render()
