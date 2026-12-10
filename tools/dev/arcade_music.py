"""Stand-in music for the two arcade cabinets (9 Dec 2026; Zachary: "we just need music for each game").
Built from plain tones, like tools/dev/madeup_sounds.py, and written as audio/music/<name>.ogg:
  arcade_belt_runner.ogg     Belt Runner: a chip tune in A minor, 138 bpm, 32 bars
  arcade_gloaming_table.ogg  The Gloaming Table: a music-box waltz in D minor, 104 bpm, 32 bars
Both loop without a seam (notes and echoes that run past the end come back in at the start).
scripts/music_director.gd names each song as <name>.mp3 first, so a real song dropped in as
audio/music/<name>.mp3 replaces the stand-in with no code change.
Run from the repo root: python3 -I tools/dev/arcade_music.py   (needs numpy and ffmpeg)
"""
import os, subprocess, wave
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SR = 44100
rng = np.random.default_rng(9)
NOTE = {"C": 0, "C#": 1, "D": 2, "Eb": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "Bb": 10, "B": 11}


def midi(name):
    return 12 * (int(name[-1]) + 1) + NOTE[name[:-1]]


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


def put(buf, x, at):
    """Add x into the loop at `at` seconds; what runs past the end wraps round to the start."""
    i = int(at * SR) % len(buf)
    n = len(buf)
    while len(x) > 0:
        k = min(len(x), n - i)
        buf[i:i + k] += x[:k]
        x = x[k:]
        i = 0


def t_of(sec):
    return np.arange(int(SR * sec)) / SR


def pulse(f, sec, duty=0.5, vol=1.0, decay=3.0):
    """A chip's square wave, built from sines so it doesn't alias."""
    t = t_of(sec)
    v = np.zeros_like(t)
    k = 1
    while k * f < 9000:
        v += np.sin(np.pi * k * duty) / k * np.cos(2 * np.pi * k * f * t)
        k += 1
    e = np.minimum(1.0, t / 0.004) * np.exp(-decay * t) * np.minimum(1.0, (sec - t) / 0.01)
    return v * e * vol


def triangle(f, sec, vol=1.0):
    t = t_of(sec)
    v = sum(((-1) ** k) * np.sin(2 * np.pi * (2 * k + 1) * f * t) / (2 * k + 1) ** 2 for k in range(6))
    return v * np.minimum(1.0, t / 0.004) * np.minimum(1.0, (sec - t) / 0.012) * vol


def hit(sec, bright, vol):
    """A drum from noise: bright 0 is a thud, 1 is a tick."""
    t = t_of(sec)
    x = rng.uniform(-1, 1, len(t))
    a = 0.04 + 0.9 * bright
    y = np.empty_like(x); v = 0.0
    for i, s in enumerate(x):
        v += (s - v) * a; y[i] = v
    return y * np.exp(-t * (18 + 60 * bright)) * vol


def kick(vol=1.0):
    t = t_of(0.16)
    return np.sin(2 * np.pi * (48 * t + 70 * (1 - np.exp(-28 * t)) / 28)) * np.exp(-20 * t) * vol


def bell(f, sec, vol=1.0):
    """A music box: a clear tone with a little glassy overtone that dies first."""
    t = t_of(sec)
    v = np.sin(2 * np.pi * f * t) * np.exp(-3.2 * t) + 0.35 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-5 * t) \
        + 0.22 * np.sin(2 * np.pi * 4.2 * f * t) * np.exp(-11 * t)
    return v * np.minimum(1.0, t / 0.003) * vol


def pluck(f, sec, vol=1.0):
    """A harp string."""
    t = t_of(sec)
    v = sum(np.sin(2 * np.pi * k * f * t) * np.exp(-(2.2 + 1.6 * k) * t) / k for k in range(1, 6))
    return v * np.minimum(1.0, t / 0.004) * vol


def pad(fs, sec, vol=1.0):
    t = t_of(sec)
    v = sum(np.sin(2 * np.pi * f * d * t + p) for f in fs for d, p in ((0.997, 0.0), (1.003, 1.3)))
    e = np.minimum(1.0, t / (sec * 0.35)) * np.minimum(1.0, (sec - t) / (sec * 0.35))
    return v * e * vol / len(fs)


def echo(buf, taps):
    """Echoes that wrap round the loop: [(seconds, level), ...]."""
    out = buf.copy()
    for sec, level in taps:
        out += np.roll(buf, int(sec * SR)) * level
    return out


def save(name, x, peak=0.7):
    x = x - np.mean(x)
    x = np.tanh(x / (np.abs(x).max() + 1e-9) * 1.4) / np.tanh(1.4) * peak      # a little soft squeeze
    tmp = os.path.join(ROOT, "audio", "music", name + ".tmp.wav")
    with wave.open(tmp, "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
    out = os.path.join(ROOT, "audio", "music", name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "4", out], check=True)
    os.remove(tmp)
    print(name, "%.1f s" % (len(x) / SR), "%d KB" % (os.path.getsize(out) // 1024))


def tune(spec):
    """'E5:2 A5:2 .:1' -> [(midi or None, length in steps), ...]"""
    out = []
    for word in spec.split():
        n, l = word.split(":")
        out.append((None if n == "." else midi(n), int(l)))
    return out


# ---------------------------------------------------------------- Belt Runner
def belt_runner():
    bpm = 138.0
    step = 60.0 / bpm / 2.0            # an eighth
    bar = step * 8
    chords = {"Am": ["A2", "A3", "C4", "E4"], "F": ["F2", "A3", "C4", "F4"], "C": ["C3", "G3", "C4", "E4"],
              "G": ["G2", "G3", "B3", "D4"], "Dm": ["D3", "A3", "D4", "F4"], "E": ["E2", "G#3", "B3", "E4"]}
    a_chords = ["Am", "F", "C", "G", "Am", "F", "C", "G"]
    b_chords = ["Dm", "Am", "E", "E", "Dm", "Am", "F", "E"]
    a_lead = ["E5:2 A5:2 G5:1 E5:1 C5:2", "F5:2 A5:2 G5:1 F5:1 C5:2", "E5:2 G5:2 C6:2 B5:1 G5:1", "D5:2 G5:2 B5:3 .:1",
              "E5:1 A5:1 C6:2 B5:1 A5:1 G5:2", "A5:3 F5:1 C5:2 F5:2", "G5:2 E5:2 G5:1 A5:1 G5:2", "B5:2 D6:2 B5:2 G5:2"]
    b_lead = ["D5:2 F5:2 A5:2 D6:2", "C6:3 A5:1 E5:4", "E5:1 G#5:1 B5:2 E6:4", "D6:2 B5:2 G#5:2 E5:2",
              "F5:2 A5:2 D6:3 C6:1", "A5:4 E5:2 C5:2", "F5:2 A5:2 C6:2 A5:2", "G#5:2 B5:2 E6:4"]
    # four sections of eight bars: the tune alone over bass, then with the arpeggio, the middle, then everything
    form = [(a_chords, a_lead, False, 0.6), (a_chords, a_lead, True, 0.8), (b_chords, b_lead, True, 0.9), (a_chords, a_lead, True, 1.0)]
    buf = np.zeros(int(bar * 32 * SR))
    lead = np.zeros_like(buf)
    for s, (cs, tunes, arp, drums) in enumerate(form):
        for b in range(8):
            at = (s * 8 + b) * bar
            notes = [midi(n) for n in chords[cs[b]]]
            for e in range(8):                                   # bass: root, root, octave, root ...
                m = notes[0] + (12 if e in (2, 6) else 0)
                put(buf, triangle(hz(m), step * 0.9, 0.34), at + e * step)
            if arp:
                for q in range(16):                              # sixteenths up the chord
                    m = notes[1 + q % 3] + (12 if q % 6 >= 3 else 0)
                    put(buf, pulse(hz(m), step * 0.5, 0.25, 0.13, 9.0), at + q * step / 2)
            pos = 0
            for m, l in tune(tunes[b]):
                if m is not None:
                    put(lead, pulse(hz(m), step * l * 0.95, 0.5, 0.3, 1.6), at + pos * step)
                pos += l
            for e in range(8):
                if e in (0, 4) or (b % 4 == 3 and e == 7):
                    put(buf, kick(0.45 * drums), at + e * step)
                if e in (2, 6):
                    put(buf, hit(0.14, 0.35, 0.5 * drums), at + e * step)
                put(buf, hit(0.04, 1.0, (0.16 if e % 2 else 0.09) * drums), at + e * step)
    buf += echo(lead, [(step * 3, 0.28), (step * 6, 0.12)])
    save("arcade_belt_runner", buf)


# ---------------------------------------------------------------- The Gloaming Table
def gloaming_table():
    bpm = 104.0
    beat = 60.0 / bpm
    step = beat / 2.0
    bar = beat * 3
    chords = {"Dm": ["D2", "F3", "A3", "D4"], "Gm": ["G2", "G3", "Bb3", "D4"], "A7": ["A2", "G3", "C#4", "E4"],
              "Bb": ["Bb2", "F3", "Bb3", "D4"], "F": ["F2", "F3", "A3", "C4"], "C": ["C3", "G3", "C4", "E4"]}
    a_chords = ["Dm", "Dm", "Gm", "A7", "Dm", "Bb", "A7", "Dm"]
    b_chords = ["F", "C", "Gm", "A7", "Bb", "F", "A7", "Dm"]
    a_lead = ["A5:2 D6:2 F6:2", "E6:1 D6:1 A5:4", "Bb5:2 D6:2 G6:2", "F6:1 E6:1 C#6:4",
              "D6:2 F6:2 A6:2", "G6:1 F6:1 D6:2 Bb5:2", "G5:2 Bb5:2 C#6:2", "D6:6"]
    b_lead = ["C6:2 F6:2 A6:2", "G6:3 E6:1 C6:2", "Bb5:2 D6:2 G6:2", "A6:2 G6:1 F6:1 E6:2",
              "D6:2 F6:2 Bb6:2", "A6:3 F6:1 C6:2", "Bb5:2 G5:2 C#6:2", "D6:4 .:2"]
    form = [(a_chords, a_lead, 0), (a_chords, a_lead, 1), (b_chords, b_lead, 1), (a_chords, a_lead, 2)]
    buf = np.zeros(int(bar * 32 * SR))
    wet = np.zeros_like(buf)
    for s, (cs, tunes, colour) in enumerate(form):
        for b in range(8):
            at = (s * 8 + b) * bar
            notes = [midi(n) for n in chords[cs[b]]]
            put(buf, pluck(hz(notes[0]), bar * 0.95, 0.5), at)                    # oom
            for k in (1, 2):                                                      # pah, pah
                for m in notes[1:]:
                    put(buf, pluck(hz(m), beat * 0.9, 0.13), at + k * beat + rng.uniform(0, 0.012))
            put(buf, pad([hz(m) for m in notes[1:]], bar * 1.25, 0.1), at)
            if colour >= 1:                                                       # a harp run up the chord
                for q in range(6):
                    m = notes[1 + q % 3] + 12 + (12 if q >= 3 else 0)
                    put(wet, pluck(hz(m), step * 1.6, 0.07), at + q * step)
            pos = 0
            for m, l in tune(tunes[b]):
                if m is not None:
                    put(wet, bell(hz(m), max(1.2, step * l * 1.5), 0.34), at + pos * step)
                    if colour == 2:                                               # the last time round: in octaves
                        put(wet, bell(hz(m + 12), 1.0, 0.1), at + pos * step)
                pos += l
            if b % 4 == 3:                                                        # a chime over the turn
                put(wet, bell(hz(notes[3] + 24), 2.0, 0.08), at + 2 * beat)
    buf += echo(wet, [(0.031, 0.35), (0.047, 0.28), (0.083, 0.22), (beat * 0.75, 0.2), (beat * 1.5, 0.1)])
    save("arcade_gloaming_table", buf)


if __name__ == "__main__":
    belt_runner()
    gloaming_table()
