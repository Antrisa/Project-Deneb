"""The Gloaming Table's own sounds (9 Dec 2026; Zachary: "we need some more sounds too for effects and dealer
talking, and winning"). Stand-ins built from tones and filtered noise, like tools/dev/madeup_sounds.py, written
as audio/gt_<name>.wav. A real sound dropped in as audio/gt_<name>.ogg replaces one with no code change.
  card, flip, chip, coins, dice       the table: a card dealt, a card turned over, a bet put down, a payout, dice landing
  win, twentyone, lose, bust, push    how a game ends
  stamp                               the result word landing
  spell, ward, shatter                a spell cast, a ward or the Owl holding, a glass seal breaking
  talk                                a dealer speaking: a few soft syllables (the game pitches it per dealer)
  shop, buy, pack                     the market's bell, something bought or taken, a pack torn open
  house, over, minus21                the house broken (and a dealer cleaned out), the run over, the easter egg
Run from the repo root: python3 -I tools/dev/gloaming_sounds.py
"""
import os, wave
import numpy as np
from scipy.signal import lfilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SR = 44100
rng = np.random.default_rng(912)


def t_of(sec): return np.arange(int(SR * sec)) / SR
def noise(sec): return rng.uniform(-1, 1, int(SR * sec))
def lowpass(x, a): return lfilter([a], [1, a - 1], x)
def highpass(x, a): return x - lowpass(x, a)
def hz(m): return 440.0 * 2 ** ((m - 69) / 12.0)


def place(dst, x, at, vol=1.0):
    i = int(at * SR); n = min(len(x), len(dst) - i)
    if n > 0: dst[i:i + n] += x[:n] * vol
    return dst


def bell(f, sec=0.9, decay=5.0):
    t = t_of(sec)
    v = np.sin(2 * np.pi * f * t) * np.exp(-decay * t) + 0.35 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-decay * 1.6 * t) \
        + 0.2 * np.sin(2 * np.pi * 4.2 * f * t) * np.exp(-decay * 3 * t)
    return v * np.minimum(1.0, t / 0.003)


def pluck(f, sec=0.7, decay=3.0):
    t = t_of(sec)
    return sum(np.sin(2 * np.pi * k * f * t) * np.exp(-(decay + 1.6 * k) * t) / k for k in range(1, 6)) * np.minimum(1.0, t / 0.004)


def clink(f=3200, sec=0.12):
    t = t_of(sec)
    return (np.sin(2 * np.pi * f * t) + 0.6 * np.sin(2 * np.pi * f * 1.47 * t) + 0.3 * np.sin(2 * np.pi * f * 2.09 * t)) * np.exp(-45 * t)


def swish(sec, lo, hi, vol=1.0):
    t = t_of(sec)
    x = noise(sec)
    y = np.empty_like(x); v = 0.0
    a = lo + (hi - lo) * (t / sec)
    for i, s in enumerate(x):
        v += (s - v) * a[i]; y[i] = v
    return highpass(y, 0.02) * np.sin(np.pi * t / sec) ** 1.5 * vol


def thud(f=90, sec=0.2):
    t = t_of(sec)
    return np.sin(2 * np.pi * (f * t + 60 * (1 - np.exp(-30 * t)) / 30)) * np.exp(-22 * t)


def save(name, x, peak=0.6):
    x = x - np.mean(x)
    x = x / (np.abs(x).max() + 1e-9) * peak
    fo = min(len(x) // 3, int(SR * 0.02)); x[-fo:] *= np.linspace(1, 0, fo)
    with wave.open(os.path.join(ROOT, "audio", "gt_" + name + ".wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
    return name


def add(a, b):
    """Two sounds of different lengths, together."""
    out = np.zeros(max(len(a), len(b))); out[:len(a)] += a; out[:len(b)] += b
    return out


def run(notes, gap, make, tail=0.8, vols=None):
    out = np.zeros(int(SR * (gap * len(notes) + tail)))
    for k, m in enumerate(notes):
        place(out, make(hz(m)), k * gap, 1.0 if vols is None else vols[k])
    return out


def sounds():
    out = {}
    # a card leaves the shoe and lands: a short hiss, then a tick on the felt
    x = np.zeros(int(SR * 0.16)); place(x, swish(0.1, 0.08, 0.5), 0.0); place(x, lowpass(noise(0.03), 0.3) * np.exp(-90 * t_of(0.03)), 0.09, 1.2)
    out["card"] = (x, 0.5)
    x = np.zeros(int(SR * 0.26)); place(x, swish(0.16, 0.05, 0.6), 0.0); place(x, lowpass(noise(0.04), 0.25) * np.exp(-70 * t_of(0.04)), 0.17, 1.4)
    out["flip"] = (x, 0.5)
    x = np.zeros(int(SR * 0.25)); place(x, clink(2600), 0.0); place(x, clink(3100), 0.06, 0.8); place(x, clink(2300), 0.11, 0.5)
    out["chip"] = (x, 0.45)
    x = np.zeros(int(SR * 0.9))
    for k in range(11):
        place(x, clink(float(rng.uniform(2400, 4200)), 0.14), 0.04 + k * 0.055 + float(rng.uniform(0, 0.02)), float(rng.uniform(0.5, 1.0)))
    out["coins"] = (x, 0.5)
    x = np.zeros(int(SR * 0.5))
    for k, at in enumerate([0.0, 0.07, 0.13, 0.2, 0.26, 0.34]):
        place(x, lowpass(noise(0.03), 0.4) * np.exp(-80 * t_of(0.03)), at, 1.0 - k * 0.12)
    place(x, thud(160, 0.1), 0.34, 0.5)
    out["dice"] = (x, 0.5)
    # how a game ends
    out["win"] = (run([74, 78, 81, 86], 0.07, lambda f: add(pluck(f, 0.8), 0.4 * bell(f * 2, 0.6))), 0.55)
    x = run([74, 78, 81, 86, 90], 0.075, lambda f: add(pluck(f, 1.0), 0.5 * bell(f * 2, 0.9)), 1.3)
    place(x, bell(hz(98), 1.2, 3.5), 0.42, 0.5); place(x, bell(hz(93), 1.2, 3.5), 0.5, 0.4)
    out["twentyone"] = (x, 0.6)
    out["lose"] = (run([69, 65, 62], 0.13, lambda f: bell(f, 0.9, 4.0), 0.9, [1.0, 0.9, 0.9]), 0.5)
    x = np.zeros(int(SR * 0.8)); place(x, thud(70, 0.3), 0.0, 1.2)
    place(x, run([75, 69, 63], 0.07, lambda f: add(bell(f, 0.5, 7.0), 0.5 * bell(f * 1.06, 0.5, 7.0)), 0.5), 0.03, 0.7)
    out["bust"] = (x, 0.6)
    out["push"] = (run([72, 72], 0.14, lambda f: bell(f, 0.6, 5.0), 0.6, [1.0, 0.7]), 0.4)
    x = np.zeros(int(SR * 0.22)); place(x, thud(110, 0.2), 0.0); place(x, lowpass(noise(0.05), 0.2) * np.exp(-60 * t_of(0.05)), 0.0, 0.8)
    out["stamp"] = (x, 0.55)
    # magic
    t = t_of(0.9)
    sweep = np.sin(2 * np.pi * np.cumsum(700 + 2600 * (t / 0.9) ** 2) / SR) * np.exp(-3 * t) * 0.3
    x = np.zeros(int(SR * 1.2)); place(x, sweep, 0.0)
    for k in range(9):
        place(x, bell(hz(84 + int(rng.integers(0, 5)) * 3 + k), 0.5, 8.0), 0.05 + k * 0.06, 0.45)
    out["spell"] = (x, 0.5)
    x = np.zeros(int(SR * 0.9)); place(x, bell(hz(62), 0.9, 4.0), 0.0); place(x, bell(hz(69), 0.9, 4.0), 0.0, 0.7); place(x, swish(0.5, 0.02, 0.2, 0.5), 0.0)
    out["ward"] = (x, 0.5)
    x = np.zeros(int(SR * 0.8)); place(x, highpass(noise(0.08), 0.5) * np.exp(-40 * t_of(0.08)), 0.0, 1.5)
    for k in range(14):
        place(x, clink(float(rng.uniform(3500, 7000)), 0.1), float(rng.uniform(0.0, 0.45)), float(rng.uniform(0.3, 0.9)))
    out["shatter"] = (x, 0.55)
    # a dealer speaks: five soft syllables, each a voice-like buzz through a moving vowel
    x = np.zeros(int(SR * 0.62))
    for k, (f0, vowel) in enumerate([(210, 700), (236, 1100), (198, 500), (222, 900), (176, 600)]):
        t = t_of(0.085)
        buzz = sum(np.sin(2 * np.pi * f0 * h * t) / h for h in range(1, 9))
        form = sum(np.sin(2 * np.pi * f0 * h * t) * np.exp(-((f0 * h - vowel) / 260.0) ** 2) for h in range(1, 12))
        syl = (0.35 * buzz + form) * np.sin(np.pi * t / 0.085) ** 0.7
        place(x, syl, k * 0.11)
    out["talk"] = (lowpass(x, 0.35), 0.4)
    # the market
    x = np.zeros(int(SR * 1.3)); place(x, bell(hz(88), 1.2, 3.0), 0.0); place(x, bell(hz(93), 1.1, 3.0), 0.16, 0.8)
    out["shop"] = (x, 0.45)
    x = np.zeros(int(SR * 0.6)); place(x, clink(2800), 0.0); place(x, clink(3600), 0.05, 0.8); place(x, bell(hz(91), 0.5, 7.0), 0.08, 0.6)
    out["buy"] = (x, 0.5)
    x = np.zeros(int(SR * 0.9)); place(x, swish(0.3, 0.3, 0.9, 1.0) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 38 * t_of(0.3)))), 0.0)
    place(x, run([81, 85, 88], 0.05, lambda f: bell(f, 0.5, 6.0), 0.5), 0.26, 0.6)
    out["pack"] = (x, 0.5)
    # the big moments
    x = run([62, 66, 69, 74, 78, 81, 86], 0.09, lambda f: add(pluck(f, 1.2), 0.5 * bell(f * 2, 1.0)), 2.0)
    for k, m in enumerate([86, 90, 93]):
        place(x, bell(hz(m), 1.8, 2.5), 0.72 + k * 0.02, 0.6)
    place(x, out["coins"][0], 0.9, 0.5)
    out["house"] = (x, 0.6)
    out["over"] = (run([74, 72, 69, 65, 62], 0.24, lambda f: bell(f, 1.4, 3.0), 1.6, [1.0, 0.9, 0.85, 0.8, 0.9]), 0.5)
    fwd = run([86, 81, 78, 74, 69, 66, 62], 0.07, lambda f: bell(f, 0.9, 4.0), 1.0)
    x = np.concatenate([fwd[::-1][-int(SR * 0.7):], run([62, 69, 74, 81], 0.06, lambda f: add(pluck(f, 1.0), 0.5 * bell(f * 2, 1.0)), 1.2)])
    out["minus21"] = (x, 0.55)
    return out


if __name__ == "__main__":
    made = [save(name, x, peak) for name, (x, peak) in sounds().items()]
    print(len(made), "sounds:", ", ".join("gt_" + m for m in made))
