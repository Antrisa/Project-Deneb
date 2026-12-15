"""Make the V wheel's little station radio calls with only the standard library."""
import math
from pathlib import Path
import struct
import wave

RATE = 24000
AUDIO = Path(__file__).resolve().parents[2] / "audio"
# Each chirp is (start ms, length ms, first and last MIDI note, relative level).
CALLS = {
    "surprise": [(0, 72, 65, 82, .85), (84, 150, 85, 82, .8)],
    "question": [(0, 123, 64, 62, .75), (118, 206, 66, 77, 1)],
    "love": [(0, 259, 69, 69, .75), (76, 306, 76, 76, .6), (150, 364, 81, 81, .56)],
    "joy": [(0, 100, 72, 75, .82), (75, 83, 76, 78, .99), (146, 180, 83, 84, .8)],
    "sad": [(0, 205, 70, 67, .81), (157, 321, 65, 58, .79)],
    "frustrated": [(0, 133, 50, 45, 1), (114, 150, 52, 44, .94), (248, 112, 49, 41, .7)],
    "hello": [(0, 134, 67, 73, .84), (111, 205, 76, 74, 1)],
    "ready": [(0, 85, 64, 64, .94), (86, 169, 76, 76, .82)],
    "no": [(0, 111, 63, 60, .95), (130, 150, 61, 55, .95)],
    "wait": [(0, 102, 71, 71, .79), (189, 119, 71, 71, .79)],
    "help": [(0, 112, 69, 77, 1), (135, 100, 69, 77, .97), (262, 189, 76, 74, .85)],
    "follow": [(0, 119, 62, 67, .72), (116, 92, 69, 72, .87), (228, 165, 70, 76, .9)],
    "cute": [(0, 104, 78, 85, .75), (137, 126, 81, 86, .8), (235, 157, 84, 77, .62)],
}


def synth(name, notes):
    pcm = [0.] * int((max(s + n for s, n, *_ in notes) + 75) * RATE / 1000)
    bell = name in ("love", "ready", "wait")
    rough = name in ("frustrated", "no")
    for start, duration, lo, hi, level in notes:
        phase = 0.
        size = round(duration * RATE / 1000)
        for i in range(size):
            u = i / size
            t = i / RATE
            note = lo + (hi - lo) * u * (2 - u)
            note += (.85 if rough else .14) * math.sin(math.tau * t * (31 if rough else 6))
            phase += math.tau * (440 / RATE) * 2 ** ((note - 69) / 12)
            body = math.sin(phase + (.37 if rough else .09) * math.sin(phase * 2))
            overtone = math.sin(phase * (3.01 if bell else 2))
            tap = .14 * math.sin(phase * 4.1) * math.exp(-86 * t)
            sound = .8 * body + (.27 if rough else .15) * overtone + tap
            attack = min(1, t / .006)
            release = (1 - u) ** (2 if bell else .8)
            val = sound * level * attack * release
            at = start * RATE // 1000 + i
            pcm[at] += val
            pcm[at + RATE * 52 // 1000] += .085 * val
    gain = .39 / max(abs(x) for x in pcm)
    return struct.pack("<%dh" % len(pcm), *(round(x * gain * 32767) for x in pcm))


if __name__ == "__main__":
    for name, notes in CALLS.items():
        with wave.open(str(AUDIO / f"emote_{name}.wav"), "wb") as f:
            f.setparams((1, 2, RATE, 0, "NONE", "NONE"))
            f.writeframes(synth(name, notes))
