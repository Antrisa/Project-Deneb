"""The ZAUBERFEST Studios splash's sound (12 Dec 2026; Z: "drop it into screen, play some cute sounds then transition
to game intro"). One track, timed to scripts/studio_splash.gd, written as audio/splash/zauberfest.wav:
  0.15 s  a soft whoosh as the brat tray falls in
  0.62 s  it lands: a round thump and a springy boing as it squashes and settles
  1.17 s  the astronaut peeks up: a bubbly bloop
  2.02 s  the arm comes up: a quick rising blip
  2.58, 3.17, 3.75 s  one music-box ting for each wave, climbing (C, E, G)
  4.45 s  the pose settles: a little sparkle and a soft major chord
Built from sines and filtered noise. Change a time here and the matching one in studio_splash.gd together.
Run from the repo root: python3 -I tools/dev/studio_splash_sounds.py   (needs numpy)
"""
import os, wave
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SR = 44100
LENGTH = 6.6
rng = np.random.default_rng(1212)


def t_of(sec): return np.arange(int(SR * sec)) / SR
def hz(m): return 440.0 * 2 ** ((m - 69) / 12.0)


def lowpass(x, a):
    y = np.empty_like(x); acc = 0.0
    for i, v in enumerate(x):
        acc += a * (v - acc); y[i] = acc
    return y


def place(dst, x, at, vol=1.0):
    i = int(at * SR); n = min(len(x), len(dst) - i)
    dst[i:i + n] += x[:n] * vol


def sweep(f0, f1, sec):
    t = t_of(sec); f = f0 * (f1 / f0) ** (t / sec)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def whoosh():
    sec = 0.5; t = t_of(sec)
    n = rng.uniform(-1, 1, len(t))
    env = np.sin(np.pi * t / sec) ** 2
    bright = lowpass(n, 0.05) * 0.6 + lowpass(n, 0.18) * 0.25 * (t / sec)   # gets brighter as it nears
    return bright * env


def thump_boing():
    t = t_of(0.9)
    thump = sweep(140, 55, 0.9) * np.exp(-t * 18)
    # a springy boing: pitch wobbles around 330 Hz and dies away
    f = 330 * (1 + 0.18 * np.exp(-t * 6) * np.sin(2 * np.pi * 9 * t))
    boing = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 5.5) * (1 - np.exp(-t * 200))
    return thump * 0.9 + boing * 0.35


def bloop():
    t = t_of(0.28)
    return sweep(260, 720, 0.28) * np.sin(np.pi * np.minimum(t / 0.28, 1)) ** 1.5 * 0.55


def blip():
    t = t_of(0.12)
    return sweep(700, 1300, 0.12) * np.exp(-t * 14) * (1 - np.exp(-t * 400)) * 0.35


def ting(m):
    t = t_of(1.2); f = hz(m)
    tone = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * f * 2.0 * t) * np.exp(-t * 4) \
        + 0.15 * np.sin(2 * np.pi * f * 3.01 * t) * np.exp(-t * 7)
    return tone * np.exp(-t * 3.2) * (1 - np.exp(-t * 600)) * 0.32


def sparkle():
    out = np.zeros(int(SR * 1.6))
    for k, m in enumerate([88, 91, 93, 96, 100, 103]):
        place(out, ting(m) * 0.45, 0.045 * k)
    t = t_of(1.6)
    for m in [72, 76, 79]:                                   # a soft C major underneath
        out += np.sin(2 * np.pi * hz(m) * t) * np.exp(-t * 1.6) * np.minimum(t / 0.05, 1) * 0.11
    return out


def main():
    mix = np.zeros(int(SR * LENGTH))
    place(mix, whoosh(), 0.15, 0.5)
    place(mix, thump_boing(), 0.62)
    place(mix, bloop(), 1.17)
    place(mix, blip(), 2.02)
    for at, m in [(2.58, 84), (3.17, 88), (3.75, 91)]:
        place(mix, ting(m), at)
    place(mix, sparkle(), 4.45)
    # a touch of room so it doesn't sound dry
    room = np.zeros_like(mix)
    for d, g in [(0.071, 0.22), (0.113, 0.16), (0.167, 0.1)]:
        room[int(d * SR):] += mix[:-int(d * SR)] * g
    mix = mix + lowpass(room, 0.3)
    mix *= 0.8 / max(1e-9, np.max(np.abs(mix)))
    fade = int(SR * 0.3); mix[-fade:] *= np.linspace(1, 0, fade)
    out = os.path.join(ROOT, "audio", "splash")
    os.makedirs(out, exist_ok=True)
    path = os.path.join(out, "zauberfest.wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((mix * 32767).astype("<i2").tobytes())
    print("wrote", path)


if __name__ == "__main__":
    main()
