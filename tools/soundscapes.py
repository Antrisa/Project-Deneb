"""Original sounds for the places in Echo Landing.

Run with NumPy, SciPy and SoundFile. Each mono point source has its own
seed. The game positions these against the listener. All long sounds are
periodic, including the modulation and the tails of individual splashes.
"""
from pathlib import Path
import zlib

import numpy as np
from scipy import signal
import soundfile as sf

RATE = 32000
TAU = np.pi * 2.0
OUT = Path(__file__).resolve().parents[1] / "audio" / "ambience"


def time(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def scale(x):
    return x / max(1.e-8, np.sqrt(np.mean(x*x)))


def band(rng, t, lo, hi, order=2):
    noise = rng.standard_normal(len(t))
    filt = signal.butter(order, [lo, hi], btype="bandpass", fs=RATE, output="sos")
    pad = min(len(t), RATE // 4)
    return scale(signal.sosfilt(filt, np.r_[noise[-pad:], noise])[pad:])


def mod(rng, t, lo, hi, speed):
    """Slowly changing independent envelopes, meeting at the loop point."""
    knots = np.hanning(11)
    a = rng.uniform(0, 1, max(5, round(speed * len(t) / RATE)))
    y = np.interp(np.arange(len(t)) * len(a) / len(t), np.arange(len(a)), a, period=len(a))
    y = signal.fftconvolve(np.r_[y[-5:], y, y[:5]], knots / knots.sum(), mode="valid")
    return lo + (hi-lo) * y


def wave(t, hz, phase=0.0):
    return np.sin(TAU * round(hz * len(t) / RATE) * t * RATE / len(t) + phase)


def place(y, at, sound):
    i = int(at * RATE) % len(y)
    n = min(len(y)-i, len(sound))
    y[i:i+n] += sound[:n]
    if n < len(sound):
        y[:len(sound)-n] += sound[n:]


def env(t, attack, decay):
    return (1-np.exp(-t/attack)) * np.exp(-t/decay)


def echo(y, wet, times):
    """A few room reflections. Roll also carries the end into the start."""
    return y + sum((wet * .74**i) * np.roll(y, round(ms * RATE / 1000))
                   for i, ms in enumerate(times))


def drops(rng, seconds, rate, pitch, length):
    # Entrained air rings up in pitch as a drop hits and collapses.
    y = np.zeros(round(seconds * RATE))
    for i in range(round(rate * seconds)):
        f = rng.uniform(*pitch)
        period = length*rng.uniform(.45, 1.65)
        t = time(period * 6)
        b = rng.uniform(.1, .7)
        wobble = np.sin(TAU * (t + b * (t - period*(1-np.exp(-t/period)))) * f)
        wobble += .22 * np.sin(TAU * f * 1.72 * t)
        wobble += .26 * rng.standard_normal(len(t))
        amp = rng.uniform(.2, 1.0)**2
        place(y, rng.random()*seconds, amp * wobble * env(t, .00065, period))
    return scale(y)


def water(rng, seconds, kind):
    t = time(seconds)
    if kind == "cascade":
        # The low, slow weight of the column and a finer broken spray.
        body = band(rng, t, 63, 212) + .88*band(rng, t, 206, 700)
        y = body * mod(rng, t, .67, 1.06, 1.2)
        y += .65 * band(rng, t, 570, 1770) * mod(rng, t, .56, 1.28, 2)
        y += .3 * band(rng, t, 1800, 5500) * mod(rng, t, .4, 1.16, 3.3)
        y += .35 * drops(rng, seconds, 360, (210, 1240), .005)
    elif kind == "brook":
        y = .5 * band(rng, t, 150, 520) * mod(rng, t, .2, 1, 1.3)
        y += .6 * band(rng, t, 480, 1950) * mod(rng, t, .28, 1, 2.6)
        y += .29 * band(rng, t, 1350, 4700) * mod(rng, t, .2, 1, 6.6)
        y += .48 * drops(rng, seconds, 142, (245, 1060), .010) * mod(rng, t, .18, 1.16, 4)
        y += .32 * drops(rng, seconds, 252, (880, 2880), .0035)
    elif kind == "jets":
        y = .39 * band(rng, t, 320, 1100) + .26 * band(rng, t, 1410, 5300)
        y += .15 * band(rng, t, 86, 280)
        y *= mod(rng, t, .4, .9, 2.7)
        y += .28 * drops(rng, seconds, 255, (930, 2390), .004)
        y += .36 * drops(rng, seconds, 95, (375, 1450), .007)
        y += .14 * drops(rng, seconds, 22, (540, 1820), .013) * mod(rng, t, .05, 1.0, 2)
        y = echo(y, .32, [23, 38, 56, 95, 117])
    elif kind == "shallows":
        # Small wavelets washing the shore, pausing and receding.
        y = .23 * band(rng, t, 139, 482)
        y += .09 * band(rng, t, 310, 1430)
        for i in range(round(seconds*.72)):
            ts = rng.uniform(1.0, 2.3)
            u = time(ts)
            soft = np.sin(np.pi*u/ts)**2
            wavelet = band(rng, u, 160, 450) + .57 * band(rng, u, 510, 1240)
            wavelet += .36 * band(rng, u, 1100, 3470) * mod(rng, u, .2, 1.25, 7)
            wavelet += .85 * drops(rng, ts, 103, (190, 810), .012)
            wavelet += .35 * drops(rng, ts, 146, (700, 2400), .005)
            place(y, i*seconds/round(seconds*.72) + rng.random()*.87, soft*wavelet*rng.uniform(.31, .63))
    elif kind == "springs":
        rumble = band(rng, t, 91, 275) * mod(rng, t, .1, .53, 1.5)
        steam = .2 * band(rng, t, 850, 3600)*mod(rng, t, .06, .9, 1.2)
        y = rumble + steam + .18 * band(rng, t, 320, 1160)
        y += .27 * drops(rng, seconds, 39, (124, 448), .014) * mod(rng, t, .1, 1, 3)
        y += .20 * drops(rng, seconds, 95, (395, 1380), .006)
        y = echo(y, .28, [27, 41, 70, 139, 170])
    else:
        raise ValueError(kind)
    return y


def hearth(rng, seconds):
    t = time(seconds)
    flame = .16 * band(rng, t, 78, 158) + .108 * band(rng, t, 181, 428)
    y = flame * mod(rng, t, .56, 1.10, 5) * mod(rng, t, .5, 1.19, 1.63)
    y += .08 * band(rng, t, 370, 1340) * mod(rng, t, .18, 1.25, 1.35)
    y += .028 * band(rng, t, 940, 4180) * mod(rng, t, .2, 1, 2.4)
    for i in range(round(seconds * 3.8)):
        at = rng.uniform(0, seconds)
        # A knot snaps once. A scattering of fine embers follows it.
        size = rng.uniform(.26, 1.0)
        d = rng.uniform(.0024, .0084)
        u = time(6*d)
        pop = band(rng, u, 210, 795) + .4*band(rng, u, 760, 3780)
        place(y, at, .49 * size * pop * env(u, .0003, d))
        for j in range(rng.integers(3, 18)):
            f = rng.uniform(790, 3290)
            u = time(.008)
            spark = np.sin(TAU * f * u * (1 + 18 * u)) + .45*rng.standard_normal(len(u))
            place(y, at + .40 * rng.beta(.7, 1.7), rng.uniform(.05, .27) * size * spark * env(u, .0001, .001))
    y = echo(y, .12, [7, 14, 28])
    return y


def machinery(rng, seconds, kind):
    t = time(seconds)
    if kind == "core":
        # Slow blades, the pulsing coolant feed, and a little bearing chatter.
        rotor = 1 + .14*wave(t, 13.64, .35*wave(t, .14)) + .12*wave(t, .76)
        y = (.68*band(rng, t, 62, 174) + .44*band(rng, t, 155, 351)) * rotor
        y += .8*wave(t, 72, .6*wave(t, .18)) + .27*wave(t, 144.2, .69*wave(t, .32))
        y += .17*band(rng, t, 375, 1080) * mod(rng, t, .30, 1.07, 2)
        y += .09*band(rng, t, 1200, 2080) * (.76+.18*wave(t, 7.18))
    elif kind == "scanner":
        # A little glassy interference above the memory banks.
        breath = 1+.36*wave(t, .24, .4*wave(t, .13))
        y = .27*band(rng, t, 178, 327) + .12*band(rng, t, 392, 561)
        y += .18*wave(t, 233, .58*wave(t, .32))
        y += .068*wave(t, 466.4, 1.1*wave(t, .27))
        y *= breath
        y += .65*band(rng, t, 65, 142) + .09*band(rng, t, 610, 1190)
        for i in range(8):
            u = time(1.6)
            pulse = np.sin(TAU*rng.choice([932, 699, 1165])*u + .13*np.sin(TAU*u*3.1))
            place(y, i*seconds/8 + rng.uniform(.12, 1), 1.32 * pulse * env(u, .036, .29))
        y = echo(y, .32, [87, 154, 320, 386])
    elif kind == "blowers":
        y = band(rng, t, 94, 240) + .33*band(rng, t, 219, 486)
        y += .31 * wave(t, 119, .26 * wave(t, .72))
        y *= 1 + .24*wave(t, 18.4, 1.32*wave(t, .38)) + .09*wave(t, 1.6)
        y += .33 * band(rng, t, 435, 1090) * mod(rng, t, .32, 1, 1.3)
        for at in (1.3, seconds*.61):
            u = time(2.48)
            hiss = .5*band(rng, u, 1300, 3560) + .85*band(rng, u, 490, 1210)
            place(y, at, .55 * hiss * env(u, .13, .53))
    else:
        raise ValueError(kind)
    return y


def render(name, build, *args, level=-23, folder=OUT):
    rng = np.random.default_rng(zlib.crc32(name.encode()))
    samples = build(rng, *args)
    samples = scale(samples - samples.mean()) * 10**(level/20)
    samples = .92 * np.tanh(samples/.92)
    sf.write(folder / (name+".ogg"), samples, RATE, subtype="VORBIS")


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    for sound, duration in [("cascade", 16.7), ("brook", 18.5), ("jets", 15.8),
                            ("springs", 16.9), ("shallows", 21.8)]:
        render(sound, water, duration, sound)
    render("hearth", hearth, 19.3, level=-26)
    for sound in ("core", "scanner", "blowers"):
        render(sound, machinery, 21.4, sound)
