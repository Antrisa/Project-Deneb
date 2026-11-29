"""Small synth kit for tools/el_sounds.py (29 Nov 2026). Everything is made from sines and filtered noise;
nothing is sampled. Needs numpy, scipy and ffmpeg."""
import numpy as np, subprocess
from scipy.signal import butter, sosfilt

SR = 44100


def t_(dur):
    return np.arange(int(SR * dur)) / SR


def env_exp(dur, decay, attack=0.002):
    t = t_(dur)
    a = np.clip(t / max(attack, 1e-5), 0, 1)
    a = a * a * (3 - 2 * a)  # smooth attack
    return a * np.exp(-t / decay)


def sweep(f0, f1, dur, curve=4.0):
    """Frequency gliding from f0 to f1 (exponential-ish)."""
    t = t_(dur)
    k = 1 - np.exp(-curve * t / dur)
    k /= (1 - np.exp(-curve)) if curve else 1
    return f0 + (f1 - f0) * k


def osc(freq, dur=None, phase=0.0):
    f = np.full(int(SR * dur), float(freq)) if np.isscalar(freq) else freq
    return np.sin(2 * np.pi * np.cumsum(f) / SR + phase)


def noise(dur, rng):
    return rng.standard_normal(int(SR * dur))


def bp(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo, hi], 'band', fs=SR, output='sos'), x)


def lp(x, f, order=2):
    return sosfilt(butter(order, f, 'low', fs=SR, output='sos'), x)


def hp(x, f, order=2):
    return sosfilt(butter(order, f, 'high', fs=SR, output='sos'), x)


def sweep_lp(x, f0, f1, curve=3.0, block=256):
    """Lowpass whose cutoff glides from f0 to f1 (block-wise)."""
    out = np.zeros_like(x)
    n = len(x)
    fs = sweep(f0, f1, n / SR, curve)
    zi = None
    for i in range(0, n, block):
        f = np.clip(fs[min(i, n - 1)], 30, SR / 2 - 200)
        sos = butter(2, f, 'low', fs=SR, output='sos')
        if zi is None:
            zi = np.zeros((sos.shape[0], 2))
        out[i:i + block], zi = sosfilt(sos, x[i:i + block], zi=zi)
    return out


def sweep_bp(x, f0, f1, q=1.5, curve=3.0, block=256):
    out = np.zeros_like(x)
    n = len(x)
    fs = sweep(f0, f1, n / SR, curve)
    zi = None
    for i in range(0, n, block):
        f = np.clip(fs[min(i, n - 1)], 40, SR / 2 - 2000)
        lo, hi = f / (1 + 1 / (2 * q)), f * (1 + 1 / (2 * q))
        sos = butter(1, [lo, hi], 'band', fs=SR, output='sos')
        if zi is None:
            zi = np.zeros((sos.shape[0], 2))
        out[i:i + block], zi = sosfilt(sos, x[i:i + block], zi=zi)
    return out


def pad(x, dur):
    n = int(SR * dur)
    return np.pad(x, (0, max(0, n - len(x))))[:n] if len(x) < n else x


def mix(*parts, dur=None):
    """parts: (signal, offset_seconds, gain)"""
    end = max(int(o * SR) + len(s) for s, o, g in parts)
    if dur:
        end = max(end, int(dur * SR))
    out = np.zeros(end)
    for s, o, g in parts:
        i = int(o * SR)
        out[i:i + len(s)] += g * s
    return out


def tone(freq, dur, decay, attack=0.003, harm=((1, 1.0),), detune=0.0):
    t = t_(dur)
    e = env_exp(dur, decay, attack)
    y = np.zeros(len(t))
    for h, a in harm:
        f = freq * h if np.isscalar(freq) else freq * h
        y += a * osc(f, dur) * (np.exp(-t * (h - 1) * 6) if h > 1 else 1)
        if detune:
            y += a * 0.5 * osc(f * (1 + detune), dur)
    return y * e


def reverb(x, rng, size=0.6, wet=0.25, damp=3000, predelay=0.012):
    n = int(SR * size)
    ir = rng.standard_normal(n) * np.exp(-t_(size) * 6.9 / size)
    ir = lp(ir, damp)
    ir[: int(predelay * SR)] = 0
    ir /= np.sqrt((ir ** 2).sum()) + 1e-9
    from scipy.signal import fftconvolve
    w = fftconvolve(x, ir)[: len(x) + n]
    dry = np.pad(x, (0, len(w) - len(x)))
    return dry + wet * w * 0.5


def fade(x, fin=0.002, fout=0.02):
    x = x.copy()
    a, b = int(fin * SR), int(fout * SR)
    if a:
        x[:a] *= np.linspace(0, 1, a)
    if b:
        x[-b:] *= np.linspace(1, 0, b) ** 2
    return x


def trim(x, thresh_db=-60):
    pk = np.abs(x).max() + 1e-12
    idx = np.where(np.abs(x) > pk * 10 ** (thresh_db / 20))[0]
    return x[: idx[-1] + 1] if len(idx) else x


def norm(x, peak_db=-6.0):
    return x / (np.abs(x).max() + 1e-12) * 10 ** (peak_db / 20)


def softclip(x, drive=1.5):
    return np.tanh(x * drive) / np.tanh(drive)


def loud(x):
    """rough loudness: K-ish weighting (hp 100 Hz + shelf) then gated RMS in dB"""
    y = hp(x, 80)
    b = int(0.4 * SR)
    if len(y) < b:
        y = np.pad(y, (0, b - len(y)))
    blocks = [np.mean(y[i:i + b] ** 2) for i in range(0, len(y) - b + 1, b // 4)]
    blocks = [v for v in blocks if v > 1e-7] or [1e-9]
    return 10 * np.log10(np.mean(blocks)) - 0.691


def write(path, x, fmt='ogg'):
    x = np.clip(x, -1, 1).astype(np.float32)
    args = ['ffmpeg', '-y', '-v', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-']
    if path.endswith('.ogg'):
        args += ['-c:a', 'libvorbis', '-q:a', '6']
    elif path.endswith('.mp3'):
        args += ['-c:a', 'libmp3lame', '-b:a', '192k']
    subprocess.run(args + [path], input=x.tobytes(), check=True)
