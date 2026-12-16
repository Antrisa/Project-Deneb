"""Events for Echo Landing. Generate with the same packages as soundscapes.py."""
import numpy as np
from scipy import signal

from soundscapes import RATE, OUT, TAU, band, env, place, render, time


def knock(rng, root, length, metal=False):
    u = time(length * 6)
    modes = [(1, 1., 1), (1.64, .45, .71), (3.1, .28, .67), (4.9, .14, .57)]
    if metal:
        modes = [(1, 1., 1), (1.41, .64, .76), (2.77, .46, .64), (3.4, .23, .6)]
    y = sum(amp * np.sin(TAU * mult * root*u) * env(u, .001, length*decay)
            for mult, amp, decay in modes)
    return y + .79 * band(rng, u, root * .52, min(root*6, 6800))*env(u, .0005, length*.42)


def one_shot(y, rng, wet=.13, decay=.08, lowpass=3900):
    # Diffuse room tail, smoothed on the way out.
    u = time(decay * 5.5)
    tail = band(rng, u, 95, lowpass) * env(u, .008, decay)
    tail *= wet / np.linalg.norm(tail)
    y += signal.fftconvolve(y, tail)[:len(y)]
    y[:32] *= np.linspace(0., 1., 32)
    y[-1024:] *= np.linspace(1., 0., 1024)
    return y


def passage(rng, wood):
    y = np.zeros(round(.9 * RATE))
    # A small latch press at the same instant as the door starts moving.
    place(y, .015, .17 * knock(rng, rng.uniform(820, 1140), .011, True))
    place(y, .052, .24 * knock(rng, rng.uniform(320, 420), .019))
    u = time(.38)
    if wood:
        place(y, .073, .42 * knock(rng, rng.uniform(147, 177), .041))
        hinge = 355 + rng.uniform(20, 75)*np.sin(u*8) + 31*np.sin(u*114)
        phase = TAU * np.cumsum(hinge)/RATE
        turn = (.021*np.sin(phase) + .014*np.sin(phase*1.98) + .009*np.sin(phase*2.91))
        turn += .026 * band(rng, u, 240, 860)
        turn *= (.83+.25*np.sin(173*u)) * np.sin(np.pi*u/.38)**1.5
        place(y, .064, turn)
        place(y, .326, .63 * knock(rng, rng.uniform(116, 158), .043))
        place(y, .339, .27 * knock(rng, rng.uniform(211, 242), .03))
        place(y, .393, .105 * knock(rng, 720, .021, True))
    else:
        # Two leaves of a pressure door slide together and hit rubber stops.
        glide = np.sin(np.pi*u/.38)**1.32
        motor = np.sin(TAU * np.cumsum(131 + 119*glide)/RATE)
        turn = (.077*band(rng, u, 193, 642) + .048*band(rng, u, 680, 1870)
                + .043*motor + .028*band(rng, u, 1680, 4200))
        place(y, .026, turn*glide)
        place(y, .06, .086*band(rng, u, 1260, 3130) * env(u, .012, .064))
        place(y, .341, .34*knock(rng, 109, .025))
        place(y, .354, .13*knock(rng, 236, .041, True))
    return one_shot(y, rng)


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    for i in range(1, 4):
        render(f"cottage_latch_{i}", passage, True, level=-26, folder=OUT.parent)
        render(f"pressure_door_{i}", passage, False, level=-28, folder=OUT.parent)
