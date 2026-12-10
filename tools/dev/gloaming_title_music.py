"""The Gloaming Table's title music (10 Dec; Zachary: "we need a game start screen with that new music build up like
balatro has a cool intro animation and title screen").

Takes the table theme loop (audio/music/gloaming_table_main.ogg, Suno's take on Claude's tune, 48 bars at about
107 bpm) and puts a six-bar build in front of it: the loop's own last four bars (they lead straight into its first
bar), heard first as if through a closed door, opening up and swelling, with a rising wash of noise and a drum roll
that tightens over the last bar. On the downbeat of the loop a hit lands: a deep boom, a crash and a fall of bells.
The title card lands on that hit (scripts/arcade_cards.gd TITLE_HIT).

Writes audio/music/gloaming_table_title.ogg: the build, the whole loop (the hit over its first two bars), then those
two bars again, clean. scripts/music_director.gd goes round again from two bars after the hit (LOOP_FROM, printed
below), so the build and the hit play once.

    python3 tools/dev/gloaming_title_music.py
"""
import os, subprocess, numpy as np
from scipy.signal import butter, sosfilt

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
SRC = os.path.join(ROOT, "audio/music/gloaming_table_main.ogg")
OUT = os.path.join(ROOT, "audio/music/gloaming_table_title.ogg")
FS = 48000
BARS = 6

raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", SRC, "-f", "s16le", "-ac", "2", "-ar", str(FS), "-"],
                     capture_output=True, check=True).stdout
loop = np.frombuffer(raw, dtype=np.int16).astype(np.float32).reshape(-1, 2) / 32768
bar = len(loop) / 48.0                                    # the loop is 48 bars (samples a bar)
n = int(round(bar * BARS))
beat = bar / 4.0 / FS                                     # seconds a beat
rng = np.random.default_rng(21)
t = np.arange(n) / FS
k = np.arange(n) / n                                      # 0 -> 1 over the build

# 1. the tail, through a door that opens: a low-pass that sweeps from 220 Hz to wide open, in short blocks with
#    overlapping fades so the sweep is smooth
tail = loop[-n:].copy()
block = 2048
hopb = block // 2
win = np.hanning(block)[:, None]
swept = np.zeros_like(tail)
norm = np.zeros((n, 1))
for s in range(0, n, hopb):
    e = min(n, s + block)
    seg = np.zeros((block, 2), np.float32)
    lo = max(0, s - 4096)                                 # (run the filter in from a little earlier: no clicks)
    pre = tail[lo:e]
    cut = 160.0 * (14000.0 / 160.0) ** (min(1.0, (s / n) ** 1.8))
    sos = butter(4, min(cut, FS * 0.45), btype="low", fs=FS, output="sos")
    y = sosfilt(sos, pre, axis=0)[s - lo:]
    seg[:e - s] = y
    swept[s:e] += (seg * win)[:e - s]
    norm[s:e] += win[:e - s]
swept /= np.maximum(norm, 1e-3)
gain = 10 ** ((-44.0 + 41.0 * k ** 0.8) / 20.0)          # a fade in from near silence (Balatro-like), up to -3 dB
build = swept * gain[:, None]

# 2. a rising wash: noise through a band that climbs, swelling to the hit
noise = rng.standard_normal((n, 2)).astype(np.float32)
wash = np.zeros_like(noise)
for s in range(0, n, hopb):
    e = min(n, s + block)
    lo = max(0, s - 4096)
    c = 400.0 * (9000.0 / 400.0) ** (s / n)
    sos = butter(2, [c * 0.7, min(c * 1.4, FS * 0.45)], btype="band", fs=FS, output="sos")
    y = sosfilt(sos, noise[lo:e], axis=0)[s - lo:]
    seg = np.zeros((block, 2), np.float32); seg[:e - s] = y
    wash[s:e] += (seg * win)[:e - s]
wash /= np.maximum(norm, 1e-3)
build += wash * (0.02 + 0.22 * k ** 3)[:, None]


# 3. a drum roll on a low tom and a snare: quarter notes, then eighths, then sixteenths, then thirty-seconds
def hit(length, tone, snap, seed):
    r = np.random.default_rng(seed)
    m = int(length * FS); tt = np.arange(m) / FS
    body = np.sin(2 * np.pi * tone * tt * (1 + 0.5 * np.exp(-tt * 40))) * np.exp(-tt * 18)
    sn = r.standard_normal(m) * np.exp(-tt * 30) * snap
    sn = sosfilt(butter(2, 1800, btype="high", fs=FS, output="sos"), sn)
    return (body + sn).astype(np.float32)


roll = np.zeros(n, np.float32)
steps = []
for b in range(BARS * 4):                                 # each beat of the build
    if b < 8:
        continue                                          # (the first two bars: no drums, just the fade in)
    per = 1 if b < 16 else (2 if b < 20 else (4 if b < 22 else 8))
    for j in range(per):
        steps.append((b + j / per) * beat)
for i, at in enumerate(steps):
    a = int(at * FS)
    v = 0.25 + 0.75 * (at / (n / FS)) ** 2
    h = hit(0.25, 150.0 if (i % 2 == 0) else 190.0, 0.5 + 0.5 * v, i) * v
    e = min(n, a + len(h)); roll[a:e] += h[:e - a]
build += np.stack([roll * 0.32, roll * 0.28], axis=1)

# 4. the hit, laid over the loop's first bar: a deep boom, a crash, and a fall of bells
m = int(round(bar * 2))
tt = np.arange(m) / FS
boom = np.sin(2 * np.pi * (55 * tt + 60 * (1 - np.exp(-tt * 12)) / 12)) * np.exp(-tt * 2.6)
crash = sosfilt(butter(2, 3000, btype="high", fs=FS, output="sos"), rng.standard_normal(m)) * np.exp(-tt * 1.8)
bells = np.zeros(m)
for j in range(14):
    f = 440.0 * 2 ** ((86 - j * 2.5 - 69) / 12)          # down from high D
    a = int(j * 0.07 * FS)
    tb = np.arange(m - a) / FS
    bells[a:] += np.sin(2 * np.pi * f * tb) * np.exp(-tb * 3.5) * (0.6 - j * 0.03)
impact = (boom * 0.55 + crash * 0.16 + bells * 0.12).astype(np.float32)
# a hall on the hit
ir_n = int(2.2 * FS); ti = np.arange(ir_n) / FS
ir = rng.uniform(-1, 1, ir_n) * np.exp(-6.9 * ti / 2.2); ir /= np.sqrt(np.sum(ir ** 2))
mm = m + ir_n
wet = np.fft.irfft(np.fft.rfft(impact, mm) * np.fft.rfft(ir, mm), mm)[:m]
impact = impact + 0.35 * wet.astype(np.float32)

body = loop.copy()
body[:m] += np.stack([impact, impact * 0.96], axis=1)[:len(body[:m])]
# the loop's first two bars again, clean, at the end: the song goes round from just after the hit, so the hit and
# the build play only once
song = np.concatenate([build, body, loop[:m]])
knee = 0.85                                              # soft-limit the peaks (the loop keeps its own level)
over = np.abs(song) > knee
song[over] = np.sign(song[over]) * (knee + (1 - knee) * np.tanh((np.abs(song[over]) - knee) / (1 - knee)))

tmp = OUT + ".raw"
(np.clip(song, -1, 1) * 32767).astype(np.int16).tofile(tmp)
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(FS), "-ac", "2", "-i", tmp,
                "-c:a", "libvorbis", "-q:a", "5", OUT], check=True)
os.remove(tmp)
print("LOOP_FROM %.3f" % ((n + m) / FS))
print("build %.3f s (%d bars at %.2f bpm), song %.2f s, %d KB" % (n / FS, BARS, 240.0 / bar * FS, len(song) / FS,
                                                                    os.path.getsize(OUT) // 1024))


# The title's chime (audio/gt_ding.wav): a glassy bell on D5, the theme's key note. The title plays it at the pitch
# of each note it needs (up the D minor pentatonic: D F G A C) as cards arrive and the sigil draws itself.
def ding():
    import wave
    sr = 44100
    sec = 2.2
    tt = np.arange(int(sr * sec)) / sr
    f0 = 587.33
    x = np.zeros_like(tt)
    for mult, amp, dec in ((1.0, 1.0, 2.6), (2.0, 0.45, 4.0), (3.01, 0.22, 6.0), (4.2, 0.12, 9.0), (5.43, 0.06, 12.0)):
        x += amp * np.sin(2 * np.pi * f0 * mult * tt) * np.exp(-tt * dec)
    x *= np.minimum(1.0, tt / 0.002)                     # a hard but click-free strike
    x += 0.15 * np.sin(2 * np.pi * f0 * 0.5 * tt) * np.exp(-tt * 3.0)   # a soft body an octave down
    r = np.random.default_rng(4)
    n = int(1.6 * sr); ti = np.arange(n) / sr
    ir = r.uniform(-1, 1, n) * np.exp(-6.9 * ti / 1.6); ir /= np.sqrt(np.sum(ir ** 2))
    m = len(x) + n
    wet = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m)[:len(x)]
    y = x + 0.5 * wet
    y = y / np.abs(y).max() * 0.7
    out = os.path.join(ROOT, "audio/gt_ding.wav")
    with wave.open(out, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr)
        w.writeframes((y * 32767).astype(np.int16).tobytes())
    print("wrote", out)


ding()
