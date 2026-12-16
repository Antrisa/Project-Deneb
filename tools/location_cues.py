"""Events for Echo Landing. Generate with the same packages as soundscapes.py."""
import numpy as np
from scipy import signal

from soundscapes import RATE, OUT, TAU, band, drops, env, place, render, time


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


def songbird(rng, pattern):
    """Short conversational phrases. Slightly detuned harmonics and
    breath keep the fundamental from sounding like a synthesizer cue."""
    y = np.zeros(round(2.7*RATE))
    notes = [
        [(0, .17, 1770, 2400, -160), (.24, .21, 2270, 1610, 130),
         (.55, .17, 1750, 2040, 180), (.78, .23, 2020, 1530, -90)],
        [(0, .34, 996, 1360, 368), (.42, .15, 1430, 1740, -120),
         (.61, .16, 1380, 1830, -70), (1.21, .30, 1300, 1010, 120)],
        [(0, .11, 2130, 2780, -130), (.15, .15, 2330, 1770, -197),
         (.61, .13, 1920, 2560, 90), (.78, .13, 2060, 2470, 110)],
        [(0, .49, 580, 763, 142), (.69, .56, 773, 496, 74), (1.33, .33, 506, 477, 69)],
    ][pattern]
    for at, length, start, end, arch in notes:
        t = time(length)
        x = t / length
        freq = start + (end-start)*x + arch * np.sin(np.pi*x)
        freq += rng.uniform(.006, .02)*start*np.sin(TAU*rng.uniform(12, 26)*t)
        phase = TAU*np.cumsum(freq)/RATE
        song = np.sin(phase) + .13*np.sin(phase*2.01) + .025*np.sin(phase*3.004)
        song += .041 * band(rng, t, .91*start, end*1.81)
        air = .88 + .12*np.sin(TAU*t*20)
        place(y, .08+at, song*np.hanning(len(t))**.81*air*rng.uniform(.64, 1))
    return one_shot(y, rng, .81, .16, 4600)


def wind(rng, steam):
    u = time(3.47)
    if steam:
        a = .46 * band(rng, u, 412, 1890) + .31*band(rng, u, 1490, 4900)
        a += .26 * band(rng, u, 130, 420)
        y = a * env(u, .19, .58)
        place(y, .023, .13 * knock(rng, rng.uniform(260, 420), .021))
    else:
        y = .36 * band(rng, u, 130, 480) + .15*band(rng, u, 880, 2180)
        for i in range(119):
            v = time(rng.uniform(.019, .112))
            crinkle = band(rng, v, rng.uniform(910, 3270), 5700)*np.hanning(len(v))
            place(y, rng.random()*3.3, crinkle*rng.uniform(.02, .36))
        y *= np.hanning(len(u)) * (.69 + .12*np.sin(11*u)+.22*np.sin(5*u))
    return one_shot(y, rng, .24, .09)


def water_drop(rng, echoing):
    y = np.zeros(round((2.78 if echoing else 1.64)*RATE))
    for j in range(3 if echoing else 2):
        u = time(.18)
        freq = rng.uniform(755, 1320) if echoing else rng.uniform(280, 543)
        tone = np.sin(TAU*freq*u*(1 + (4.8 if echoing else 3.8)*u))*env(u, .002, .018)
        tap = .38 * band(rng, u, 380, 2210) * env(u, .001, .007)
        place(y, .07+j*(.61*j**.44 if echoing else .137), (tone+tap)*.53**j)
    if not echoing:
        u = time(.38)
        splash = band(rng, u, 185, 1300) + .51 * band(rng, u, 1280, 4100)
        splash += drops(rng, .38, 51, (440, 1320), .004)
        place(y, .043, .20*splash*env(u, .003, .072))
    return one_shot(y, rng, 1.72 if echoing else .18, .24 if echoing else .11)


def bustle(rng, kind):
    y = np.zeros(round(2.8*RATE))
    if kind == "service":
        # A saucer put down on the counter, then a teaspoon against a cup.
        u = time(.45)
        place(y, .09, .094 * knock(rng, 275, .019))
        place(y, .11, .056 * band(rng, u, 155, 740) * env(u, .031, .09))
        for i, at in enumerate([.14, .29, .75, 1.1]):
            f = [1720, 2740, 2940, 3000][i]*rng.uniform(.97, 1.03)
            ring = np.sin(TAU*f*u) + .62 * np.sin(TAU*f*1.26*u)
            place(y, at, .086 * ring * env(u, .0015, .043))
    elif kind == "tools":
        for j in range(3):
            place(y, .12 + .34*j + rng.uniform(0, .09),
                  .35 * knock(rng, rng.uniform(528, 647), .061, True))
        place(y, 1.48, .19*knock(rng, 193, .038))
    elif kind == "stone":
        for i, at in enumerate([.02, .27, .5, .65, .78, .82, .86]):
            f = rng.uniform(390, 840)
            place(y, at, .61**i * knock(rng, f, .025, True))
        u = time(1.46)
        place(y, .10, .096 * band(rng, u, 80, 407)*np.hanning(len(u)))
    elif kind == "transport":
        # A distant two-note platform chime over an arriving motor.
        t = time(1.9)
        whirr = np.sin(TAU * (208*t - 29*t*t)) * .049 + .092*band(rng, t, 80, 264)
        place(y, .08, whirr * np.hanning(len(t)))
        for at, freq in [(.25, 554), (.69, 415)]:
            u = time(1.7)
            bell = np.sin(TAU*freq*u) + .24*np.sin(TAU*freq*2.01*u)
            place(y, at, .45 * bell * env(u, .021, .27))
    elif kind == "relay":
        # The far wall of a pressure hall settling.
        place(y, .42, .42*knock(rng, 211, .06, True))
        place(y, .56, .32*knock(rng, 241, .055, True))
        u = time(1.8)
        place(y, .19, .17*band(rng, u, 140, 810)*np.hanning(len(u)))
    elif kind == "pages":
        for at in [.02, .54]:
            u = time(rng.uniform(.30, .47))
            page = .26*band(rng, u, 1320, 4700) +  .14*band(rng, u, 530, 850)
            place(y, at, page*np.hanning(len(u))*(1+.27*np.sin(TAU*u*24)))
        place(y, .93, .51*knock(rng, 173, .028))
    else:
        raise ValueError(kind)
    # Through a wall or across a hall the reflected sound dominates.
    y = one_shot(y, rng, .66 if kind in ("service", "pages") else 1.43, .23 if kind == "stone" else .115, 2160)
    return signal.sosfilt(signal.butter(3, 4100 if kind in ("service", "pages") else 2670, fs=RATE, output="sos"), y)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for i in range(1, 4):
        render(f"cottage_latch_{i}", passage, True, level=-26, folder=OUT.parent)
        render(f"pressure_door_{i}", passage, False, level=-28, folder=OUT.parent)
    for i in range(4):
        render(f"caller_{i+1}", songbird, i, level=-29)
    render("branches", wind, False, level=-29)
    render("vent", wind, True, level=-29)
    render("drip", water_drop, True, level=-33)
    render("ripple", water_drop, False, level=-32)
    for kind in ("service", "tools", "transport", "stone", "pages", "relay"):
        render(kind, bustle, kind, level=-30)
