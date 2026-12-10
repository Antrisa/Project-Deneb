import subprocess, sys, numpy as np
src=sys.argv[1]; first=float(sys.argv[2])
def load(sr, ch):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", src, "-f", "s16le", "-ac", str(ch), "-ar", str(sr), "-"], capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.int16).astype(np.float32).reshape(-1, ch) / 32768
SR = 11025; hop = 256; n = 1024
x = load(SR, 1)[:, 0]
S = np.abs(np.fft.rfft(np.lib.stride_tricks.sliding_window_view(x, n)[::hop] * np.hanning(n), axis=1))
edges = np.unique(np.round(np.geomspace(2, S.shape[1] - 1, 41)).astype(int))
F = np.log1p(30 * np.stack([S[:, a:b].mean(axis=1) for a, b in zip(edges[:-1], edges[1:])], axis=1))
fps = SR / hop; W = int(6 * fps)
flux = np.maximum(0, np.diff(np.log1p(20 * S), axis=0)).sum(axis=1); flux -= flux.mean()
ac = np.correlate(flux, flux, "full")[len(flux) - 1:]
def comb(bpm):
    lags = np.arange(1, 97) * (60.0 / bpm) * fps; lags = lags[lags < len(ac) - 2]
    i = np.floor(lags).astype(int); f = lags - i
    return float((ac[i] * (1 - f) + ac[i + 1] * f).sum())
grid = np.arange(100.0, 116.0, 0.01); bpm = float(grid[int(np.argmax([comb(g) for g in grid]))]); bar = 240.0 / bpm
FS = 16000; mono = load(FS, 1)[:, 0]
print("bpm %.2f, song %.1f s" % (bpm, len(x) / SR))
for bars in (24, 32, 40, 48, 56, 64, 72):
    best = (1e9, 0, 0)
    for L in range(int(round(bars * bar * fps)) - 3, int(round(bars * bar * fps)) + 4):
        if L + W + int((first + 10) * fps) >= len(F): continue
        d = np.linalg.norm(F[:-L] - F[L:], axis=1); m = np.convolve(d, np.ones(W) / W, "valid")
        lo, hi = int(first * fps), len(m) - int(9 * fps)
        if hi <= lo: continue
        k = lo + int(np.argmin(m[lo:hi]))
        if m[k] < best[0]: best = (float(m[k]), k, L)
    if best[0] > 1e8: continue
    score, k, L = best
    a = int(k / fps * FS); b0 = int((k + L) / fps * FS); win = int(1.5 * FS); reach = int(0.05 * FS)
    ref = mono[a:a + win] - mono[a:a + win].mean()
    c = [float(np.dot(ref, mono[b0 + o:b0 + o + win])) / (np.linalg.norm(ref) * np.linalg.norm(mono[b0 + o:b0 + o + win]) + 1e-9) for o in range(-reach, reach + 1)]
    o = int(np.argmax(c)) - reach
    print("  %d bars: start %.2f s, length %.2f s, match %.2f, waveform corr %.2f (nudge %.1f ms)" % (bars, k / fps, L / fps + o / FS, score, max(c), 1000 * o / FS))
