"""Cut the loop found by scan.py: line the join up on the beat (the onset pattern after the end against the pattern
at the start), then blend a quarter of a second of what followed the end into the start. cut.py in out start length"""
import os, subprocess, sys, numpy as np
src, out, start, length = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4])
def load(sr, ch):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", src, "-f", "s16le", "-ac", str(ch), "-ar", str(sr), "-"], capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.int16).astype(np.float32).reshape(-1, ch) / 32768
FS = 48000; y = load(FS, 2); mono = y.mean(axis=1)
hop = 96; n = 1024                                    # onsets every 2 ms
def onsets(i0, sec):
    seg = mono[i0:i0 + int(sec * FS) + n]
    S = np.abs(np.fft.rfft(np.lib.stride_tricks.sliding_window_view(seg, n)[::hop] * np.hanning(n), axis=1))
    f = np.maximum(0, np.diff(np.log1p(30 * S), axis=0)).sum(axis=1)
    return f - f.mean()
a = int(start * FS); b0 = int((start + length) * FS); reach = 40                    # +-80 ms
ref = onsets(a, 8.0)
far = onsets(b0 - reach * hop, 8.0 + 2 * reach * hop / FS)
c = [float(np.dot(ref, far[k:k + len(ref)]) / (np.linalg.norm(ref) * np.linalg.norm(far[k:k + len(ref)]) + 1e-9)) for k in range(2 * reach + 1)]
k = int(np.argmax(c)); b = b0 + (k - reach) * hop
fade = int(0.25 * FS)
loop = y[a:b].copy()
t = np.linspace(0, np.pi / 2, fade)[:, None]
loop[:fade] = y[a:a + fade] * np.sin(t) + y[b:b + fade] * np.cos(t)
tmp = out + ".raw"; (np.clip(loop, -1, 1) * 32767).astype(np.int16).tofile(tmp)
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(FS), "-ac", "2", "-i", tmp, "-c:a", "libvorbis", "-q:a", "5", out], check=True)
os.remove(tmp)
print("%s: %.2f s from %.2f s; beats line up at %.2f (shift %.0f ms); level %.3f; %d KB" % (os.path.basename(out), (b - a) / FS, start, max(c), 1000 * (k - reach) * hop / FS,
      float(np.sqrt((loop ** 2).mean())), os.path.getsize(out) // 1024))
