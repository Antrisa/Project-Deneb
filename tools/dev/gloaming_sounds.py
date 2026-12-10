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
10 Dec (Zachary: "some magicy sounding stuff, games like balatro and gambonaza have very mesmorizing sounds"): the
magic ones now ring out in a small hall (hall()), and there are more:
  hover                               a glass tick as the pointer finds a button
  tick                                the gold counter rolling (the game raises its pitch as it climbs)
  patron                              a patron paying in: a chime and a shimmer (pitched up for each one in a row)
  shuffle, arrive                     the deck riffled for a game; a new dealer sitting down (whoosh, harp, gong)
  glamour, reroll, sell, sparkle      a card changed by a charm; the market restocked; something sold; fairy dust
and the dealers' voices: four kinds of babble, six syllables each, written as audio/gt_v_<kind>_<1..6>.ogg (main.gd
plays a random take): chime (bright and bell-like), reed (nasal, sing-song), hum (low and throaty) and whisper
(breath). The game strings a few together for each line, one syllable for every few letters.
Run from the repo root: python3 -I tools/dev/gloaming_sounds.py   (needs numpy, scipy and ffmpeg)
"""
import os, subprocess, wave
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


def hall(x, sec=1.6, mix=0.35, seed=3):
    """A small, bright hall: the dry sound plus a decaying noise tail convolved onto it (a longer file)."""
    r = np.random.default_rng(seed)
    n = int(SR * sec); t = np.arange(n) / SR
    ir = r.uniform(-1, 1, n) * np.exp(-6.9 * t / sec)
    ir = lowpass(ir, 0.35); ir[:int(0.01 * SR)] = 0
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    m = len(x) + n
    wet = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m)
    out = wet * mix * 2.5; out[:len(x)] += x
    return out


def shimmer(sec, lo, hi, n=14, seed=5):
    """A run of tiny random bells climbing (or falling) from lo to hi midi: fairy dust."""
    r = np.random.default_rng(seed)
    x = np.zeros(int(SR * (sec + 0.6)))
    for k in range(n):
        m = lo + (hi - lo) * k / max(1, n - 1) + float(r.uniform(-1.5, 1.5))
        place(x, bell(hz(m), 0.5, 9.0), sec * k / n + float(r.uniform(0, 0.02)), float(r.uniform(0.35, 0.8)))
    return x


VOWELS = [(800, 1200), (500, 1900), (300, 2300), (520, 900), (330, 800), (650, 1700)]


def syllable(f0, vowel, kind, sec, seed):
    """One syllable of fae babble: a consonant tick, then a voiced (or breathed) vowel that slides in pitch."""
    r = np.random.default_rng(seed)
    t = t_of(sec)
    glide = f0 * (1 + float(r.uniform(-0.12, 0.12)) * t / sec)
    if kind == "hum":
        glide = glide * (1 + 0.03 * np.sin(2 * np.pi * 28 * t))          # a little growl
    ph = 2 * np.pi * np.cumsum(glide) / SR
    f1, f2 = vowel
    v = np.zeros_like(t)
    for h in range(1, 24):
        fh = f0 * h
        if fh > 9000: break
        a = np.exp(-((fh - f1) / 160.0) ** 2) + 0.7 * np.exp(-((fh - f2) / 220.0) ** 2) + 0.12 / h
        if kind == "reed":
            a *= 1.5 if h % 2 else 0.35                                    # hollow, nasal
            a += 0.4 * np.exp(-((fh - 2600) / 300.0) ** 2)
        v += a * np.sin(h * ph)
    if kind == "chime":
        v = 0.6 * v + 0.9 * np.sin(2 * ph) * np.exp(-9 * t) + 0.3 * np.sin(2 * np.pi * 3.01 * f0 * t) * np.exp(-14 * t)
    if kind == "whisper":
        nz = r.uniform(-1, 1, len(t))
        X = np.fft.rfft(nz); fr = np.fft.rfftfreq(len(t), 1 / SR)
        X *= np.exp(-((fr - f1 * 1.2) / 260.0) ** 2) + 0.8 * np.exp(-((fr - f2 * 1.1) / 380.0) ** 2) + 0.15 * np.exp(-((fr - 5500) / 1500.0) ** 2)
        v = np.fft.irfft(X, len(t)) * 18 + 0.12 * v / (np.abs(v).max() + 1e-9)
    shape = np.sin(np.pi * np.minimum(1.0, t / sec)) ** 0.6
    v = v * shape / (np.abs(v).max() + 1e-9)
    onset = int(r.integers(0, 3))                                          # t, k or s, or straight in
    lead = np.zeros(0)
    if onset == 1:
        lead = highpass(noise(0.014), 0.5) * np.exp(-260 * t_of(0.014)) * 0.6
    elif onset == 2:
        lead = highpass(noise(0.045), 0.7) * np.sin(np.pi * t_of(0.045) / 0.045) * 0.25
    return np.concatenate([lead, v])


VOICES = {   # kind: (f0 range, syllable length)
    "chime": ((430, 620), 0.085),
    "reed": ((260, 360), 0.095),
    "hum": ((120, 175), 0.11),
    "whisper": ((180, 260), 0.1),
}


def save_take(name, x, peak=0.5):
    """An .ogg take, audio/<name>.ogg (main.gd picks one of a name's takes at random)."""
    x = x - np.mean(x)
    x = x / (np.abs(x).max() + 1e-9) * peak
    fo = min(len(x) // 3, int(SR * 0.01)); x[-fo:] *= np.linspace(1, 0, fo)
    tmp = os.path.join(ROOT, "audio", name + ".tmp.wav")
    with wave.open(tmp, "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "5", os.path.join(ROOT, "audio", name + ".ogg")], check=True)
    os.remove(tmp)


def voices():
    made = []
    for kind, ((lo, hi), sec) in VOICES.items():
        for k in range(6):
            r = np.random.default_rng(k * 97 + sum(map(ord, kind)))
            f0 = float(r.uniform(lo, hi))
            x = syllable(f0, VOWELS[(k * 5 + len(kind)) % len(VOWELS)], kind, sec * float(r.uniform(0.85, 1.2)), k * 31 + len(kind))
            x = hall(lowpass(x, 0.5), 0.5, 0.18, k)
            save_take("gt_v_%s_%d" % (kind, k + 1), x, 0.45 if kind != "whisper" else 0.4)
            made.append("gt_v_%s_%d" % (kind, k + 1))
    return made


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
    # 10 Dec: the newer ones
    out["hover"] = (add(clink(5200, 0.06) * 0.6, bell(hz(100), 0.15, 30.0) * 0.4), 0.3)
    out["tick"] = (add(clink(3000, 0.05), bell(hz(96), 0.08, 40.0) * 0.5), 0.4)
    x = np.zeros(int(SR * 0.9)); place(x, bell(hz(84), 0.8, 4.5), 0.0); place(x, bell(hz(91), 0.8, 4.5), 0.03, 0.7)
    place(x, shimmer(0.3, 91, 103, 8, 7), 0.04, 0.5)
    out["patron"] = (hall(x, 1.2, 0.3), 0.5)
    x = np.zeros(int(SR * 0.95))
    at = 0.0
    for k in range(26):                                   # the riffle: ticks speeding up, then the bridge
        place(x, highpass(noise(0.012), 0.4) * np.exp(-300 * t_of(0.012)), at, float(rng.uniform(0.4, 0.9)))
        at += 0.024 - k * 0.0005
    place(x, swish(0.3, 0.03, 0.25, 0.7), at - 0.05); place(x, lowpass(noise(0.03), 0.3) * np.exp(-80 * t_of(0.03)), at + 0.22, 0.9)
    out["shuffle"] = (x, 0.45)
    x = np.zeros(int(SR * 2.6))
    rev = swish(0.8, 0.01, 0.2, 1.0) * np.linspace(0.2, 1.0, int(SR * 0.8)) ** 2
    place(x, rev, 0.0, 0.6)
    place(x, run([62, 65, 69, 72, 74, 77, 81, 84, 86, 89], 0.045, lambda f: pluck(f, 1.2, 2.0), 1.2), 0.55, 0.7)
    t = t_of(2.0); gong = sum(np.sin(2 * np.pi * hz(38) * r_ * t) * np.exp(-(1.2 + r_) * t) / r_ for r_ in (1.0, 2.31, 3.6, 5.1))
    place(x, gong * np.minimum(1.0, t / 0.01), 0.8, 0.8); place(x, shimmer(0.6, 96, 84, 12, 9), 0.85, 0.45)
    out["arrive"] = (hall(x, 2.2, 0.35), 0.55)
    x = np.zeros(int(SR * 1.0))
    t = t_of(0.7); sw = np.sin(2 * np.pi * np.cumsum(500 + 1800 * (t / 0.7)) / SR) * np.sin(np.pi * t / 0.7) * 0.25
    place(x, sw * (1 + 0.5 * np.sin(2 * np.pi * 11 * t)), 0.0); place(x, shimmer(0.55, 79, 98, 12, 11), 0.05, 0.6)
    place(x, bell(hz(93), 0.6, 5.0), 0.6, 0.6)
    out["glamour"] = (hall(x, 1.4, 0.35), 0.5)
    x = np.zeros(int(SR * 0.8))
    for k, m in enumerate([86, 88, 91, 93, 95, 98, 100, 103]):
        place(x, bell(hz(m), 0.3, 12.0), k * 0.035, 0.6)
    place(x, swish(0.35, 0.1, 0.6, 0.5), 0.0); place(x, bell(hz(98), 0.6, 5.0), 0.3, 0.7)
    out["reroll"] = (hall(x, 1.0, 0.25), 0.45)
    x = np.zeros(int(SR * 0.9)); place(x, out["coins"][0][:int(SR * 0.4)], 0.0, 0.8); place(x, shimmer(0.4, 96, 80, 9, 13), 0.1, 0.5)
    out["sell"] = (hall(x, 1.0, 0.25), 0.45)
    out["sparkle"] = (hall(shimmer(0.5, 93, 105, 10, 17), 1.2, 0.35), 0.4)
    # the older magic ones, in the same hall
    for name in ["win", "twentyone", "lose", "spell", "ward", "shop", "house", "over", "minus21", "pack"]:
        snd, pk = out[name]
        out[name] = (hall(snd, 1.6, 0.3), pk)
    return out


if __name__ == "__main__":
    made = [save(name, x, peak) for name, (x, peak) in sounds().items()]
    print(len(made), "sounds:", ", ".join("gt_" + m for m in made))
    takes = voices()
    print(len(takes), "voice takes:", ", ".join(takes))
