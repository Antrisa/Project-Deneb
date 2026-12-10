"""Find a loop by rhythm: for many start points, where later in the song does the next eight seconds' onset pattern
come round again most exactly? Prints the best few (start, length, how well the beats and the sound match)."""
import subprocess, sys, numpy as np
from scipy.signal import fftconvolve
src = sys.argv[1]; lo_s, hi_s = float(sys.argv[2]), float(sys.argv[3]); min_len = float(sys.argv[4])
raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", src, "-f", "s16le", "-ac", "1", "-ar", "24000", "-"], capture_output=True).stdout
x = np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768
FS = 24000; hop = 48; n = 512; fps = FS / hop                 # 2 ms
S = np.abs(np.fft.rfft(np.lib.stride_tricks.sliding_window_view(x, n)[::hop] * np.hanning(n), axis=1)).astype(np.float32)
env = np.maximum(0, np.diff(np.log1p(30 * S), axis=0)).sum(axis=1); env -= env.mean()
edges = np.unique(np.round(np.geomspace(2, S.shape[1] - 1, 33)).astype(int))
F = np.log1p(30 * np.stack([S[:, a:b].mean(axis=1) for a, b in zip(edges[:-1], edges[1:])], axis=1))[::10]      # 20 ms, for the sound
W = int(8 * fps); end_guard = int(12 * fps)
energy = np.sqrt(np.convolve(env ** 2, np.ones(W), "valid"))
found = []
for s in np.arange(lo_s, hi_s, 0.5):
    i = int(s * fps); ref = env[i:i + W]
    cc = fftconvolve(env, ref[::-1], "valid") / (np.linalg.norm(ref) * energy + 1e-9)
    j0 = i + int(min_len * fps); j1 = len(cc) - end_guard
    if j1 <= j0: continue
    j = j0 + int(np.argmax(cc[j0:j1]))
    a, b = i // 10, j // 10; w = int(6 * 50)
    sound = float(np.linalg.norm(F[a:a + w] - F[b:b + w], axis=1).mean())
    found.append((float(cc[j]), s, (j - i) / fps, sound))
found.sort(reverse=True)
for c, s, L, snd in found[:8]:
    print("  start %.2f s, length %.3f s: beats %.2f, sound %.2f" % (s, L, c, snd))
