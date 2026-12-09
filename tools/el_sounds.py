"""Echo Landing: the game's sounds remade from scratch (29 Nov 2026).

Replaces the code placeholders (tools/dev/ship_sounds.py, tools/dev/madeup_sounds.py, tools/dev/prologue_sounds.py,
the old tools/build.py sounds) and the sounds cut from the Drive recordings (tools/dev/cut_drive_sounds.py).
Everything is made from sines and filtered noise here (tools/el_sound_kit.py). Stardew Valley and FTL sound files
were only measured for length, pitch and weight; nothing from them is used.

Kept as they were (not made here): the station, farming and mining sounds cut from Zachary's recordings
(tools/dev/cut_drive_sounds.py: doors, ladder, lift, swings, hoe, watering, planting, harvest, pickup, valve,
tool upgrade, rocks, geode, ore, crates); Zachary chose to keep those on 29 Nov. Their remade versions stay
below as the group "world_alt" (not written by default; run it by name to try them again). Also kept: the 25 Nov cozy set in tools/cozy_sfx.py (click, ui_select, page_tick, hotbar,
inv_pick, inv_drop, datapad_open, talk, type_tick, drink, letter_open, page_turn, furnace_load, furnace_fire),
custodian_call (tools/dev/custodian_sounds.py), the music, and the old per-floor steps (not played).

The footstep step_base is made here now: Zachary's pick on 29 Nov ("Cb"), a soft shimmery brush like a brushed
cymbal, with no bass.

Each new sound matches the loudness of the file it replaced (LOUD below), so the game's mix stays where it was.

Usage (from anywhere; needs numpy, scipy, ffmpeg):
  python3 -I tools/el_sounds.py [GAME_DIR] [NAME or GROUP ...]          write audio/<name>_<k>.ogg (default: all)
  python3 -I tools/el_sounds.py [GAME_DIR] GROUP --demo OUT.mp3          one demo of a group, every take in a row
Groups: ship, home, combat, prologue, ambient, steps, ui, fishing, everlight, extras (default), and world_alt (only when named).
Writing a name first deletes that name's old files in audio/ (.wav, .ogg and takes); git keeps them.
"""
import os, re, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from el_sound_kit import *  # noqa: E402,F401

NOTE = lambda n: 440 * 2 ** ((n - 69) / 12)  # MIDI note -> Hz


# ================================================================ building blocks
def boom(f0=110, f1=45, dur=0.6, decay=0.16):
    return osc(sweep(f0, f1, dur, 5), dur) * env_exp(dur, decay, 0.002)


def puff(rng, dur, lo, hi, decay, attack=0.002):
    return bp(noise(dur, rng), lo, hi) * env_exp(dur, decay, attack)


def bell(freq, dur, decay, bright=0.35, attack=0.004):
    """Soft glassy tone: sine plus a few partials that die fast."""
    return tone(freq, dur, decay, attack, harm=((1, 1.0), (2.0, bright), (3.01, bright * 0.4), (4.2, bright * 0.15)))


def pluck(f, d=0.12, decay=0.035, bright=0.25, attack=0.002):
    return tone(f, d, decay, attack, harm=((1, 1.0), (2, bright), (3, bright * 0.3)))


def marimba(f, d=0.5, decay=0.12):
    """Warm wooden bar: fundamental plus the 4x partial that dies quickly."""
    t = t_(d)
    return (osc(f, d) * env_exp(d, decay, 0.002) + 0.3 * osc(4 * f, d) * env_exp(d, decay / 6, 0.001)
            + 0.12 * osc(10 * f, d) * env_exp(d, decay / 20, 0.0005))


def knock(rng, f, d=0.15, decay=0.025, ratios=((1, 1.0), (1.47, 0.45), (2.3, 0.2))):
    """Woody knock: a few damped modes and a tiny click."""
    y = sum(osc(f * m, d) * env_exp(d, decay / (1 + 0.6 * i), 0.0008) * g for i, (m, g) in enumerate(ratios))
    return mix((y, 0, 1.0), (puff(rng, 0.015, 1000, 5000, 0.002, 0.0003), 0, 0.25))


def whoosh(rng, d, f0, f1, q=1.4, peak=0.4, width=0.25):
    t = t_(d)
    a = np.exp(-((t - peak * d) / (width * d)) ** 2)
    return sweep_bp(noise(d, rng), f0, f1, q=q, curve=2) * a


def crackles(rng, d, per_sec, lo=1500, hi=6500, amp=(0.3, 1.0)):
    y = np.zeros(int(SR * d))
    for _ in range(int(d * per_sec)):
        c = bp(noise(0.02, rng), lo, hi) * env_exp(0.02, rng.uniform(0.001, 0.004), 0.0002)
        i = int(rng.uniform(0, d - 0.025) * SR)
        y[i:i + len(c)] += c * rng.uniform(*amp)
    return y


def slow_noise(rng, d, rate):
    """Smooth random wobble in -1..1 at about `rate` Hz."""
    k = max(2, int(d * rate) + 2)
    pts = rng.uniform(-1, 1, k)
    return np.interp(np.linspace(0, k - 1, int(SR * d)), np.arange(k), pts)


def chord(notes, d, decay, maker=None, spread=0.0, gains=None):
    maker = maker or (lambda f: bell(f, d, decay, bright=0.25))
    gains = gains or [1.0] * len(notes)
    return mix(*[(maker(NOTE(n)), i * spread, g) for i, (n, g) in enumerate(zip(notes, gains))])


def loopify(y, L):
    """Crossfade the tail past L onto the start so the loop has no seam."""
    n = int(L * SR)
    x = len(y) - n
    out = y[:n].copy()
    w = np.linspace(0, 1, x)
    out[:x] = out[:x] * np.sqrt(w) + y[n:n + x] * np.sqrt(1 - w)
    return out


# ================================================================ ship and space
def sh_laser(rng):
    """Ship laser: a soft round 'pew', bright on top with a little puff under it (~0.2 s)."""
    d = 0.22
    f0 = rng.uniform(1800, 2100)
    z = osc(sweep(f0, f0 * 0.33, d, 3), d) * env_exp(d, 0.06, 0.002)
    z += 0.35 * osc(sweep(f0 * 2, f0 * 0.66, d, 3), d) * env_exp(d, 0.03, 0.002)
    return mix((z, 0, 0.8), (puff(rng, 0.08, 400, 3000, 0.015), 0, 0.35), (boom(180, 90, 0.12, 0.025), 0, 0.6))


def sh_blaster(rng):
    """Blaster bolt: shorter and buzzier than the laser."""
    d = 0.16
    f = sweep(rng.uniform(1300, 1500), 450, d, 3)
    t = t_(d)
    sq = np.tanh(3 * osc(f, d)) * (1 + 0.3 * np.sin(2 * np.pi * 60 * t))
    return mix((lp(sq, 3500) * env_exp(d, 0.045, 0.002), 0, 0.8), (boom(160, 80, 0.1, 0.02), 0, 0.6),
               (puff(rng, 0.05, 1500, 5000, 0.01), 0, 0.2))


def sh_ion(rng):
    """Ion shot: a blue electric warble that sinks, with little sparks."""
    d = 0.55
    t = t_(d)
    f = sweep(rng.uniform(760, 840), 300, d, 2) * (1 + 0.06 * np.sin(2 * np.pi * sweep(38, 14, d, 1) * t))
    y = osc(f, d) + 0.45 * osc(f * 2.01, d) + 0.2 * osc(f * 3.02, d)
    y = lp(y, 3000) * env_exp(d, 0.17, 0.01)
    sparks = crackles(rng, d, 26, 2500, 7000, (0.15, 0.45)) * env_exp(d, 0.2, 0.01)
    return mix((y, 0, 0.8), (sparks, 0, 0.6), (boom(150, 70, 0.2, 0.04), 0, 0.5))


def sh_shield(rng):
    """Shield: a soft glassy 'vwomm' bubble with a short shimmer (on impact and coming up)."""
    d = 0.9
    t = t_(d)
    a = np.clip(t / 0.03, 0, 1) * np.exp(-t / 0.28)
    f = sweep(190, 330, d, 3)
    y = (osc(f, d) + 0.5 * osc(f * 2, d) + 0.25 * osc(f * 3.01, d)) * a * (1 + 0.15 * np.sin(2 * np.pi * 9 * t))
    shim = chord([84, 88, 91], 0.8, 0.25, spread=0.03, gains=[0.4, 0.3, 0.25])
    hiss = bp(noise(0.4, rng), 2000, 6000) * env_exp(0.4, 0.08, 0.01)
    return mix((lp(y, 2500), 0, 0.8), (shim, 0.02, 0.35), (hiss, 0, 0.15))


def sh_ready(rng):
    """A weapon charged and ready: two quick bright rising blips (E6, B6)."""
    return mix((pluck(NOTE(88), 0.12, 0.03, 0.2), 0, 0.9), (pluck(NOTE(95), 0.2, 0.05, 0.2), 0.07, 0.9),
               (bell(NOTE(100), 0.25, 0.06, bright=0.1), 0.07, 0.15))


def sh_explode(rng):
    """A ship going up: big soft boom, a bright burst that darkens, crackling debris and a long rumble (~2.5 s)."""
    d = 2.6
    b = boom(rng.uniform(80, 95), 28, d, 0.45)
    burst = sweep_lp(noise(d, rng), 5000, 250, curve=3) * env_exp(d, 0.35, 0.003)
    rumble = lp(noise(d, rng), 160) * env_exp(d, 0.8, 0.02) * (1 + 0.4 * slow_noise(rng, d, 8))
    debris = crackles(rng, d, 30, 1200, 6000, (0.1, 0.5)) * env_exp(d, 0.6, 0.05)
    return mix((b, 0, 1.0), (burst, 0, 0.7), (rumble, 0, 1.0), (debris, 0.05, 0.6))


def sh_fire(rng):
    """Fire breaking out on a ship: a 'whoomph' of flame catching, then crackle."""
    d = 0.9
    t = t_(d)
    flame = sweep_lp(noise(d, rng), 300, 2400, curve=6) * np.clip(t / 0.08, 0, 1) * np.exp(-t / 0.3)
    return mix((boom(110, 55, 0.4, 0.09), 0, 0.7), (flame, 0, 0.8),
               (crackles(rng, d, 25) * env_exp(d, 0.35, 0.05), 0, 0.45))


def sh_dart(rng):
    """Small fast shot: bright downward 'tsiu' with a little puff."""
    d = 0.22
    z = osc(sweep(rng.uniform(2300, 2600), rng.uniform(520, 620), d, 3.5), d) * env_exp(d, 0.05, 0.002)
    z2 = osc(sweep(1200, 300, d, 3.5), d) * env_exp(d, 0.04, 0.002)
    return mix((z, 0, 0.6), (z2, 0, 0.35), (puff(rng, 0.1, 300, 2500, 0.02), 0, 0.5), (boom(170, 80, 0.15, 0.03), 0, 0.8))


def sh_missile(rng):
    """Missile: soft 'thoomp' out of the tube, then a rocket hiss that flies off."""
    d = 1.0
    hiss = sweep_bp(noise(d, rng), 900, 3200, q=1.2, curve=2) * env_exp(d, 0.28, 0.06)
    roar = lp(noise(d, rng), 400) * env_exp(d, 0.25, 0.05)
    whine = osc(sweep(380, 760, d, 2), d) * env_exp(d, 0.22, 0.08)
    return mix((boom(130, 48, 0.5, 0.12), 0, 1.0), (puff(rng, 0.08, 200, 900, 0.015), 0, 0.6),
               (hiss, 0.05, 0.55), (roar, 0.04, 0.9), (whine, 0.06, 0.08))


def sh_beam(rng):
    """Beam: a warm swelling hum with a sizzling edge."""
    d = 1.0
    t = t_(d)
    a = np.clip(t / 0.08, 0, 1) * np.clip((d - t) / 0.35, 0, 1) ** 1.5
    f = 110 * (1 + 0.012 * np.sin(2 * np.pi * 7 * t))
    hum = lp(sum(osc(f * h * (1 + 0.003 * h), d) / h ** 0.9 for h in (1, 2, 3, 4, 5, 6)), 1800)
    sizzle = bp(noise(d, rng), 2500, 6000) * (0.6 + 0.4 * np.sin(2 * np.pi * 23 * t) ** 2)
    zap = osc(sweep(1600, 220, 0.12, 4), 0.12) * env_exp(0.12, 0.04, 0.002)
    return mix((hum * a, 0, 0.7), (sizzle * a, 0, 0.12), (zap, 0, 0.4), (boom(140, 70, 0.3, 0.08), 0, 0.6))


def sh_flak(rng):
    """Flak: three quick thuds with popping grit."""
    parts = []
    for k in range(3):
        o = k * rng.uniform(0.07, 0.1)
        parts += [(boom(rng.uniform(150, 175), 55, 0.35, 0.07), o, 0.9), (puff(rng, 0.08, 500, 3500, 0.012), o, 1.3)]
    return mix(*parts, (lp(noise(0.7, rng), 300) * env_exp(0.7, 0.2, 0.02), 0.03, 0.5))


def sh_hit(rng):
    """A shot landing on a ship: punchy thud, crunch and a little debris."""
    debris = [(puff(rng, 0.03, 1200, 5000, 0.006, 0.0005), rng.uniform(0.04, 0.3), rng.uniform(0.1, 0.25))
              for _ in range(rng.integers(4, 7))]
    return mix((boom(120, 40, 0.7, 0.16), 0, 0.9), (puff(rng, 0.2, 400, 3000, 0.04, 0.001), 0, 1.3),
               (lp(noise(0.8, rng), 180) * env_exp(0.8, 0.25, 0.02), 0, 0.7), *debris)


def sh_hull(rng):
    """Hull taking damage: a deep muffled clank (not ringing) and a groan."""
    modes = sum(osc(f, 0.6) * env_exp(0.6, dc, 0.002) * g for f, dc, g in
                ((rng.uniform(230, 250), 0.12, 0.5), (rng.uniform(370, 400), 0.07, 0.35), (rng.uniform(600, 650), 0.04, 0.2)))
    groan = osc(sweep(140, 110, 0.6, 1), 0.6) * env_exp(0.6, 0.25, 0.12)
    groan = lp(groan * (1 + 0.6 * bp(noise(0.6, rng), 5, 40)), 600)
    return mix((boom(95, 38, 0.9, 0.22), 0, 0.8), (modes, 0, 1.8), (puff(rng, 0.06, 300, 1500, 0.012), 0, 1.4),
               (groan, 0.12, 0.35))


def sh_miss(rng):
    """Shot whizzing past: doppler whoosh, high to low."""
    d = 0.5
    t = t_(d)
    a = np.exp(-((t - 0.17) / 0.09) ** 2)
    return mix((sweep_bp(noise(d, rng), 3500, 700, q=2.0, curve=2) * a, 0, 1.0), (osc(sweep(900, 420, d, 2), d) * a * 0.15, 0, 1.0))


def sh_vent(rng):
    """Venting air: a soft push then a long falling hiss."""
    d = 1.3
    t = t_(d)
    a = np.clip(t / 0.05, 0, 1) * np.exp(-t / 0.45)
    h = sweep_lp(hp(noise(d, rng), 300), 9000, 1400, curve=2) * a
    return mix((boom(120, 70, 0.2, 0.04), 0, 0.6), (puff(rng, 0.02, 1500, 4000, 0.003), 0, 0.3), (h, 0.02, 0.8))


def sh_pod(rng):
    """Pod launch: latch clunk, a hiss of release and a falling whoosh away."""
    latch = mix((puff(rng, 0.05, 800, 3000, 0.006), 0, 0.5), (boom(160, 90, 0.2, 0.04), 0, 0.8))
    d = 0.9
    w = sweep_bp(noise(d, rng), 2200, 400, q=1.3, curve=2) * env_exp(d, 0.3, 0.08)
    return mix((latch, 0, 1.0), (boom(100, 45, 0.5, 0.12), 0.1, 0.9), (w, 0.1, 0.9))


def sh_door(rng):
    """Ship door: a short airy 'fsh' then a soft seated thunk."""
    d = 0.25
    swish = sweep_bp(noise(d, rng), 1400, 3500, q=1.5) * env_exp(d, 0.09, 0.04)
    thunk = mix((boom(150, 80, 0.18, 0.035), 0, 1.0), (puff(rng, 0.03, 300, 1200, 0.006), 0, 0.5))
    return mix((swish, 0, 0.55), (thunk, 0.19, 0.9))


def sh_alarm(rng):
    """One warning cycle: two soft round tones down a fourth, a warm klaxon (repeats in the game)."""
    def blip(f, d):
        t = t_(d)
        y = osc(f, d) + 0.35 * osc(2 * f, d) + 0.18 * osc(3 * f, d)
        return lp(y, 2200) * np.clip(t / 0.015, 0, 1) * np.clip((d - t) / 0.05, 0, 1)
    return mix((blip(NOTE(72), 0.2), 0, 1.0), (blip(NOTE(67), 0.24), 0.23, 1.0), dur=0.55)


def sh_fold(rng):
    """Fold jump: a rising shimmer swell, a soft whump and a sparkling tail."""
    d = 0.8
    t = t_(d)
    a = (t / d) ** 2.5
    rise = lp(sum(osc(sweep(f, f * 3.2, d, 1.2), d) * g for f, g in ((140, 0.6), (210, 0.35), (280, 0.25))), 3000) * a
    air = sweep_bp(noise(d, rng), 300, 5000, q=1.5, curve=1.2) * a
    whump = mix((boom(90, 35, 0.9, 0.25), 0, 1.0), (lp(noise(0.6, rng), 500) * env_exp(0.6, 0.12, 0.003), 0, 0.5))
    sparkle = [(bell(NOTE(rng.choice([79, 83, 86, 88, 91, 95])), 0.6, 0.18, 0.2), d + k * 0.045 + rng.uniform(0, 0.02),
                rng.uniform(0.08, 0.16)) for k in range(9)]
    return mix((rise, 0, 0.5), (air, 0, 0.35), (whump, d - 0.02, 1.0), *sparkle)


def map_jump(rng):
    """Choosing a jump on the ring map: an upward 'vwip' into a soft note."""
    d = 0.18
    v = osc(sweep(400, 1100, d, 3), d) * env_exp(d, 0.06, 0.01)
    return mix((lp(v, 3000), 0, 0.6), (whoosh(rng, 0.25, 800, 3500, peak=0.5), 0, 0.25),
               (pluck(NOTE(86), 0.3, 0.09, 0.2), 0.12, 0.8))


def crew_order(rng):
    """Giving the crew an order / menu tabs: a crisp two-note confirm (A5 then E6)."""
    return mix((pluck(NOTE(81), 0.08, 0.02, 0.3), 0, 0.8), (pluck(NOTE(88), 0.15, 0.035, 0.3), 0.05, 0.9))


def hail(rng):
    """Comms hail: three soft radio chimes with a breath of static."""
    def radio(f, d):
        return bp(bell(f, d, 0.18, bright=0.4), 400, 3500)
    stat = bp(noise(1.2, rng), 1000, 5000) * env_exp(1.2, 0.5, 0.05) * (0.6 + 0.4 * slow_noise(rng, 1.2, 20))
    return mix((radio(NOTE(76), 0.5), 0.05, 1.0), (radio(NOTE(81), 0.5), 0.2, 1.0), (radio(NOTE(88), 0.7), 0.35, 1.0),
               (stat, 0, 0.08))


def sara_holo(rng):
    """S.A.R.A.'s hologram: a soft shimmering rise of digital notes over a gentle pad."""
    notes = [72, 76, 79, 83, 84, 88]
    parts = [(pluck(NOTE(n), 0.35, 0.09, 0.15) * 0.8, 0.06 * i + rng.uniform(0, 0.01), 0.55) for i, n in enumerate(notes)]
    d = 1.2
    t = t_(d)
    pad = lp(osc(NOTE(60), d) + 0.5 * osc(NOTE(67), d) + 0.3 * osc(NOTE(72) * 1.003, d), 1500)
    pad *= np.clip(t / 0.3, 0, 1) * np.clip((d - t) / 0.5, 0, 1)
    glit = crackles(rng, 0.8, 18, 4000, 9000, (0.05, 0.2))
    return mix((pad, 0, 0.3), *parts, (glit, 0.05, 0.5))


def launch(rng):
    """Shuttle launch: engines spool, ignite and roar, then carry it away (~2.4 s)."""
    d = 2.4
    t = t_(d)
    spool = osc(sweep(120, 520, 1.0, 1.5), 1.0) * np.clip(t_(1.0) / 0.9, 0, 1) ** 2
    ign_a = np.clip((t - 0.8) / 0.08, 0, 1) * np.exp(-np.maximum(0, t - 0.9) / 0.9)
    roar = lp(noise(d, rng), 500) * ign_a * (1 + 0.3 * slow_noise(rng, d, 12))
    hiss = sweep_lp(hp(noise(d, rng), 800), 6000, 1500, curve=2) * ign_a
    return mix((lp(spool, 2000) * env_exp(1.0, 2.0, 0.3), 0, 0.15), (boom(90, 35, 1.5, 0.4), 0.8, 0.8),
               (roar, 0, 1.0), (hiss, 0, 0.35))


def ship_crate(rng):
    """A crate set down off the ship: a heavy padded thunk and a little pneumatic sigh."""
    thunk = mix((boom(130, 60, 0.3, 0.06), 0, 1.0), (puff(rng, 0.06, 200, 1200, 0.012), 0, 0.8),
                (knock(rng, 260, 0.15, 0.03), 0.005, 0.35))
    sigh = sweep_lp(bp(noise(0.5, rng), 1200, 7000), 6000, 1500) * env_exp(0.5, 0.15, 0.02)
    return mix((thunk, 0, 1.0), (sigh, 0.08, 0.3))


def warp(rng):
    """Shimmering whoosh (fades, teleports, scene turns)."""
    d = 0.45
    t = t_(d)
    a = np.sin(np.pi * np.clip(t / d, 0, 1)) ** 1.5
    w = sweep_bp(noise(d, rng), 600, 4500, q=1.3, curve=1.5) * a
    tn = osc(sweep(300, 900, d, 1.5), d) * a
    sh = sum(osc(sweep(f, f * 1.5, d, 1.5), d) for f in (1200, 1500, 1800)) * a * 0.15
    return mix((w, 0, 0.8), (lp(tn, 2000), 0, 0.3), (sh, 0, 0.4))


def zap(rng):
    """Electric zap: a short crackly buzz, round rather than harsh."""
    d = 0.2
    t = t_(d)
    f = rng.uniform(90, 110)
    buzz = np.tanh(4 * osc(f * (1 + 0.5 * osc(f * 3.1, d)), d))
    buzz = bp(buzz, 300, 4000) * env_exp(d, 0.06, 0.002) * (0.7 + 0.3 * np.sign(np.sin(2 * np.pi * 37 * t)))
    return mix((buzz, 0, 0.6), (crackles(rng, d, 80, 2000, 7000, (0.2, 0.6)) * env_exp(d, 0.05, 0.001), 0, 0.6))


def repair_tick(rng):
    f = rng.uniform(700, 800)
    return knock(rng, f, 0.08, 0.02)


def repair_done(rng):
    """System repaired: two small taps, then a bright little up-chime."""
    ch = mix((bell(NOTE(84), 0.6, 0.18), 0, 0.6), (bell(NOTE(91), 0.7, 0.22), 0.08, 0.6))
    return mix((repair_tick(rng), 0, 0.7), (repair_tick(rng), 0.12, 0.7), (ch, 0.25, 1.0))


def crew_down(rng):
    """A crew member knocked out: soft fall thud and a falling two-note."""
    th = mix((boom(140, 55, 0.4, 0.08), 0, 1.0), (puff(rng, 0.1, 200, 1200, 0.02), 0, 0.5))
    return mix((th, 0, 1.0), (pluck(NOTE(67), 0.3, 0.1), 0.05, 0.6), (pluck(NOTE(60), 0.45, 0.16), 0.18, 0.6))


def win_sting(rng):
    """Battle won: a cheerful little mallet fanfare (C E G, then a C chord) over a warm pad."""
    seq = [(72, 0.0), (76, 0.11), (79, 0.22), (84, 0.38)]
    parts = [(marimba(NOTE(n), 0.6, 0.14), o, 0.8) for n, o in seq]
    parts += [(chord([72, 76, 79], 1.0, 0.35, maker=lambda f: bell(f, 1.0, 0.35, 0.2)), 0.38, 0.5)]
    d = 1.4
    pad = lp(osc(NOTE(60), d) + 0.4 * osc(NOTE(67), d), 1200) * np.clip(t_(d) / 0.2, 0, 1) * np.exp(-t_(d) / 0.6)
    return mix(*parts, (pad, 0, 0.25))


def lose_sting(rng):
    """Battle lost: a gentle falling minor phrase (A G E, low D) that fades, sad not harsh."""
    seq = [(69, 0.0, 0.5), (67, 0.2, 0.5), (64, 0.42, 0.6), (62, 0.7, 1.0)]
    parts = [(marimba(NOTE(n), d, 0.2), o, 0.75) for n, o, d in seq]
    d = 1.7
    t = t_(d)
    pad = lp(osc(NOTE(50), d) + 0.4 * osc(NOTE(57), d), 900) * np.clip(t / 0.4, 0, 1) * np.exp(-t / 0.8)
    return mix(*parts, (pad, 0, 0.3))


# ================================================================ around the station
def door_slide(rng):
    """Station door: a soft motor whirr under an airy slide, ending in a gentle seat."""
    d = 0.6
    t = t_(d)
    a = np.sin(np.pi * np.clip(t / d, 0, 1))
    motor = lp(osc(sweep(170, 230, d, 1), d) + 0.4 * osc(sweep(340, 460, d, 1), d), 900) * a
    slide = bp(noise(d, rng), 1200, 4500) * a ** 1.5
    return mix((motor, 0, 0.25), (slide, 0, 0.5), (boom(160, 90, 0.15, 0.03), d - 0.06, 0.6),
               (puff(rng, 0.03, 400, 1500, 0.006), d - 0.06, 0.4))


def door_locked(rng):
    """Locked door: a dull double clunk and a soft low 'bup'."""
    c = lambda: mix((boom(170, 100, 0.1, 0.02), 0, 1.0), (knock(rng, 340, 0.1, 0.02), 0, 0.5))
    bup = lp(osc(NOTE(55), 0.15) + 0.3 * osc(NOTE(67), 0.15), 1000) * env_exp(0.15, 0.04, 0.003)
    return mix((c(), 0, 0.9), (c(), 0.08, 0.7), (bup, 0.16, 0.5))


def ladder(rng):
    """A ladder rung: a light hollow tap, rubbery rather than metal."""
    return mix((knock(rng, rng.uniform(420, 500), 0.12, 0.03, ((1, 1.0), (2.1, 0.25))), 0, 1.0),
               (boom(180, 120, 0.08, 0.015), 0, 0.5))


def lift(rng):
    """Riding the lift: a short hum rising and a soft two-note chime on arrival."""
    d = 0.7
    t = t_(d)
    a = np.clip(t / 0.1, 0, 1) * np.clip((0.5 - t) / 0.15, 0, 1)
    hum = lp(osc(sweep(110, 150, d, 1), d) + 0.5 * osc(sweep(220, 300, d, 1), d), 800) * a
    return mix((hum, 0, 0.5), (bell(NOTE(81), 0.5, 0.15, 0.2), 0.42, 0.6), (bell(NOTE(88), 0.6, 0.2, 0.2), 0.52, 0.6))


def tool_swing(rng):
    """Tool swing: a quick light whoosh."""
    return whoosh(rng, 0.16, 800, 3000, q=1.2, peak=0.45, width=0.22)


def weapon_swing(rng):
    """Weapon swing: a fuller whoosh with a little body."""
    d = 0.32
    return mix((whoosh(rng, d, 500, 2400, q=1.1, peak=0.4, width=0.25), 0, 1.0),
               (lp(whoosh(rng, d, 200, 700, q=1.0, peak=0.4, width=0.25), 900), 0, 0.5))


def hoe_dig(rng):
    """Hoe into soil: a soft crunchy pat of dirt."""
    grains = [(puff(rng, 0.02, 1000, 4000, 0.003, 0.0005), rng.uniform(0, 0.05), rng.uniform(0.15, 0.35)) for _ in range(6)]
    return mix((boom(150, 80, 0.12, 0.025), 0, 0.9), (puff(rng, 0.1, 250, 1500, 0.02, 0.001), 0, 0.8), *grains)


def water_pour(rng):
    """Watering a plant: a soft trickle with little bubbly droplets."""
    d = 1.2
    t = t_(d)
    a = np.clip(t / 0.08, 0, 1) * np.clip((d - t) / 0.3, 0, 1)
    stream = bp(noise(d, rng), 1500, 5000) * a * (0.7 + 0.3 * slow_noise(rng, d, 30))
    drops = []
    for _ in range(26):
        f0 = rng.uniform(700, 1500)
        dd = 0.04
        drops.append((osc(sweep(f0, f0 * 1.7, dd, 3), dd) * env_exp(dd, 0.012, 0.002), rng.uniform(0.02, d - 0.3),
                      rng.uniform(0.1, 0.3)))
    return mix((stream, 0, 0.35), *drops)


def seed_plant(rng):
    """Planting: a little shake of seeds, then a soft pat into the soil."""
    shake = [(puff(rng, 0.015, 3000, 8000, 0.002, 0.0003), rng.uniform(0, 0.25), rng.uniform(0.1, 0.35)) for _ in range(18)]
    pat = mix((boom(170, 100, 0.1, 0.02), 0, 0.9), (puff(rng, 0.06, 300, 1500, 0.012), 0, 0.6))
    return mix(*shake, (pat, 0.32, 1.0))


def harvest(rng):
    """Pulling a crop: a happy little 'pop' and a leafy rustle."""
    d = 0.1
    f = rng.uniform(380, 450)
    pop = osc(sweep(f, f * 2.2, d, 4), d) * env_exp(d, 0.025, 0.002)
    return mix((pop, 0, 0.8), (puff(rng, 0.12, 2000, 6000, 0.03, 0.005), 0, 0.3), (boom(160, 110, 0.06, 0.012), 0, 0.5))


def item_pickup(rng):
    """Picking up an item: a tiny 'bloop' up and a speck of sparkle."""
    d = 0.08
    f = rng.uniform(600, 700)
    b = osc(sweep(f, f * 1.8, d, 4), d) * env_exp(d, 0.025, 0.002)
    return mix((b, 0, 0.9), (bell(NOTE(96), 0.15, 0.04, 0.1), 0.03, 0.18))


def valve_spray(rng):
    """Irrigation valve: a turn-click, then a misty spray that eases off (~2 s)."""
    d = 2.0
    t = t_(d)
    a = np.clip((t - 0.1) / 0.15, 0, 1) * np.clip((d - t) / 0.7, 0, 1)
    spray = bp(noise(d, rng), 2500, 9000) * a * (0.85 + 0.15 * slow_noise(rng, d, 15))
    hiss = bp(noise(d, rng), 600, 2000) * a * 0.3
    return mix((knock(rng, 650, 0.1, 0.02), 0, 0.5), (spray, 0, 0.5), (hiss, 0, 1.0))


def tool_upgrade(rng):
    """New tool or upgrade: a bright rising arpeggio with a shimmer on top."""
    notes = [72, 76, 79, 84, 88]
    parts = [(bell(NOTE(n), 0.6, 0.15, 0.3), i * 0.06, 0.6) for i, n in enumerate(notes)]
    sh = bp(noise(0.5, rng), 4000, 9000) * env_exp(0.5, 0.12, 0.05)
    return mix(*parts, (sh, 0.2, 0.06))


def rock_crack(rng):
    """Mining hit on rock: a crisp stony knock with a few chips."""
    chips = [(puff(rng, 0.02, 2000, 6000, 0.003, 0.0003), rng.uniform(0.005, 0.06), rng.uniform(0.1, 0.3)) for _ in range(4)]
    return mix((boom(rng.uniform(190, 220), 100, 0.15, 0.025), 0, 0.9), (puff(rng, 0.05, 700, 3500, 0.008, 0.0004), 0, 1.0),
               (knock(rng, rng.uniform(950, 1150), 0.08, 0.015), 0, 0.3), *chips)


def rock_break(rng):
    """A rock breaking apart: a crack and a tumble of pieces."""
    bits = [(knock(rng, rng.uniform(500, 1100), 0.08, 0.015), rng.uniform(0.04, 0.4), rng.uniform(0.15, 0.4))
            for _ in range(rng.integers(6, 10))]
    rumble = lp(noise(0.5, rng), 600) * env_exp(0.5, 0.12, 0.01)
    return mix((rock_crack(rng), 0, 1.0), (rumble, 0.02, 0.6), *bits)


def geode_crack(rng):
    """Cracking a geode at Job's bench: two knocks, a split, and a sparkle of crystal."""
    sparkle = [(bell(NOTE(rng.choice([84, 88, 91, 96, 100])), 0.7, 0.2, 0.25), 0.4 + k * 0.06 + rng.uniform(0, 0.02), 0.25)
               for k in range(7)]
    return mix((rock_crack(rng), 0, 0.7), (rock_crack(rng), 0.2, 0.9), *sparkle)


def ore_find(rng):
    """Ore or a gem found: a bright two-note ping and a glint."""
    return mix((bell(NOTE(88), 0.8, 0.2, 0.3), 0, 0.8), (bell(NOTE(95), 1.0, 0.3, 0.3), 0.09, 0.8),
               (bell(NOTE(100), 0.6, 0.12, 0.1), 0.18, 0.2))


def crate_hit(rng):
    """Hitting a supply crate: a woody knock."""
    return mix((knock(rng, rng.uniform(260, 300), 0.15, 0.03), 0, 1.0), (boom(140, 90, 0.1, 0.02), 0, 0.6))


def crate_break(rng):
    """Breaking a supply crate: a crack, a splintering crunch and bits landing."""
    crack = mix((puff(rng, 0.03, 1000, 5000, 0.005, 0.0003), 0, 1.0), (boom(200, 90, 0.2, 0.04), 0, 0.9))
    crunch = bp(noise(0.25, rng), 400, 3000) * env_exp(0.25, 0.06, 0.004)
    bits = [(knock(rng, rng.uniform(500, 900), 0.06, 0.012, ((1, 1), (1.6, 0.4))), rng.uniform(0.1, 0.45), rng.uniform(0.1, 0.3))
            for _ in range(rng.integers(5, 8))]
    return mix((crack, 0, 1.0), (crunch, 0.01, 0.6), *bits)


def can_refill(rng):
    """Filling the watering can: bubbly gurgles rising in pitch as it fills."""
    d = 0.9
    parts = []
    for k in range(16):
        f0 = 260 + 420 * k / 16 + rng.uniform(-30, 30)
        parts.append((osc(sweep(f0, f0 * 1.6, 0.06, 3), 0.06) * env_exp(0.06, 0.02, 0.004), k * d / 16 + rng.uniform(0, 0.02),
                      rng.uniform(0.4, 0.8)))
    return mix(*parts, (bp(noise(d + 0.2, rng), 600, 3000) * env_exp(d + 0.2, 0.4, 0.08), 0, 0.12))


def smelt(rng):
    """Smelting at the forge counter: a hot hiss and a soft clink."""
    d = 0.6
    hiss = bp(noise(d, rng), 2500, 8000) * env_exp(d, 0.2, 0.01) * (0.8 + 0.2 * slow_noise(rng, d, 40))
    return mix((hiss, 0, 0.5), (bell(NOTE(84), 0.35, 0.08, 0.4), 0.05, 0.5), (boom(140, 90, 0.1, 0.02), 0.05, 0.5))


# ================================================================ home, shops, rewards
def craft(rng):
    """Crafting: three quick tinker taps and a little 'pop' as it's made."""
    taps = [(knock(rng, rng.uniform(800, 1000), 0.05, 0.012), i * 0.045, 0.5) for i in range(3)]
    d = 0.08
    pop = osc(sweep(500, 1000, d, 4), d) * env_exp(d, 0.025, 0.002)
    return mix(*taps, (pop, 0.15, 0.8))


def cook(rng):
    """Cooking: a pan sizzle and a soft spoon clink."""
    d = 1.0
    t = t_(d)
    a = np.clip(t / 0.05, 0, 1) * np.clip((d - t) / 0.3, 0, 1)
    sizzle = bp(noise(d, rng), 3000, 9000) * a * 0.5 + crackles(rng, d, 40, 3000, 8000, (0.05, 0.25)) * a
    return mix((sizzle, 0, 0.6), (bell(NOTE(91), 0.3, 0.06, 0.3), 0.15, 0.25), (bell(NOTE(91), 0.3, 0.05, 0.3), 0.3, 0.15))


def chest_open(rng):
    """Opening a storage chest: a latch click and the lid swinging up with a soft breath."""
    latch = knock(rng, 900, 0.05, 0.01)
    d = 0.35
    lid = sweep_bp(noise(d, rng), 600, 2000, q=1.5) * env_exp(d, 0.12, 0.05)
    return mix((latch, 0, 0.5), (lid, 0.03, 0.5), (boom(180, 130, 0.12, 0.03), 0.02, 0.4))


def chest_close(rng):
    """Chest lid down: a soft woody thunk and a tiny latch click."""
    thunk = mix((boom(210, 120, 0.15, 0.03), 0, 1.0), (puff(rng, 0.05, 250, 1300, 0.01), 0, 0.6))
    return mix((thunk, 0, 1.0), (knock(rng, 750, 0.06, 0.012), 0.05, 0.25))


def machine_done(rng):
    """A machine finished: a soft 'ding-dong' and a small pop."""
    return mix((bell(NOTE(84), 0.4, 0.12, 0.3), 0, 0.8), (bell(NOTE(79), 0.5, 0.18, 0.3), 0.13, 0.8),
               (osc(sweep(500, 900, 0.05, 4), 0.05) * env_exp(0.05, 0.015, 0.002), 0, 0.3))


def recipe_new(rng):
    """New recipe learned: a page swish and a rising sparkle."""
    sw = sweep_bp(noise(0.25, rng), 1500, 5000, q=1.3) * env_exp(0.25, 0.08, 0.04)
    sp = [(bell(NOTE(n), 0.5, 0.14, 0.25), 0.08 + i * 0.05, 0.5) for i, n in enumerate([79, 84, 88, 91])]
    return mix((sw, 0, 0.3), *sp)


def museum_place(rng):
    """Placing a find in the museum: a soft thunk on the stand and a gentle glassy chord."""
    th = mix((boom(170, 100, 0.12, 0.025), 0, 1.0), (knock(rng, 420, 0.1, 0.02), 0, 0.4))
    ch = chord([72, 79, 84, 88], 1.0, 0.35, spread=0.04, gains=[0.6, 0.5, 0.45, 0.35])
    return mix((th, 0, 0.8), (ch, 0.06, 0.6))


def trash(rng):
    """Into the recycler: a crumple, a drop and a soft low 'whoomp' as it's taken."""
    crum = [(puff(rng, 0.03, 1500, 6000, 0.006, 0.001), rng.uniform(0, 0.14), rng.uniform(0.15, 0.4)) for _ in range(9)]
    drop = mix((boom(180, 90, 0.15, 0.03), 0, 0.7), (puff(rng, 0.04, 300, 1200, 0.008), 0, 0.4))
    suck = osc(sweep(260, 90, 0.3, 3), 0.3) * env_exp(0.3, 0.09, 0.04)
    return mix(*crum, (drop, 0.16, 1.0), (suck, 0.2, 0.45))


def sleep(rng):
    """Going to bed: a slow falling lullaby (G E D C) on soft bells over a warm hum."""
    seq = [(79, 0.0), (76, 0.25), (74, 0.5), (72, 0.8)]
    parts = [(bell(NOTE(n), 0.9, 0.35, 0.15, attack=0.02), o, 0.6) for n, o in seq]
    d = 1.6
    t = t_(d)
    pad = lp(osc(NOTE(48), d) + 0.5 * osc(NOTE(55), d) + 0.3 * osc(NOTE(60) * 1.002, d), 900)
    pad *= np.clip(t / 0.4, 0, 1) * np.clip((d - t) / 0.8, 0, 1)
    return mix(*parts, (pad, 0, 0.3))


def eat(rng):
    """Eating: two or three soft crunchy bites ('nom')."""
    parts = []
    n = rng.integers(2, 4)
    for k in range(n):
        o = k * rng.uniform(0.09, 0.12)
        parts += [(puff(rng, 0.06, 1200, 5000, 0.012, 0.001), o, 0.8), (boom(170, 110, 0.06, 0.012), o, 0.6)]
        parts += [(puff(rng, 0.01, 3000, 7000, 0.0015, 0.0002), o + rng.uniform(0.005, 0.03), 0.3)]
    return mix(*parts)


def coin(rng):
    """Buying or selling: a sweet two-note coin chime."""
    a, b = rng.choice([(88, 93), (88, 95), (91, 96)])
    return mix((bell(NOTE(a), 0.3, 0.06, 0.4), 0, 0.8), (bell(NOTE(b), 0.45, 0.12, 0.35), 0.06, 0.8))


def gift(rng):
    """Giving or getting a gift: warm rising notes and a soft sparkle."""
    parts = [(marimba(NOTE(n), 0.6, 0.15), i * 0.09, 0.7) for i, n in enumerate([72, 76, 79])]
    parts += [(bell(NOTE(84), 0.8, 0.3, 0.25), 0.27, 0.6), (bell(NOTE(88), 0.6, 0.2, 0.15), 0.3, 0.25)]
    return mix(*parts)


def quest(rng):
    """A goal or quest done: a cheerful little jingle (C E G E G C) on mallets and bells."""
    seq = [(72, 0.0), (76, 0.09), (79, 0.18), (76, 0.3), (79, 0.39), (84, 0.5)]
    parts = [(marimba(NOTE(n), 0.5, 0.12), o, 0.6) for n, o in seq]
    parts += [(chord([72, 76, 79, 84], 0.9, 0.3, maker=lambda f: bell(f, 0.9, 0.3, 0.2)), 0.5, 0.35)]
    return mix(*parts)


def deny(rng):
    """Can't do that: two soft low muted 'bup bup', the second lower."""
    def bup(f):
        d = 0.1
        return lp(osc(sweep(f * 1.08, f, d, 6), d) + 0.3 * osc(2 * f, d), 1200) * env_exp(d, 0.028, 0.002)
    return mix((bup(NOTE(62)), 0, 1.0), (bup(NOTE(57)), 0.09, 1.0))


def bell_ring(rng):
    """Soft bell (Tar'Besh's prayer, Tikka's music box, the lanterns, festivals): a warm, gentle glass bell."""
    d = 2.2
    f = NOTE(76)
    y = tone(f, d, 0.7, 0.012, harm=((1, 1.0), (2.0, 0.25), (2.76, 0.12), (5.4, 0.04)))
    y += 0.25 * tone(f * 0.5, d, 0.9, 0.02)
    return lp(y, 3000)


def mail_waiting(rng):
    """Morning post: a soft two-note doorbell (E then C) on warm bells."""
    return mix((bell(NOTE(76), 0.8, 0.3, 0.2, attack=0.008), 0, 1.0), (bell(NOTE(72), 1.0, 0.4, 0.2, attack=0.008), 0.32, 1.0))


# ================================================================ combat and health
def hit(rng):
    """A punch or hit landing: a soft, punchy 'thwap'."""
    return mix((boom(rng.uniform(150, 180), 70, 0.2, 0.04), 0, 1.0), (puff(rng, 0.08, 600, 3000, 0.015, 0.0008), 0, 0.8),
               (puff(rng, 0.02, 2000, 6000, 0.003, 0.0003), 0, 0.3))


def hurt(rng):
    """You get hurt: a dull thud and a small falling 'oof' tone."""
    d = 0.3
    oof = lp(osc(sweep(NOTE(64), NOTE(57), d, 3), d) + 0.4 * osc(sweep(NOTE(76), NOTE(69), d, 3), d), 1500) * env_exp(d, 0.09, 0.008)
    return mix((hit(rng), 0, 0.9), (oof, 0.03, 0.6))


def pass_out(rng):
    """Passing out: a woozy falling slide, then a soft thump to the floor."""
    d = 0.6
    t = t_(d)
    f = sweep(NOTE(76), NOTE(60), d, 1.5) * (1 + 0.02 * np.sin(2 * np.pi * 6 * t))
    slide = lp(osc(f, d) + 0.35 * osc(2 * f, d), 1800) * np.clip(t / 0.02, 0, 1) * np.clip((d - t) / 0.2, 0, 1)
    th = mix((boom(130, 55, 0.35, 0.08), 0, 1.0), (puff(rng, 0.1, 200, 1200, 0.02), 0, 0.5))
    return mix((slide, 0, 0.5), (th, 0.55, 1.0))


def medpack(rng):
    """Using a health pack: a soft hiss and a warm rising heal chime."""
    hiss = bp(noise(0.3, rng), 2000, 7000) * env_exp(0.3, 0.08, 0.02)
    ch = [(bell(NOTE(n), 0.5, 0.16, 0.2), 0.08 + i * 0.07, 0.6) for i, n in enumerate([76, 81, 85, 88])]
    return mix((hiss, 0, 0.35), *ch)


def bug_noise(rng):
    """Hitting a bug: a squishy pat and a short chitter."""
    d = 0.25
    t = t_(d)
    f = rng.uniform(1100, 1400)
    chit = osc(f * (1 + 0.08 * np.sin(2 * np.pi * 70 * t)), d) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 34 * t)))
    chit = bp(chit, 600, 4000) * env_exp(d, 0.07, 0.01)
    squish = mix((boom(200, 110, 0.1, 0.02), 0, 0.8), (puff(rng, 0.06, 400, 2000, 0.012), 0, 0.6))
    return mix((squish, 0, 1.0), (chit, 0.03, 0.4))


def enemy_die(rng):
    """An enemy defeated: a pop and a little falling 'poof' with sparkle."""
    d = 0.35
    poof = sweep_lp(noise(d, rng), 4000, 500) * env_exp(d, 0.1, 0.005)
    pop = osc(sweep(700, 250, 0.12, 3), 0.12) * env_exp(0.12, 0.04, 0.002)
    sp = [(bell(NOTE(n), 0.3, 0.07, 0.2), 0.06 + i * 0.04, 0.25) for i, n in enumerate([91, 88, 84])]
    return mix((pop, 0, 0.8), (poof, 0, 0.5), *sp)


# ================================================================ the prologue (lengths kept for the timeline)
def beam_charge(rng):
    """The Mother-Drone's beam charging: a rising energy whine with crackle (1.7 s)."""
    d = 1.7
    t = t_(d)
    a = (t / d) ** 1.5 * np.clip((d - t) / 0.08, 0, 1)
    f = sweep(150, 900, d, 1.5)
    y = lp(osc(f, d) + 0.5 * osc(f * 2.01, d) + 0.3 * osc(f * 1.5, d), 3500) * a * (1 + 0.15 * np.sin(2 * np.pi * 11 * t))
    return mix((y, 0, 0.7), (crackles(rng, d, 30, 2000, 7000, (0.1, 0.5)) * a, 0, 0.5))


def crash_impact(rng):
    """The crash: a huge impact, metal and rock debris and a long settling rumble (3 s)."""
    d = 3.0
    b = boom(75, 25, d, 0.6)
    burst = sweep_lp(noise(d, rng), 6000, 200, curve=3) * env_exp(d, 0.4, 0.002)
    rumble = lp(noise(d, rng), 150) * env_exp(d, 1.0, 0.01) * (1 + 0.5 * slow_noise(rng, d, 6))
    bits = [(knock(rng, rng.uniform(300, 900), 0.1, 0.02), rng.uniform(0.2, 2.2), rng.uniform(0.05, 0.2)) for _ in range(18)]
    return mix((b, 0, 1.0), (burst, 0, 0.8), (rumble, 0, 1.0), *bits, dur=d)


def hull_groan(rng):
    """The hull straining: a slow, low creaking moan (2.4 s)."""
    d = 2.4
    t = t_(d)
    f = 70 * (1 + 0.25 * slow_noise(rng, d, 2))
    body = sum(osc(f * h, d) / h for h in (1, 2, 3, 4.1, 5.3))
    body = sweep_bp(body, 200, 500, q=2.0, curve=1) * (0.6 + 0.4 * np.abs(slow_noise(rng, d, 9)))
    a = np.clip(t / 0.4, 0, 1) * np.clip((d - t) / 0.6, 0, 1)
    creak = bp(noise(d, rng), 400, 1500) * (np.abs(slow_noise(rng, d, 25)) ** 3) * a
    return mix((body * a, 0, 0.9), (creak, 0, 0.4))


def water_drip(rng):
    """Drips in the dark: two or three small plops (0.9 s)."""
    parts = []
    for o in (0.05, 0.4, 0.7)[: rng.integers(2, 4)]:
        f = rng.uniform(900, 1400)
        dd = 0.08
        parts.append((osc(sweep(f * 0.6, f * 1.6, dd, 4), dd) * env_exp(dd, 0.02, 0.002), o, rng.uniform(0.6, 1.0)))
    return mix(*parts, dur=0.9)


def radio_static(rng):
    """A radio trying to reach someone: soft static with little tuning chirps (1.8 s)."""
    d = 1.8
    t = t_(d)
    a = np.clip(t / 0.1, 0, 1) * np.clip((d - t) / 0.3, 0, 1)
    st = bp(noise(d, rng), 800, 5000) * a * (0.6 + 0.4 * np.abs(slow_noise(rng, d, 14)))
    chirps = [(osc(sweep(f, f * rng.uniform(0.6, 1.6), 0.12, 2), 0.12) * env_exp(0.12, 0.04, 0.01), rng.uniform(0.1, 1.4), 0.25)
              for f in rng.uniform(600, 1800, 4)]
    return mix((st, 0, 0.7), *[(bp(c, 400, 3000), o, g) for c, o, g in chirps])


def power_down(rng):
    """Power failing: a hum winding down, a last flicker and a click (2.6 s)."""
    d = 2.6
    t = t_(d)
    f = sweep(120, 30, d, 2)
    hum = lp(osc(f, d) + 0.5 * osc(2 * f, d) + 0.3 * osc(3 * f, d), 1200) * np.clip((d - 0.2 - t) / 1.2, 0, 1)
    whine = osc(sweep(1800, 200, d, 2.5), d) * env_exp(d, 0.7, 0.01)
    return mix((hum, 0, 0.8), (lp(whine, 3000), 0, 0.1), (knock(rng, 700, 0.06, 0.012), d - 0.15, 0.4))


def hull_tear(rng):
    """The hull tearing open: a ripping strain, a crack and rushing air (2.2 s)."""
    d = 2.2
    t = t_(d)
    a = np.clip(t / 0.3, 0, 1) * np.exp(-np.maximum(0, t - 0.9) / 0.5)
    rip = sweep_bp(noise(d, rng), 300, 2500, q=2.5, curve=1.5) * a * (0.5 + 0.5 * np.abs(slow_noise(rng, d, 40)))
    air = sweep_lp(hp(noise(d, rng), 300), 7000, 1500, curve=2) * np.clip((t - 0.9) / 0.05, 0, 1) * np.exp(-np.maximum(0, t - 0.9) / 0.6)
    crack = mix((boom(120, 45, 0.6, 0.15), 0, 1.0), (puff(rng, 0.05, 800, 5000, 0.01, 0.0005), 0, 0.8))
    return mix((rip, 0, 0.6), (crack, 0.9, 0.9), (air, 0, 0.5))


def fire_crackle(rng):
    """Small fires after the crash: soft roar and crackle (2 s)."""
    d = 2.0
    t = t_(d)
    a = np.clip(t / 0.3, 0, 1) * np.clip((d - t) / 0.5, 0, 1)
    roar = lp(noise(d, rng), 400) * (0.8 + 0.2 * slow_noise(rng, d, 4))
    return mix((roar * a, 0, 0.5), (crackles(rng, d, 28) * a, 0, 0.7))


# ================================================================ ambient beds (seamless loops)
def amb_caves(rng):
    """Caves: a deep, dark air hum, slow breathing wind and distant drips (60 s loop)."""
    L, x = 60.0, 4.0
    d = L + x
    t = t_(d)
    drone = lp(osc(55, d) + 0.6 * osc(82.4 * (1 + 0.002 * np.sin(2 * np.pi * 0.07 * t)), d) + 0.3 * osc(110.3, d), 300)
    drone *= 0.8 + 0.2 * slow_noise(rng, d, 0.1)
    wind = bp(noise(d, rng), 200, 900) * (0.5 + 0.5 * slow_noise(rng, d, 0.15)) ** 2
    y = drone * 0.5 + wind * 0.6
    drops = np.zeros(len(y))
    for _ in range(26):
        f = rng.uniform(800, 1600)
        dd = 0.1
        dr = osc(sweep(f * 0.6, f * 1.5, dd, 4), dd) * env_exp(dd, 0.02, 0.002)
        dr = reverb(dr, rng, size=1.6, wet=0.9, damp=2500)
        i = int(rng.uniform(0, L - 2) * SR)
        drops[i:i + len(dr)] += dr * rng.uniform(0.04, 0.12)
    return loopify(y + drops, L)


def amb_space(rng):
    """Space: a soft, wide hum with slow shifting air and a faint far shimmer (26 s loop)."""
    L, x = 26.0, 3.0
    d = L + x
    t = t_(d)
    hum = sum(osc(f * (1 + 0.003 * np.sin(2 * np.pi * r * t)), d) * g for f, r, g in
              ((65.4, 0.05, 1.0), (98.0, 0.07, 0.6), (130.8, 0.04, 0.35), (196.0, 0.09, 0.15)))
    hum = lp(hum, 600) * (0.85 + 0.15 * slow_noise(rng, d, 0.08))
    air = bp(noise(d, rng), 300, 1500) * (0.4 + 0.6 * (0.5 + 0.5 * slow_noise(rng, d, 0.1)))
    shim = sum(osc(f, d) * (0.5 + 0.5 * slow_noise(rng, d, 0.12)) ** 3 for f in (NOTE(88), NOTE(95), NOTE(100)))
    return loopify(hum * 0.5 + air * 0.25 + shim * 0.02, L)




# ================================================================ menus and status (29 Nov; files only, the game has no hooks for these yet)
def ui_close(rng):
    """Closing the datapad: its two opening notes reversed (D6 then G5)."""
    return mix((pluck(NOTE(86), 0.16, 0.05), 0, 0.8), (pluck(NOTE(79), 0.22, 0.07), 0.065, 1.0))


def ui_hover(rng):
    """Barely-there tick for the pointer over a button."""
    return pluck(rng.uniform(1150, 1300), 0.04, 0.008, 0.1)


def money_tally(rng):
    """The day's earnings counting up: a tiny bright coin pip (repeats)."""
    f = NOTE(rng.choice([88, 91]))
    return mix((bell(f, 0.09, 0.025, 0.25), 0, 1.0), (bell(f * 1.5, 0.07, 0.015, 0.1), 0.012, 0.35))


def save(rng):
    """Saved: three soft rising notes (G5 B5 D6) and a warm low G."""
    parts = [(pluck(NOTE(n), 0.35, 0.12, 0.2), i * 0.075, 0.8) for i, n in enumerate([79, 83, 86])]
    return mix(*parts, (tone(NOTE(67), 0.7, 0.3, 0.03), 0.15, 0.35))


def power_bar(rng):
    """Ship power: one bar filled. A short soft electric 'bip' going up."""
    d = 0.07
    f = rng.uniform(560, 620)
    return lp(osc(sweep(f, f * 1.25, d, 5), d) + 0.25 * osc(sweep(2 * f, 2.5 * f, d, 5), d), 3000) * env_exp(d, 0.022, 0.002)


def low_energy(rng):
    """Tired: three soft notes sighing downward with a slight wobble."""
    parts = []
    for i, n in enumerate([76, 72, 67]):
        d = 0.32
        f = NOTE(n) * (1 + 0.008 * np.sin(2 * np.pi * 5 * t_(d)))
        parts.append((lp(osc(f, d) + 0.3 * osc(2 * f, d), 2000) * env_exp(d, 0.11, 0.01), i * 0.14, 1.0 - 0.1 * i))
    return mix(*parts)


def heart_up(rng):
    """Friendship up: a quick rising sparkle (C6 E6 G6 C7) over a soft note."""
    parts = [(bell(NOTE(n), 0.5, 0.15, 0.25), i * 0.055, 0.7) for i, n in enumerate([84, 88, 91, 96])]
    return mix(*parts, (tone(NOTE(72), 0.6, 0.25, 0.02, harm=((1, 1), (2, 0.2))), 0, 0.35))


# ================================================================ fishing (29 Nov; fishing isn't built yet, so nothing plays these)
def _splash(rng, d=0.5, size=1.0):
    """Water splash: a bright burst that settles, with a few droplets."""
    t = t_(d)
    burst = bp(noise(d, rng), 1200, 9000) * env_exp(d, 0.07 * size, 0.004)
    body = bp(noise(d, rng), 300, 1500) * env_exp(d, 0.05 * size, 0.003)
    drops = []
    for _ in range(int(6 * size)):
        f = rng.uniform(900, 1800)
        drops.append((osc(sweep(f * 0.7, f * 1.5, 0.05, 4), 0.05) * env_exp(0.05, 0.012, 0.002), rng.uniform(0.05, d * 0.7),
                      rng.uniform(0.1, 0.25)))
    return mix((burst, 0, 0.6), (body, 0, 0.6), *drops)


def _bloop(f0, f1, d=0.14, decay=0.04):
    return osc(sweep(f0, f1, d, 4), d) * env_exp(d, decay, 0.003)


def fish_cast(rng):
    """Casting: a rod whoosh and the line zipping out."""
    d = 0.4
    t = t_(d)
    zip_ = bp(noise(d, rng), 4000, 9000) * np.exp(-((t - 0.18) / 0.1) ** 2) * (0.7 + 0.3 * np.sin(2 * np.pi * 90 * t))
    return mix((whoosh(rng, 0.3, 600, 2800, q=1.2, peak=0.35, width=0.25), 0, 1.0), (zip_, 0.05, 0.35))


def fish_plop(rng):
    """The bobber landing: a round 'bloop' and a little splash."""
    f = rng.uniform(260, 320)
    return mix((_bloop(f * 0.6, f * 1.4, 0.16, 0.05), 0, 1.0), (_splash(rng, 0.35, 0.5), 0, 0.35))


def fish_nibble(rng):
    """A nibble: the bobber dips softly once or twice."""
    f = rng.uniform(380, 450)
    parts = [(_bloop(f * 0.7, f * 1.2, 0.08, 0.02), 0, 0.8)]
    if rng.random() < 0.6:
        parts.append((_bloop(f * 0.75, f * 1.25, 0.08, 0.02), rng.uniform(0.11, 0.15), 0.6))
    return mix(*parts)


def fish_bite(rng):
    """A bite! The bobber plunges, with a bright little alert ping."""
    plunge = mix((_bloop(220, 120, 0.2, 0.06), 0, 1.0), (_splash(rng, 0.4, 0.7), 0, 0.45))
    ping = mix((bell(NOTE(88), 0.4, 0.1, 0.3), 0, 0.6), (bell(NOTE(95), 0.5, 0.15, 0.3), 0.06, 0.6))
    return mix((plunge, 0, 1.0), (ping, 0.04, 0.7))


def fish_reel(rng):
    """Reeling in: a soft, quick ratchet of little clicks (1 s seamless loop; pitch it up to reel faster)."""
    L = 1.0
    d = L + 0.2
    y = np.zeros(int(SR * d))
    n = int(d * 28)
    for k in range(n):
        f = rng.uniform(2200, 2600)
        c = (osc(f, 0.012) * env_exp(0.012, 0.0018, 0.0002) + 0.5 * bp(noise(0.012, rng), 2500, 8000) * env_exp(0.012, 0.0012, 0.0002))
        i = int((k / 28 + rng.uniform(-0.002, 0.002)) * SR)
        if 0 <= i < len(y) - len(c):
            y[i:i + len(c)] += c * (1.0 if k % 2 == 0 else 0.7)
    hum = lp(noise(d, rng), 1200) * 0.08
    return loopify(y + hum, L)


def fish_strain(rng):
    """The line pulled tight: a taut, wavering whine (play it while the fish fights)."""
    d = 0.7
    t = t_(d)
    f = rng.uniform(780, 860) * (1 + 0.03 * slow_noise(rng, d, 9))
    a = np.clip(t / 0.08, 0, 1) * np.clip((d - t) / 0.2, 0, 1)
    y = lp(osc(f, d) + 0.4 * osc(2.01 * f, d) + 0.15 * osc(3.02 * f, d), 3500) * a
    creak = bp(noise(d, rng), 500, 1800) * (np.abs(slow_noise(rng, d, 20)) ** 3) * a
    return mix((y, 0, 0.5), (creak, 0, 0.4))


def fish_catch(rng):
    """Landed it: a splash out of the water and a happy little jingle."""
    seq = [(76, 0.0), (79, 0.08), (84, 0.16), (88, 0.26)]
    jingle = mix(*[(marimba(NOTE(n), 0.5, 0.12), o, 0.7) for n, o in seq],
                 (bell(NOTE(91), 0.8, 0.25, 0.25), 0.26, 0.4))
    return mix((_splash(rng, 0.6, 1.2), 0, 0.8), (_bloop(200, 500, 0.12, 0.03), 0, 0.5), (jingle, 0.18, 1.0))


def fish_escape(rng):
    """It got away: a splash, the line going slack ('bwoing') and a falling two-note."""
    d = 0.4
    t = t_(d)
    boing = osc(sweep(700, 250, d, 3) * (1 + 0.04 * np.sin(2 * np.pi * 18 * t)), d) * env_exp(d, 0.12, 0.005)
    return mix((_splash(rng, 0.5, 0.9), 0, 0.7), (lp(boing, 2500), 0.05, 0.4),
               (marimba(NOTE(67), 0.4, 0.12), 0.3, 0.6), (marimba(NOTE(62), 0.6, 0.18), 0.48, 0.6))


def fish_splash(rng):
    """A fish jumping somewhere on the lake (ambient): a small splash and ripple."""
    return mix((_splash(rng, 0.5, 0.8), 0, 1.0), (_bloop(300, 180, 0.15, 0.05), 0.02, 0.4))



# ================================================================ Everlight Falls (29 Nov; the planet isn't in the game yet, so nothing plays these)
# A tidally locked twilight world: the village by the falls, Upper Lake, Timber Reach (logging) and Nightfall Forest
# (night side: the Warden, ward posts, shade crawlers, hollow stalkers and the gloamhound).
def _wood_knock(rng, f, d=0.2, decay=0.04):
    """A woody thock: low modes of a log, no ring."""
    return knock(rng, f, d, decay, ((1, 1.0), (1.58, 0.5), (2.37, 0.25), (3.4, 0.1)))


def _crack(rng, bright=1.0):
    """One sharp splintering crack."""
    return mix((puff(rng, 0.04, 900, 6000, 0.006 * bright, 0.0003), 0, 1.0),
               (_wood_knock(rng, rng.uniform(380, 650), 0.1, 0.018), 0, 0.5))


def axe_chop(rng):
    """Axe into a trunk: a woody thock with a little bite of wood chips."""
    chips = [(puff(rng, 0.02, 1500, 5000, 0.003, 0.0003), rng.uniform(0.004, 0.05), rng.uniform(0.1, 0.3)) for _ in range(4)]
    return mix((_wood_knock(rng, rng.uniform(210, 260), 0.25, 0.05), 0, 1.0), (boom(150, 95, 0.15, 0.03), 0, 0.7),
               (puff(rng, 0.03, 800, 3500, 0.007, 0.0004), 0, 0.8), *chips)


def tree_crack(rng):
    """A tree about to go: a creaking groan and cracks coming faster (~1.6 s)."""
    d = 1.6
    t = t_(d)
    a = np.clip(t / 0.2, 0, 1) * np.clip((d - t) / 0.15, 0, 1)
    groan = sweep_bp(bp(noise(d, rng), 150, 1500), 500, 300, q=3.0, curve=1) * (np.abs(slow_noise(rng, d, 14)) ** 2) * a
    cracks = [(_crack(rng), o, g) for o, g in ((0.15, 0.4), (0.6, 0.5), (0.95, 0.6), (1.15, 0.7), (1.3, 0.85), (1.42, 1.0))]
    return mix((groan, 0, 0.6), *cracks)


def tree_fall(rng):
    """A tree coming down: leaves rushing, a heavy thud and branches settling (~1.8 s)."""
    d = 0.7
    t = t_(d)
    rush = bp(noise(d, rng), 1500, 8000) * (t / d) ** 2
    thud = mix((boom(95, 38, 1.0, 0.22), 0, 1.0), (puff(rng, 0.15, 200, 1200, 0.04, 0.002), 0, 0.8))
    crash = bp(noise(0.6, rng), 2000, 8000) * env_exp(0.6, 0.15, 0.005)
    bits = [(_wood_knock(rng, rng.uniform(300, 700), 0.12, 0.025), 0.75 + rng.uniform(0.05, 0.6), rng.uniform(0.15, 0.35))
            for _ in range(6)]
    return mix((rush, 0, 0.5), (thud, 0.7, 1.0), (crash, 0.7, 0.45), *bits)


def log_split(rng):
    """Splitting a log: the chop, a bright crack, and the two halves knocking down."""
    return mix((axe_chop(rng), 0, 0.8), (_crack(rng, 1.4), 0.03, 0.9),
               (_wood_knock(rng, rng.uniform(320, 380), 0.15, 0.03), 0.2, 0.5), (_wood_knock(rng, rng.uniform(400, 460), 0.15, 0.03), 0.28, 0.4))


def stump_break(rng):
    """Pulling a stump: a crunching crack, roots tearing, and a thump."""
    d = 0.45
    rip = sweep_bp(noise(d, rng), 600, 2500, q=2.0, curve=2) * env_exp(d, 0.15, 0.03) * (0.5 + 0.5 * np.abs(slow_noise(rng, d, 50)))
    return mix((_crack(rng), 0, 1.0), (rip, 0.03, 0.6), (boom(140, 70, 0.3, 0.06), 0.35, 0.9),
               (puff(rng, 0.12, 300, 1500, 0.025), 0.35, 0.5))


def saw_cut(rng):
    """Sawing at the saw shed: four rasping strokes (~2 s)."""
    parts = []
    for k in range(4):
        d = rng.uniform(0.34, 0.4)
        t = t_(d)
        a = np.sin(np.pi * t / d) ** 0.7
        up = k % 2 == 0
        rasp = bp(noise(d, rng), 1500, 5500) * a * (0.6 + 0.4 * np.abs(np.sin(2 * np.pi * (70 if up else 55) * t)))
        tonal = lp(osc(sweep(900 if up else 760, 760 if up else 900, d, 1), d), 2000) * a * 0.15
        parts.append((rasp + tonal, k * 0.48, 1.0))
    return mix(*parts)


def shuttle_land(rng):
    """The shuttle setting down on the apron: engines easing off, a hiss and a soft touchdown (~2.2 s)."""
    d = 2.2
    t = t_(d)
    eng = lp(noise(d, rng), 500) * np.clip(t / 0.3, 0, 1) * np.clip((1.6 - t) / 0.6, 0, 1)
    whine = lp(osc(sweep(700, 220, d, 1.5), d), 2000) * np.clip(t / 0.3, 0, 1) * np.clip((1.7 - t) / 0.7, 0, 1)
    hiss = sweep_lp(hp(noise(1.0, rng), 500), 7000, 1500) * env_exp(1.0, 0.3, 0.02)
    touch = mix((boom(110, 50, 0.5, 0.12), 0, 1.0), (puff(rng, 0.06, 200, 1200, 0.012), 0, 0.6))
    return mix((eng, 0, 0.8), (whine, 0, 0.12), (touch, 1.35, 0.9), (hiss, 1.4, 0.35))


def ward_place(rng):
    """Setting a ward post: a firm thunk into the ground and a wooden knock."""
    return mix((boom(150, 80, 0.2, 0.04), 0, 1.0), (puff(rng, 0.06, 250, 1300, 0.012), 0, 0.6),
               (_wood_knock(rng, 330, 0.18, 0.035), 0.01, 0.6))


def ward_light(rng):
    """A ward post lighting: a soft breath of flame, two warm notes and a gentle hum that fades."""
    d = 1.2
    t = t_(d)
    flame = sweep_lp(noise(0.5, rng), 400, 2500, curve=5) * np.clip(t_(0.5) / 0.05, 0, 1) * np.exp(-t_(0.5) / 0.15)
    hum = lp(osc(NOTE(55), d) + 0.5 * osc(NOTE(62), d), 900) * np.clip(t / 0.2, 0, 1) * np.exp(-t / 0.5)
    return mix((flame, 0, 0.5), (bell(NOTE(79), 0.8, 0.25, 0.2), 0.08, 0.6), (bell(NOTE(86), 0.9, 0.3, 0.2), 0.18, 0.5),
               (hum, 0.05, 0.3))


# ---- shade crawler: small, shadowy, skittering
def crawler_skitter(rng):
    """Shade crawler moving: a quick run of tiny leg clicks."""
    n = rng.integers(8, 13)
    parts = []
    for k in range(n):
        f = rng.uniform(2200, 3200)
        c = osc(f, 0.012) * env_exp(0.012, 0.0015, 0.0002) + 0.6 * bp(noise(0.012, rng), 2500, 7000) * env_exp(0.012, 0.001, 0.0002)
        parts.append((c, k * rng.uniform(0.022, 0.032), rng.uniform(0.4, 1.0)))
    return mix(*parts)


def crawler_hiss(rng):
    """Shade crawler attacking: a breathy hiss with a chitter."""
    d = 0.35
    t = t_(d)
    hiss = bp(noise(d, rng), 2000, 6500) * np.clip(t / 0.03, 0, 1) * np.exp(-t / 0.12)
    f = rng.uniform(1500, 1800)
    chit = bp(osc(f * (1 + 0.1 * np.sin(2 * np.pi * 60 * t)), d) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 40 * t))), 800, 4000)
    return mix((hiss, 0, 0.8), (chit * env_exp(d, 0.08, 0.005), 0.02, 0.35))


def crawler_hurt(rng):
    """Shade crawler hit: a squeaky chirp and a soft squish."""
    d = 0.12
    f = rng.uniform(1600, 1900)
    chirp = osc(sweep(f, f * 1.4, d, 4), d) * env_exp(d, 0.03, 0.002)
    return mix((chirp, 0, 0.6), (boom(220, 120, 0.1, 0.02), 0, 0.7), (puff(rng, 0.05, 500, 2500, 0.01), 0, 0.5))


def crawler_die(rng):
    """Shade crawler gone: a falling chirp and a soft poof of shadow."""
    d = 0.3
    chirp = osc(sweep(1800, 600, d, 3), d) * env_exp(d, 0.08, 0.003)
    poof = sweep_lp(noise(0.5, rng), 3000, 300) * env_exp(0.5, 0.12, 0.01)
    return mix((chirp, 0, 0.5), (poof, 0.02, 0.6), (boom(180, 90, 0.15, 0.03), 0, 0.5))


# ---- hollow stalker: a hollow, bark-skinned thing
def _hollow(rng, f0, f1, d, formants=(320, 640)):
    """Breath through a hollow log: noise and a soft tone through two narrow resonances."""
    t = t_(d)
    f = sweep(f0, f1, d, 1.5) * (1 + 0.01 * np.sin(2 * np.pi * 5 * t))
    src = 0.6 * (osc(f, d) + 0.5 * osc(2 * f, d) + 0.3 * osc(3 * f, d)) + 0.5 * noise(d, rng)
    return sum(bp(src, fm * 0.92, fm * 1.08) * g for fm, g in zip(formants, (1.0, 0.6)))


def stalker_moan(rng):
    """Hollow stalker noticing you: a low hollow moan, eerie but soft (~1 s)."""
    d = 1.0
    t = t_(d)
    a = np.clip(t / 0.25, 0, 1) * np.clip((d - t) / 0.35, 0, 1)
    return _hollow(rng, rng.uniform(150, 170), rng.uniform(120, 135), d) * a


def stalker_swipe(rng):
    """Hollow stalker swiping: a heavy whoosh ending in a hollow knock."""
    return mix((whoosh(rng, 0.3, 400, 2000, q=1.1, peak=0.45, width=0.22), 0, 0.9),
               (_wood_knock(rng, rng.uniform(170, 200), 0.2, 0.05), 0.2, 0.7))


def stalker_hurt(rng):
    """Hollow stalker hit: a hollow 'tok' with a short resonant ring."""
    f = rng.uniform(260, 300)
    body = _hollow(rng, f, f * 0.9, 0.25, (f * 1.2, f * 2.4)) * env_exp(0.25, 0.06, 0.003)
    return mix((_wood_knock(rng, f * 0.8, 0.2, 0.04), 0, 0.9), (body, 0, 0.8))


def stalker_die(rng):
    """Hollow stalker falling apart: bark crumbling and a falling hollow sigh (~1 s)."""
    d = 0.9
    t = t_(d)
    sigh = _hollow(rng, 170, 90, d) * np.clip(t / 0.05, 0, 1) * np.exp(-t / 0.35)
    bits = [(_wood_knock(rng, rng.uniform(300, 800), 0.1, 0.02), rng.uniform(0.05, 0.6), rng.uniform(0.15, 0.4)) for _ in range(7)]
    return mix((sigh, 0, 0.9), (boom(130, 60, 0.4, 0.08), 0.4, 0.6), *bits)


# ---- gloamhound: the big one
def _growl(rng, f, d, rough=0.6):
    t = t_(d)
    ff = f * (1 + 0.03 * slow_noise(rng, d, 6))
    saw = sum(osc(ff * h, d) / h for h in range(1, 9))
    am = 0.55 + 0.45 * np.abs(np.sin(2 * np.pi * rng.uniform(22, 28) * t + slow_noise(rng, d, 10)))
    y = lp(saw * am, 1200) + rough * lp(bp(noise(d, rng), 200, 1500) * am, 1500)
    return y


def hound_growl(rng):
    """Gloamhound growling: a low, rumbling warning (~1 s)."""
    d = 1.0
    t = t_(d)
    return _growl(rng, rng.uniform(70, 85), d) * np.clip(t / 0.15, 0, 1) * np.clip((d - t) / 0.3, 0, 1)


def hound_howl(rng):
    """Gloamhound howling across Nightfall: a long, rising-and-falling call (~1.8 s)."""
    d = 1.8
    t = t_(d)
    shape = np.interp(t, [0, 0.35, 1.0, 1.8], [330, 560, 520, 380])
    f = shape * (1 + 0.012 * np.sin(2 * np.pi * 5.5 * t))
    src = sum(osc(f * h, d) * 0.7 ** h for h in range(1, 6))
    voice = bp(src, 500, 1400) + 0.4 * bp(src, 1800, 2600)
    a = np.clip(t / 0.25, 0, 1) * np.clip((d - t) / 0.6, 0, 1)
    return voice * a + 0.05 * bp(noise(d, rng), 1000, 4000) * a


def hound_bite(rng):
    """Gloamhound biting: a quick jaw snap with a burst of growl."""
    snap = mix((knock(rng, rng.uniform(900, 1100), 0.06, 0.008), 0, 1.0), (puff(rng, 0.03, 1500, 6000, 0.004, 0.0002), 0, 0.6))
    g = _growl(rng, 90, 0.3) * env_exp(0.3, 0.09, 0.01)
    return mix((g, 0, 0.6), (snap, 0.05, 0.9), (boom(140, 80, 0.12, 0.025), 0.05, 0.5))


def hound_hurt(rng):
    """Gloamhound hit: a sharp yelp."""
    d = 0.25
    t = t_(d)
    f = np.interp(t, [0, 0.05, 0.25], [500, 900, 450])
    src = sum(osc(f * h, d) * 0.6 ** h for h in range(1, 5))
    return mix((bp(src, 400, 2500) * env_exp(d, 0.08, 0.004), 0, 0.8), (boom(150, 80, 0.12, 0.025), 0, 0.6))


def hound_die(rng):
    """Gloamhound defeated: a falling whimper and a heavy body landing (~1.2 s)."""
    d = 0.8
    t = t_(d)
    f = np.interp(t, [0, 0.2, 0.8], [620, 520, 260]) * (1 + 0.02 * np.sin(2 * np.pi * 7 * t))
    whimper = bp(sum(osc(f * h, d) * 0.6 ** h for h in range(1, 5)), 300, 2000) * np.clip(t / 0.03, 0, 1) * np.exp(-t / 0.35)
    thud = mix((boom(90, 40, 0.8, 0.18), 0, 1.0), (puff(rng, 0.15, 200, 1200, 0.04, 0.002), 0, 0.7))
    return mix((whimper, 0, 0.7), (thud, 0.55, 1.0), (bp(noise(0.5, rng), 1500, 5000) * env_exp(0.5, 0.1, 0.01), 0.58, 0.15))


# ---- ambient loops (kept soft: Zachary found constant background beds annoying on the station)
def _rare_events(rng, d, L, every, maker, gain):
    y = np.zeros(int(SR * d))
    t = rng.uniform(0.5, every)
    while t < L - 2:
        e = maker(rng) * gain * rng.uniform(0.6, 1.0)
        i = int(t * SR)
        y[i:i + len(e)] += e[: len(y) - i]
        t += rng.uniform(every * 0.6, every * 1.4)
    return y


def _alien_bird(rng):
    """Two or three soft whistled notes."""
    calls = [[88, 84], [86, 91, 88], [83, 86], [91, 88, 84]]
    notes = calls[rng.integers(len(calls))]
    out = mix(*[(tone(NOTE(n) * rng.uniform(0.99, 1.01), 0.18, 0.06, 0.02), i * rng.uniform(0.12, 0.17), 1.0) for i, n in enumerate(notes)])
    return reverb(out, rng, size=1.2, wet=0.6, damp=4000)


def _insect(rng):
    """A short train of soft high chirps."""
    f = rng.uniform(3800, 4600)
    return mix(*[(osc(f, 0.03) * env_exp(0.03, 0.008, 0.004), k * 0.06, 1.0) for k in range(rng.integers(3, 7))])


def amb_everlight(rng):
    """Everlight village at twilight: leaves in a light wind, the falls far off, soft insects and the odd bird (40 s)."""
    L, x = 40.0, 3.0
    d = L + x
    wind = bp(noise(d, rng), 300, 2200) * (0.4 + 0.6 * (0.5 + 0.5 * slow_noise(rng, d, 0.12)))
    leaves = bp(noise(d, rng), 3000, 8000) * (0.5 + 0.5 * slow_noise(rng, d, 0.2)) ** 2
    falls = lp(noise(d, rng), 900) * 0.5
    y = wind * 0.35 + leaves * 0.08 + falls * 0.5
    y += _rare_events(rng, d, L, 6.0, _insect, 0.05) + _rare_events(rng, d, L, 9.0, _alien_bird, 0.12)
    return loopify(y, L)


def amb_falls(rng):
    """Near the waterfall: a full, soft roar with splashing texture (20 s; louder the closer you get)."""
    L, x = 20.0, 2.0
    d = L + x
    roar = lp(noise(d, rng), 2500) * (0.85 + 0.15 * slow_noise(rng, d, 0.5))
    body = bp(noise(d, rng), 200, 900) * (0.8 + 0.2 * slow_noise(rng, d, 1.5))
    splash = bp(noise(d, rng), 2000, 7000) * (0.5 + 0.5 * np.abs(slow_noise(rng, d, 8)))
    return loopify(roar * 0.5 + body * 0.6 + splash * 0.15, L)


def amb_stream(rng):
    """The stream through the village: soft babbling and little bubbles (20 s)."""
    L, x = 20.0, 2.0
    d = L + x
    wash = bp(noise(d, rng), 500, 3000) * (0.6 + 0.4 * slow_noise(rng, d, 1.0))
    y = wash * 0.25
    for _ in range(int(d * 14)):
        f = rng.uniform(500, 1400)
        dd = rng.uniform(0.03, 0.07)
        b = osc(sweep(f, f * rng.uniform(1.3, 1.9), dd, 3), dd) * env_exp(dd, dd / 3, 0.003)
        i = int(rng.uniform(0, d - 0.1) * SR)
        y[i:i + len(b)] += b * rng.uniform(0.03, 0.1)
    return loopify(y, L)


def amb_upper_lake(rng):
    """Upper Lake: slow, gentle laps at the shore and the odd plop (30 s)."""
    L, x = 30.0, 3.0
    d = L + x
    y = np.zeros(int(SR * d))
    t = 0.0
    while t < d - 3:
        ld = rng.uniform(1.6, 2.6)
        tt = t_(ld)
        lap = bp(noise(ld, rng), 300, 1800) * np.sin(np.pi * tt / ld) ** 2 * (0.6 + 0.4 * np.abs(slow_noise(rng, ld, 6)))
        i = int(t * SR)
        y[i:i + len(lap)] += lap * rng.uniform(0.5, 1.0)
        t += rng.uniform(2.2, 3.6)
    y += _rare_events(rng, d, L, 7.0, lambda r: _bloop(r.uniform(250, 400), r.uniform(500, 700), 0.12, 0.03), 0.15)
    y += lp(noise(d, rng), 400) * 0.08
    return loopify(y, L)


def _hoot(rng):
    """A far, soft two-note hoot."""
    f = rng.uniform(330, 380)
    h = mix((tone(f, 0.35, 0.12, 0.04, harm=((1, 1), (2, 0.15))), 0, 1.0), (tone(f * 0.84, 0.45, 0.16, 0.04, harm=((1, 1), (2, 0.15))), 0.4, 0.9))
    return reverb(lp(h, 1500), rng, size=1.8, wet=0.8, damp=2500)


def _twig(rng):
    return reverb(_crack(rng, 0.6), rng, size=1.2, wet=0.6, damp=3000)


def amb_nightfall(rng):
    """Nightfall Forest: a dark low wind, a faint glow-fungus shimmer, far hoots and the odd twig snapping (45 s)."""
    L, x = 45.0, 3.0
    d = L + x
    t = t_(d)
    wind = lp(noise(d, rng), 600) * (0.4 + 0.6 * (0.5 + 0.5 * slow_noise(rng, d, 0.08)))
    drone = lp(osc(55, d) + 0.5 * osc(82.4 * (1 + 0.003 * np.sin(2 * np.pi * 0.05 * t)), d), 300)
    shim = sum(osc(f, d) * (0.5 + 0.5 * slow_noise(rng, d, 0.1)) ** 3 for f in (NOTE(83), NOTE(90), NOTE(95)))
    y = wind * 0.45 + drone * 0.25 + shim * 0.015
    y += _rare_events(rng, d, L, 11.0, _hoot, 0.12) + _rare_events(rng, d, L, 8.0, _twig, 0.06)
    return loopify(y, L)



# ================================================================ more ambience (29 Nov, round two)
# Zachary on the old station bed (24 Nov): "a static noise in the background ... very annoying". So no broadband hiss:
# these beds are low, tonal and mostly quiet, with sparse distant events.
def _far(x, rng, size=1.6, wet=0.8, cut=2500):
    return reverb(lp(x, cut), rng, size=size, wet=wet, damp=cut)


def _station_event(rng):
    k = rng.integers(5)
    if k == 0:   # a far door
        return _far(mix((sweep_bp(noise(0.25, rng), 1200, 3000, q=1.5) * env_exp(0.25, 0.08, 0.04), 0, 0.5),
                        (boom(150, 90, 0.15, 0.03), 0.2, 0.8)), rng)
    if k == 1:   # a pipe ticking as it warms
        return _far(mix(*[(knock(rng, rng.uniform(1200, 1500), 0.05, 0.01), i * rng.uniform(0.15, 0.3), 0.6) for i in range(rng.integers(2, 4))]), rng)
    if k == 2:   # a soft distant chime
        return _far(mix((bell(NOTE(76), 0.6, 0.2, 0.15), 0, 0.6), (bell(NOTE(81), 0.8, 0.3, 0.15), 0.25, 0.5)), rng, 2.0, 0.9)
    if k == 3:   # a machine somewhere settling
        return _far(lp(osc(sweep(140, 95, 0.9, 1), 0.9), 600) * np.sin(np.pi * t_(0.9) / 0.9) ** 2, rng)
    return _far(knock(rng, rng.uniform(300, 420), 0.15, 0.03), rng)    # a far footfall or a dropped tool


def amb_station(rng):
    """The station: a soft low hum of air handling and, now and then, something far off (40 s)."""
    L, x = 40.0, 3.0
    d = L + x
    t = t_(d)
    hum = sum(osc(f * (1 + 0.002 * np.sin(2 * np.pi * r * t)), d) * g for f, r, g in ((60, 0.03, 1.0), (120, 0.05, 0.35), (180, 0.02, 0.12)))
    air = lp(noise(d, rng), 220) * (0.7 + 0.3 * slow_noise(rng, d, 0.07))
    y = hum * 0.25 + air * 0.6 + _rare_events(rng, d, L, 7.0, _station_event, 0.5)
    return loopify(y, L)


def _cricket(rng, d, f, rate, dist):
    """One cricket: chirps of 3-4 quick pulses, every `rate` seconds or so."""
    y = np.zeros(int(SR * d))
    t = rng.uniform(0, rate)
    while t < d - 0.2:
        n = rng.integers(3, 5)
        for k in range(n):
            p = osc(f * rng.uniform(0.995, 1.005), 0.014) * env_exp(0.014, 0.004, 0.002)
            i = int((t + k * 0.03) * SR)
            y[i:i + len(p)] += p
        t += rate * rng.uniform(0.85, 1.15)
    return lp(y, 9000 - 3000 * dist) * (1 - 0.6 * dist)


def amb_crickets(rng):
    """Night crickets: a few chirping at different distances over soft night air (30 s)."""
    L, x = 30.0, 2.0
    d = L + x
    y = sum(_cricket(rng, d, rng.uniform(3900, 4700), rng.uniform(0.5, 0.9), dist) for dist in (0.0, 0.3, 0.5, 0.7, 0.85))
    air = lp(noise(d, rng), 500) * 0.15
    return loopify(y * 0.5 + air, L)


def amb_ship(rng):
    """Inside your ship in a fight: a deep engine throb, soft air and the odd console blip (30 s)."""
    L, x = 30.0, 2.0
    d = L + x
    t = t_(d)
    eng = lp(sum(osc(f, d) * g for f, g in ((45, 1.0), (90, 0.5), (135, 0.2))), 300) * (0.8 + 0.2 * np.sin(2 * np.pi * 0.6 * t))
    air = lp(noise(d, rng), 300) * 0.5
    blip = lambda r: _far(pluck(NOTE(r.choice([84, 86, 88, 91])), 0.12, 0.03, 0.2), r, 0.8, 0.5, 4000)
    return loopify(eng * 0.4 + air * 0.4 + _rare_events(rng, d, L, 5.0, blip, 0.15), L)


def amb_space_storm(rng):
    """The storm sector: roiling wind, far thunder and the odd crackle of lightning (30 s)."""
    L, x = 30.0, 3.0
    d = L + x
    wind = sweep_lp(noise(d, rng), 400, 400) * (0.4 + 0.6 * (0.5 + 0.5 * slow_noise(rng, d, 0.2)))
    wind += bp(noise(d, rng), 300, 1200) * (0.5 + 0.5 * slow_noise(rng, d, 0.3)) ** 2 * 0.5
    thunder = lambda r: reverb(mix((boom(r.uniform(60, 80), 30, 2.0, 0.6), 0, 1.0),
                                   (lp(noise(2.0, r), 300) * env_exp(2.0, 0.6, 0.1), 0, 0.8)), r, size=2.5, wet=0.8, damp=800)
    zapc = lambda r: _far(crackles(r, 0.5, 60, 2000, 7000, (0.2, 0.8)) * env_exp(0.5, 0.15, 0.005), r, 1.2, 0.6, 7000)
    return loopify(wind * 0.5 + _rare_events(rng, d, L, 7.0, thunder, 0.5) + _rare_events(rng, d, L, 9.0, zapc, 0.25), L)


# ---- spooky Nightfall: one-shots to drop in at random, and a deeper loop for the ravines and the Warden's clearing
def spooky_creak(rng):
    """A slow wooden creak somewhere in the trees."""
    d = rng.uniform(0.8, 1.2)
    t = t_(d)
    f = sweep(rng.uniform(240, 300), rng.uniform(160, 200), d, 1)
    y = sweep_bp(bp(noise(d, rng), 100, 1500) + 0.4 * osc(f, d), 500, 280, q=4.0, curve=1)
    y *= (np.abs(slow_noise(rng, d, 18)) ** 2) * np.sin(np.pi * t / d)
    return _far(y, rng, 1.6, 0.6, 2000)


def spooky_whisper(rng):
    """A breathy, wordless whisper on the wind."""
    d = rng.uniform(0.9, 1.3)
    t = t_(d)
    src = noise(d, rng)
    f1, f2 = sweep(rng.uniform(600, 800), rng.uniform(900, 1200), d, 1), rng.uniform(2200, 2600)
    y = sweep_bp(src, f1[0], f1[-1], q=5.0, curve=1) + 0.6 * bp(src, f2 * 0.95, f2 * 1.05)
    y *= np.sin(np.pi * t / d) ** 2 * (0.5 + 0.5 * np.abs(slow_noise(rng, d, 7)))
    return _far(y, rng, 2.0, 0.8, 4000)


def spooky_call(rng):
    """A far, warbling call from something you can't see."""
    d = 1.2
    t = t_(d)
    f = np.interp(t, [0, 0.3, 1.2], [rng.uniform(500, 560), rng.uniform(420, 460), rng.uniform(260, 300)])
    f *= 1 + 0.03 * np.sin(2 * np.pi * 9 * t)
    y = bp(sum(osc(f * h, d) * 0.6 ** h for h in range(1, 5)), 300, 1800) * np.clip(t / 0.08, 0, 1) * np.exp(-t / 0.45)
    return _far(y, rng, 2.5, 0.9, 2500)


def spooky_knock(rng):
    """Two or three hollow knocks, far off, like something tapping a trunk."""
    n = rng.integers(2, 4)
    y = mix(*[(_wood_knock(rng, rng.uniform(180, 220), 0.2, 0.05), i * rng.uniform(0.35, 0.5), 1.0) for i in range(n)])
    return _far(y, rng, 2.0, 0.8, 2000)


def amb_nightfall_deep(rng):
    """Deep Nightfall (the ravines, the Warden's clearing): a slow uneasy drone, cold wind and things moving (45 s)."""
    L, x = 45.0, 3.0
    d = L + x
    t = t_(d)
    drone = lp(osc(55, d) + 0.7 * osc(58.3, d) + 0.4 * osc(82.4 * (1 + 0.004 * np.sin(2 * np.pi * 0.04 * t)), d), 260)
    wind = lp(noise(d, rng), 500) * (0.3 + 0.7 * (0.5 + 0.5 * slow_noise(rng, d, 0.07)))
    y = drone * 0.3 + wind * 0.45
    for maker, every, g in ((spooky_creak, 9.0, 0.35), (spooky_whisper, 13.0, 0.25), (spooky_call, 15.0, 0.25), (spooky_knock, 17.0, 0.3)):
        y += _rare_events(rng, d, L, every, maker, g)
    return loopify(y, L)



# ================================================================ skills, fishing extras, gifts, building (30 Nov)
def level_up(rng):
    """A skill levels up: a bright rising run (G C E G) into a held C chord with a sparkle."""
    seq = [(67, 0.0), (72, 0.08), (76, 0.16), (79, 0.24), (84, 0.36)]
    parts = [(marimba(NOTE(n), 0.5, 0.13), o, 0.7) for n, o in seq]
    parts += [(chord([72, 76, 79, 84], 1.1, 0.4, maker=lambda f: bell(f, 1.1, 0.4, 0.25)), 0.36, 0.45)]
    parts += [(bell(NOTE(n), 0.5, 0.12, 0.15), 0.5 + i * 0.05, 0.15) for i, n in enumerate([91, 96, 100])]
    return mix(*parts)


def perk_pick(rng):
    """Choosing a perk: a soft stamp and a warm, settled two-note chime (C then G above)."""
    stamp = mix((boom(170, 100, 0.12, 0.025), 0, 0.8), (puff(rng, 0.04, 400, 2000, 0.008), 0, 0.4))
    return mix((stamp, 0, 0.7), (bell(NOTE(72), 0.9, 0.3, 0.25), 0.05, 0.7), (bell(NOTE(79), 1.1, 0.4, 0.25), 0.17, 0.7),
               (tone(NOTE(60), 0.9, 0.35, 0.03), 0.05, 0.3))


def dial_hit(rng):
    """Fishing dial, a green: a bright little 'ding' with a click of the reel (pitched up with each hit)."""
    return mix((bell(NOTE(88), 0.3, 0.07, 0.3), 0, 0.9), (knock(rng, 2400, 0.03, 0.004), 0, 0.3))


def line_snap(rng):
    """A strand of the line snapping: a sharp 'twang' that drops."""
    d = 0.22
    t = t_(d)
    f = sweep(rng.uniform(1300, 1500), 500, d, 5) * (1 + 0.05 * np.sin(2 * np.pi * 45 * t))
    tw = (osc(f, d) + 0.4 * osc(2.01 * f, d)) * env_exp(d, 0.05, 0.001)
    return mix((lp(tw, 5000), 0, 0.8), (puff(rng, 0.02, 2500, 8000, 0.003, 0.0002), 0, 0.6))


def fish_treasure(rng):
    """A chest on the line: a splash, the lid creaking open and a shower of sparkles and coins."""
    d = 0.3
    creak = sweep_bp(noise(d, rng) + 0.5 * osc(sweep(300, 420, d, 1), d), 500, 900, q=4.0) * np.sin(np.pi * t_(d) / d) * 0.6
    sp = [(bell(NOTE(rng.choice([84, 88, 91, 96, 100])), 0.6, 0.16, 0.25), 0.5 + k * 0.05 + rng.uniform(0, 0.02), 0.3) for k in range(9)]
    return mix((_splash(rng, 0.5, 1.0), 0, 0.7), (creak, 0.25, 0.8), (chord([72, 79, 84], 1.0, 0.35), 0.5, 0.4), *sp)


def fish_junk(rng):
    """Just junk: a soggy plop, a drip and a little shrug of two falling notes."""
    return mix((_splash(rng, 0.35, 0.5), 0, 0.6), (_bloop(260, 150, 0.16, 0.05), 0.02, 0.8),
               (marimba(NOTE(64), 0.3, 0.09), 0.3, 0.5), (marimba(NOTE(60), 0.4, 0.12), 0.43, 0.5))


def gift_love(rng):
    """They love it: a delighted rising sparkle that blooms into a warm chord."""
    run = [(bell(NOTE(n), 0.5, 0.14, 0.25), i * 0.05, 0.55) for i, n in enumerate([76, 79, 84, 88, 91])]
    return mix(*run, (chord([72, 76, 79, 84], 1.2, 0.45), 0.25, 0.4), (bell(NOTE(96), 0.8, 0.25, 0.15), 0.3, 0.25))


def gift_like(rng):
    """They like it: two happy mallet notes going up."""
    return mix((marimba(NOTE(76), 0.4, 0.12), 0, 0.8), (marimba(NOTE(81), 0.6, 0.16), 0.1, 0.8), (bell(NOTE(88), 0.5, 0.15, 0.15), 0.1, 0.2))


def gift_dislike(rng):
    """They don't like it: two soft notes sagging down, a little wobbly. Gentle, not a buzzer."""
    def sag(n, d):
        t = t_(d)
        f = NOTE(n) * (1 - 0.03 * t / d) * (1 + 0.006 * np.sin(2 * np.pi * 6 * t))
        return lp(osc(f, d) + 0.3 * osc(2 * f, d), 1800) * env_exp(d, d / 3, 0.008)
    return mix((sag(67, 0.3), 0, 0.8), (sag(63, 0.45), 0.16, 0.8))


def build_place(rng):
    """Setting a piece of furniture or a wall down: a snug padded thunk and a tiny settle."""
    return mix((boom(180, 100, 0.14, 0.03), 0, 0.6), (puff(rng, 0.05, 300, 1600, 0.01), 0, 1.2),
               (knock(rng, rng.uniform(420, 480), 0.1, 0.02), 0.01, 1.4), (knock(rng, 700, 0.05, 0.01), 0.09, 0.4))


def build_remove(rng):
    """Picking a piece back up: a quick upward 'fwip' and a light knock."""
    d = 0.12
    return mix((whoosh(rng, d, 900, 3500, peak=0.5), 0, 0.6), (osc(sweep(300, 600, d, 3), d) * env_exp(d, 0.03, 0.004), 0, 0.5),
               (knock(rng, 520, 0.08, 0.015), 0.02, 0.4))


def room_done(rng):
    """A room finished: three quick hammer taps and a proud little three-note flourish."""
    taps = [(knock(rng, rng.uniform(600, 700), 0.07, 0.015), i * 0.09, 0.5) for i in range(3)]
    fl = [(marimba(NOTE(n), 0.5, 0.14), 0.32 + i * 0.09, 0.7) for i, n in enumerate([72, 79, 84])]
    return mix(*taps, *fl, (bell(NOTE(88), 0.8, 0.25, 0.2), 0.5, 0.3))


def guest_bell(rng):
    """The hotel's desk bell: one bright, friendly 'ting'."""
    f = NOTE(93)
    return mix((tone(f, 1.0, 0.3, 0.002, harm=((1, 1.0), (2.76, 0.3), (5.4, 0.12))), 0, 0.9), (knock(rng, 1800, 0.03, 0.004), 0, 0.3))



# ================================================================ the Reliquary, festivals and the derby (30 Nov, round two)
def reliquary_open(rng):
    """Opening the Reliquary: a soft violet shimmer, glass notes rising out of a low hum."""
    d = 1.3
    t = t_(d)
    pad = lp(osc(NOTE(52), d) + 0.5 * osc(NOTE(59), d) + 0.3 * osc(NOTE(64) * 1.003, d), 1200) * np.clip(t / 0.3, 0, 1) * np.exp(-t / 0.6)
    notes = [(bell(NOTE(n), 0.9, 0.3, 0.2, attack=0.01), 0.08 + i * 0.09, 0.4) for i, n in enumerate([76, 83, 88, 90])]
    air = bp(noise(d, rng), 5000, 10000) * np.sin(np.pi * t / d) ** 2
    return mix((pad, 0, 0.35), *notes, (air, 0, 0.04))


def relic_place(rng):
    """Handing a Custodian something: a star lights in the constellation. One clear glass note and a tiny twinkle."""
    f = NOTE(rng.choice([83, 88, 90]))
    return mix((bell(f, 1.0, 0.35, 0.2, attack=0.006), 0, 0.8), (bell(f * 2, 0.5, 0.12, 0.1), 0.06, 0.2),
               (bell(f * 1.5, 0.6, 0.15, 0.1), 0.12, 0.15), (tone(f / 4, 0.8, 0.3, 0.03), 0, 0.25))


def constellation_done(rng):
    """A bundle complete: the constellation's stars ring out one after another into a wide E minor add 9 chord."""
    stars = [64, 71, 76, 78, 83, 88]
    parts = [(bell(NOTE(n), 1.6, 0.6, 0.2, attack=0.008), i * 0.11, 0.5) for i, n in enumerate(stars)]
    d = 2.2
    t = t_(d)
    pad = lp(osc(NOTE(40), d) + 0.6 * osc(NOTE(52), d) + 0.4 * osc(NOTE(59), d), 900) * np.clip(t / 0.5, 0, 1) * np.exp(-t / 1.0)
    tw = [(bell(NOTE(rng.choice([95, 100, 102])), 0.5, 0.12, 0.1), 0.7 + k * 0.09 + rng.uniform(0, 0.03), 0.12) for k in range(8)]
    return mix(*parts, (pad, 0, 0.35), *tw)


def fest_open(rng):
    """A festival begins: a happy skipping mallet tune (C E G C, G C) with a little shaker and a bell on top."""
    seq = [(72, 0.0), (76, 0.1), (79, 0.2), (84, 0.3), (79, 0.45), (84, 0.55)]
    parts = [(marimba(NOTE(n), 0.5, 0.13), o, 0.7) for n, o in seq]
    parts += [(marimba(NOTE(n - 12), 0.5, 0.15), o, 0.4) for n, o in ((72, 0.0), (79, 0.3), (72, 0.55))]
    shakes = [(puff(rng, 0.04, 4000, 9000, 0.008, 0.002), o, 0.12) for o in (0.0, 0.1, 0.2, 0.3, 0.45, 0.55)]
    parts += [(chord([72, 76, 79, 84], 1.2, 0.4, maker=lambda f: bell(f, 1.2, 0.4, 0.25)), 0.55, 0.4)]
    return mix(*parts, *shakes)


def fest_fanfare(rng):
    """A winner: a proud rising fanfare on mallets and soft horns (G C E G, held), then a sparkle."""
    def horn(n, d):
        t = t_(d)
        f = NOTE(n) * (1 + 0.004 * np.sin(2 * np.pi * 5 * t))
        y = sum(osc(f * h, d) / h for h in (1, 2, 3, 4))
        return lp(y, 1800) * np.clip(t / 0.04, 0, 1) * np.clip((d - t) / 0.2, 0, 1)
    seq = [(67, 0.0, 0.16), (72, 0.14, 0.16), (76, 0.28, 0.16), (79, 0.42, 1.0)]
    parts = [(horn(n, d), o, 0.25) for n, o, d in seq] + [(marimba(NOTE(n + 12), 0.5, 0.14), o, 0.5) for n, o, d in seq]
    parts += [(horn(72, 1.0), 0.42, 0.18), (horn(64, 1.0), 0.42, 0.15)]
    parts += [(bell(NOTE(n), 0.6, 0.15, 0.2), 0.75 + i * 0.06, 0.2) for i, n in enumerate([91, 96, 100, 103])]
    return mix(*parts)


def derby_horn(rng):
    """The derby starts: two cheerful toots on a wooden horn, the second higher."""
    def toot(n, d):
        t = t_(d)
        f = NOTE(n) * (1 + 0.02 * np.exp(-t / 0.03))
        y = sum(osc(f * h, d) / h ** 1.3 for h in (1, 2, 3, 5))
        return bp(y, 250, 2200) * np.clip(t / 0.02, 0, 1) * np.clip((d - t) / 0.08, 0, 1)
    return mix((toot(60, 0.22), 0, 0.8), (toot(67, 0.5), 0.26, 0.8))


def _murmur(rng, d):
    """One far voice saying something: a wandering tone through vowel shapes, no words."""
    t = t_(d)
    f0 = rng.uniform(110, 240) * (1 + 0.12 * slow_noise(rng, d, 3.0))
    src = sum(osc(f0 * h, d) / h for h in range(1, 12))
    v1 = rng.uniform(450, 800) * (1 + 0.3 * slow_noise(rng, d, 4.0))
    y = sweep_bp(src, float(v1[0]), float(v1[-1]), q=3.0, curve=1) + 0.4 * bp(src, 1100, 1700)
    syll = np.clip(np.sin(2 * np.pi * rng.uniform(3.0, 4.5) * t + rng.uniform(0, 6)), 0, 1) ** 0.7
    return y * syll * np.sin(np.pi * t / d)


def amb_festival(rng):
    """A festival crowd: warm, wordless chatter from a few dozen people, a laugh here and a clink there (30 s)."""
    L, x = 30.0, 2.0
    d = L + x
    y = np.zeros(int(SR * d))
    for _ in range(46):
        dd = rng.uniform(1.2, 3.0)
        m = _murmur(rng, dd)
        i = int(rng.uniform(0, d - dd) * SR)
        y[i:i + len(m)] += m * rng.uniform(0.3, 1.0)
    y = reverb(lp(y, 2500), rng, size=0.9, wet=0.5, damp=2500)[: len(y)]
    def laugh(r):
        f = r.uniform(300, 480)
        return _far(mix(*[(bp(sum(osc(f * (1 - 0.05 * k) * h, 0.09) / h for h in (1, 2, 3)), 400, 2200) * env_exp(0.09, 0.03, 0.01),
                           k * 0.13, 1.0 - 0.12 * k) for k in range(r.integers(3, 6))]), r, 0.8, 0.4, 3000)
    clink = lambda r: _far(bell(NOTE(r.choice([93, 96, 98])), 0.3, 0.06, 0.3), r, 0.8, 0.4, 6000)
    y = y / (np.abs(y).max() + 1e-9)
    y = y + _rare_events(rng, d, L, 6.0, laugh, 0.25) + _rare_events(rng, d, L, 5.0, clink, 0.12)
    return loopify(y, L)



def amb_reliquary(rng):
    """The Reliquary's air: a slow violet glow of glass tones drifting in and out over a deep hum, with far twinkles
    (40 s loop). E minor add 9, the Custodians' chord, so custodian_call and the star chimes sit inside it."""
    L, x = 40.0, 4.0
    d = L + x
    t = t_(d)
    low = lp(osc(NOTE(40), d) + 0.6 * osc(NOTE(47) * (1 + 0.002 * np.sin(2 * np.pi * 0.05 * t)), d), 400)
    low *= 0.8 + 0.2 * slow_noise(rng, d, 0.08)
    y = low * 0.05
    for n, g in ((64, 1.0), (71, 0.8), (76, 0.7), (78, 0.5), (83, 0.45), (88, 0.3)):     # each tone breathes on its own
        f = NOTE(n) * (1 + 0.0015 * np.sin(2 * np.pi * rng.uniform(0.1, 0.3) * t + rng.uniform(0, 6)))
        swell = (0.5 + 0.5 * slow_noise(rng, d, rng.uniform(0.08, 0.16))) ** 2
        y += (osc(f, d) + 0.15 * osc(2 * f, d)) * swell * g * 0.22
    air = bp(noise(d, rng), 6000, 11000) * (0.5 + 0.5 * slow_noise(rng, d, 0.2)) ** 3
    y += air * 0.012
    def twinkle(r):
        notes = [int(r.choice([88, 90, 95, 100, 102])) for _ in range(r.integers(1, 4))]
        tw = mix(*[(bell(NOTE(n), 0.9, 0.3, 0.12, attack=0.01), i * r.uniform(0.12, 0.22), 1.0) for i, n in enumerate(notes)])
        return reverb(tw, r, size=2.4, wet=0.9, damp=5000)
    y += _rare_events(rng, d, L, 4.5, twinkle, 0.12)
    return loopify(y, L)


def amb_glare(rng):
    """The Glare (9 Dec), Tidelight's day side: a hot, dry wind over glass flats, a far high shimmer in the heat,
    and now and then the tick of glass as it cools in a rock's shade (30 s loop). No birds, no insects."""
    L, x = 30.0, 3.0
    d = L + x
    t = t_(d)
    wind = bp(noise(d, rng), 160, 1300) * (0.3 + 0.7 * (0.5 + 0.5 * slow_noise(rng, d, 0.08)) ** 2)
    grit = bp(noise(d, rng), 3500, 9000) * (0.5 + 0.5 * slow_noise(rng, d, 0.14)) ** 3
    drift = 1 + 0.003 * np.sin(2 * np.pi * 0.06 * t)
    shimmer = (osc(NOTE(91) * drift, d) + 0.6 * osc(NOTE(98) / drift, d)) * (0.5 + 0.5 * slow_noise(rng, d, 0.05)) ** 3
    y = wind * 0.42 + grit * 0.05 + shimmer * 0.008
    def tick(r):
        return bell(r.uniform(2600, 5200), 0.16, 0.035, 0.3, attack=0.001)
    y += _rare_events(rng, d, L, 2.2, tick, 0.04)
    return loopify(y, L)


# ================================================================ the footstep (Zachary's pick, 29 Nov: "Cb")
def _air(rng, lo, hi, d, decay, attack):
    return bp(noise(d, rng), lo, hi, order=2) * env_exp(d, decay, attack)


def step_base(rng):
    """A soft shimmery brush (about 2-9 kHz), like a brushed cymbal, with a tiny pat and no bass."""
    pat = osc(sweep(320, 250, 0.04, 5), 0.04) * env_exp(0.04, 0.008, 0.002)
    br = _air(rng, rng.uniform(1800, 2300), rng.uniform(7500, 9000), 0.14, 0.032, 0.014)
    body = _air(rng, 800, 2000, 0.08, 0.015, 0.006)
    return fade(mix((pat, 0, 0.25), (body, 0.003, 0.35), (br, 0.004, 1.0)), 0.0005, 0.03)


# ================================================================ table
# name: (maker, takes, reverb wet, loudness to match = the replaced file's)
GROUPS = {
    "ship": {
        "sh_laser": (sh_laser, 3, 0.12, -27.1), "sh_blaster": (sh_blaster, 3, 0.1, -26.3), "sh_ion": (sh_ion, 3, 0.12, -24.1),
        "sh_missile": (sh_missile, 3, 0.15, -26.1), "sh_beam": (sh_beam, 2, 0.2, -19.2), "sh_flak": (sh_flak, 3, 0.15, -24.8),
        "sh_dart": (sh_dart, 3, 0.15, -28.9), "sh_shield": (sh_shield, 2, 0.2, -21.6), "sh_hit": (sh_hit, 3, 0.15, -27.1),
        "sh_hull": (sh_hull, 3, 0.2, -19.7), "sh_miss": (sh_miss, 3, 0.1, -36.0), "sh_explode": (sh_explode, 3, 0.2, -25.8),
        "sh_fire": (sh_fire, 2, 0.15, -30.0), "sh_alarm": (sh_alarm, 1, 0.15, -20.0), "sh_vent": (sh_vent, 2, 0.15, -29.0),
        "sh_fold": (sh_fold, 1, 0.3, -20.1), "sh_ready": (sh_ready, 2, 0.15, -21.2), "sh_pod": (sh_pod, 2, 0.15, -27.8),
        "sh_door": (sh_door, 2, 0.1, -29.0),
        "map_jump": (map_jump, 1, 0.2, -20.8), "crew_order": (crew_order, 2, 0.1, -22.9), "hail": (hail, 1, 0.25, -25.8),
        "sara_holo": (sara_holo, 1, 0.3, -23.4), "launch": (launch, 1, 0.2, -16.6), "ship_crate": (ship_crate, 2, 0.12, -21.1),
        "warp": (warp, 2, 0.2, -16.8), "zap": (zap, 3, 0.08, -23.0), "crew_down": (crew_down, 2, 0.2, -27.2),
        "repair_done": (repair_done, 1, 0.25, -20.9), "win_sting": (win_sting, 1, 0.3, -20.2), "lose_sting": (lose_sting, 1, 0.3, -20.2),
    },
    "world_alt": {   # NOT written by default: the recordings were kept (29 Nov)
        "door_slide": (door_slide, 2, 0.12, -24.1), "door_locked": (door_locked, 1, 0.1, -21.2), "ladder": (ladder, 3, 0.1, -21.0),
        "lift": (lift, 1, 0.2, -20.9), "tool_swing": (tool_swing, 3, 0.05, -33.1), "weapon_swing": (weapon_swing, 3, 0.05, -25.9),
        "hoe_dig": (hoe_dig, 3, 0.05, -28.9), "water_pour": (water_pour, 2, 0.1, -22.6), "can_refill": (can_refill, 1, 0.15, -25.7),
        "seed_plant": (seed_plant, 2, 0.08, -22.5), "harvest": (harvest, 3, 0.08, -25.1), "item_pickup": (item_pickup, 3, 0.08, -26.9),
        "valve_spray": (valve_spray, 1, 0.1, -23.2), "tool_upgrade": (tool_upgrade, 1, 0.25, -16.3),
        "rock_crack": (rock_crack, 3, 0.12, -23.4), "rock_break": (rock_break, 2, 0.15, -26.0), "geode_crack": (geode_crack, 1, 0.2, -20.6),
        "ore_find": (ore_find, 1, 0.25, -21.2), "crate_hit": (crate_hit, 3, 0.1, -24.1), "crate_break": (crate_break, 3, 0.12, -23.7),
    },
    "home": {
        "smelt": (smelt, 1, 0.15, -20.0), "craft": (craft, 2, 0.1, -23.2), "cook": (cook, 1, 0.1, -22.0), "chest_open": (chest_open, 2, 0.1, -26.0),
        "chest_close": (chest_close, 2, 0.1, -23.7), "machine_done": (machine_done, 1, 0.2, -22.0), "recipe_new": (recipe_new, 1, 0.2, -21.0),
        "museum_place": (museum_place, 1, 0.25, -24.8), "trash": (trash, 2, 0.1, -26.1), "sleep": (sleep, 1, 0.3, -21.6),
        "eat": (eat, 4, 0.05, -24.8), "coin": (coin, 3, 0.15, -21.0), "gift": (gift, 1, 0.25, -21.2), "quest": (quest, 1, 0.25, -19.5),
        "deny": (deny, 2, 0.1, -21.0), "bell_ring": (bell_ring, 1, 0.3, -35.0), "mail_waiting": (mail_waiting, 1, 0.3, -29.8),
    },
    "combat": {
        "hit": (hit, 3, 0.08, -23.3), "hurt": (hurt, 2, 0.1, -20.0), "pass_out": (pass_out, 1, 0.2, -20.0),
        "medpack": (medpack, 1, 0.2, -20.7), "bug_noise": (bug_noise, 3, 0.08, -23.8), "enemy_die": (enemy_die, 2, 0.15, -21.0),
    },
    "prologue": {
        "beam_charge": (beam_charge, 1, 0.2, -18.5), "crash_impact": (crash_impact, 1, 0.25, -21.0), "hull_groan": (hull_groan, 1, 0.3, -19.0),
        "water_drip": (water_drip, 1, 0.5, -30.7), "radio_static": (radio_static, 1, 0.1, -31.4), "power_down": (power_down, 1, 0.25, -20.0),
        "hull_tear": (hull_tear, 1, 0.25, -22.2), "fire_crackle": (fire_crackle, 1, 0.15, -32.0),
    },
    "ambient": {"amb_caves": (amb_caves, 0, 0.0, -33.1), "amb_space": (amb_space, 0, 0.0, -35.7),
                "amb_station": (amb_station, 0, 0.0, -42.0), "amb_crickets": (amb_crickets, 0, 0.0, -38.0),
                "amb_ship": (amb_ship, 0, 0.0, -36.0), "amb_space_storm": (amb_space_storm, 0, 0.0, -33.0)},
    "steps": {"step_base": (step_base, 6, 0.0, None)},
    "ui": {
        "ui_close": (ui_close, 1, 0.2, -25.5), "ui_hover": (ui_hover, 3, 0.0, -40.0), "money_tally": (money_tally, 3, 0.1, -30.5),
        "save": (save, 1, 0.25, -26.8), "power_bar": (power_bar, 3, 0.05, -31.5), "repair_tick": (repair_tick, 3, 0.08, -33.0),
        "low_energy": (low_energy, 1, 0.25, -27.0), "heart_up": (heart_up, 1, 0.3, -26.4),
    },
    "everlight": {
        "axe_chop": (axe_chop, 3, 0.1, -22.0), "tree_crack": (tree_crack, 1, 0.15, -24.0), "tree_fall": (tree_fall, 2, 0.2, -21.0),
        "log_split": (log_split, 2, 0.1, -22.0), "stump_break": (stump_break, 2, 0.12, -22.0), "saw_cut": (saw_cut, 2, 0.12, -26.0),
        "shuttle_land": (shuttle_land, 1, 0.2, -19.0), "ward_place": (ward_place, 2, 0.1, -24.0), "ward_light": (ward_light, 1, 0.3, -24.0),
        "crawler_skitter": (crawler_skitter, 3, 0.08, -31.0), "crawler_hiss": (crawler_hiss, 2, 0.12, -25.0),
        "crawler_hurt": (crawler_hurt, 3, 0.1, -24.0), "crawler_die": (crawler_die, 2, 0.15, -23.0),
        "stalker_moan": (stalker_moan, 2, 0.35, -26.0), "stalker_swipe": (stalker_swipe, 2, 0.12, -25.0),
        "stalker_hurt": (stalker_hurt, 3, 0.15, -23.0), "stalker_die": (stalker_die, 1, 0.25, -23.0),
        "hound_growl": (hound_growl, 2, 0.2, -22.0), "hound_howl": (hound_howl, 1, 0.45, -24.0), "hound_bite": (hound_bite, 3, 0.12, -22.0),
        "hound_hurt": (hound_hurt, 2, 0.15, -23.0), "hound_die": (hound_die, 1, 0.25, -22.0),
        "amb_everlight": (amb_everlight, 0, 0.0, -36.0), "amb_falls": (amb_falls, 0, 0.0, -31.0), "amb_stream": (amb_stream, 0, 0.0, -34.0),
        "amb_upper_lake": (amb_upper_lake, 0, 0.0, -36.0), "amb_nightfall": (amb_nightfall, 0, 0.0, -35.0),
        "amb_nightfall_deep": (amb_nightfall_deep, 0, 0.0, -35.0), "spooky_creak": (spooky_creak, 3, 0.0, -31.0),
        "spooky_whisper": (spooky_whisper, 3, 0.0, -33.0), "spooky_call": (spooky_call, 2, 0.0, -31.0), "spooky_knock": (spooky_knock, 2, 0.0, -30.0),
    },
    "extras": {
        "level_up": (level_up, 1, 0.3, -20.5), "perk_pick": (perk_pick, 1, 0.3, -22.0), "dial_hit": (dial_hit, 1, 0.1, -26.0),
        "line_snap": (line_snap, 2, 0.1, -24.0), "fish_treasure": (fish_treasure, 1, 0.25, -21.0), "fish_junk": (fish_junk, 1, 0.15, -24.0),
        "gift_love": (gift_love, 1, 0.3, -21.5), "gift_like": (gift_like, 1, 0.25, -22.5), "gift_dislike": (gift_dislike, 1, 0.2, -24.0),
        "build_place": (build_place, 3, 0.08, -24.0), "build_remove": (build_remove, 2, 0.05, -27.0), "room_done": (room_done, 1, 0.25, -21.5),
        "guest_bell": (guest_bell, 1, 0.25, -25.0),
        "reliquary_open": (reliquary_open, 1, 0.35, -25.0), "relic_place": (relic_place, 3, 0.35, -24.0),
        "constellation_done": (constellation_done, 1, 0.4, -21.5), "fest_open": (fest_open, 1, 0.25, -20.5),
        "fest_fanfare": (fest_fanfare, 1, 0.3, -20.0), "derby_horn": (derby_horn, 1, 0.25, -22.0),
        "amb_festival": (amb_festival, 0, 0.0, -36.0), "amb_reliquary": (amb_reliquary, 0, 0.0, -34.0),
        "amb_glare": (amb_glare, 0, 0.0, -36.0),
    },
    "fishing": {
        "fish_cast": (fish_cast, 3, 0.05, -27.0), "fish_plop": (fish_plop, 3, 0.15, -25.0), "fish_nibble": (fish_nibble, 3, 0.1, -31.0),
        "fish_bite": (fish_bite, 2, 0.2, -22.0), "fish_reel": (fish_reel, 0, 0.0, -31.0), "fish_strain": (fish_strain, 2, 0.1, -29.0),
        "fish_catch": (fish_catch, 1, 0.25, -20.0), "fish_escape": (fish_escape, 1, 0.2, -22.0), "fish_splash": (fish_splash, 3, 0.3, -30.0),
    },
}
SOUNDS = {n: v for g in GROUPS.values() for n, v in g.items()}


def render(name):
    """All takes of one sound, finished and levelled. takes == 0 means one seamless loop file (name.ogg)."""
    maker, takes, wet, target = SOUNDS[name]
    seed = 702 if name == "step_base" else sum(ord(c) * (i + 1) for i, c in enumerate(name))   # 702: the takes Zachary picked
    rng = np.random.default_rng(seed)                                                             # fixed: same files every run
    outs = []
    for _ in range(max(takes, 1)):
        x = maker(rng)
        if wet:
            x = trim(reverb(x, rng, size=0.7, wet=wet, damp=3500), -55)
        if takes:
            x = fade(x, 0.0005, 0.03)
        outs.append(x)
    if target is None:                       # step_base: the level Zachary heard (peaks at -4 dBFS)
        return [norm(x, -4.0) for x in outs]
    g = 10 ** ((target - loud(outs[0])) / 20)
    pk = max(np.abs(x).max() for x in outs) * g
    if pk > 10 ** (-1 / 20):                 # never louder than -1 dBFS at the peak
        g *= 10 ** (-1 / 20) / pk
    return [x * g for x in outs]


def write_sound(game, name):
    audio = os.path.join(game, "audio")
    for f in os.listdir(audio):
        if re.fullmatch(re.escape(name) + r"(_\d+)?\.(ogg|wav)(\.import)?", f):
            os.remove(os.path.join(audio, f))
    outs = render(name)
    if SOUNDS[name][1] == 0:
        write(os.path.join(audio, name + ".ogg"), outs[0])
    else:
        for k, x in enumerate(outs, 1):
            write(os.path.join(audio, f"{name}_{k}.ogg"), x)
    return outs


def main():
    args = sys.argv[1:]
    game = "."
    if args and os.path.isdir(os.path.join(args[0], "audio")):
        game = args.pop(0)
    demo = None
    if "--demo" in args:
        i = args.index("--demo")
        demo = args[i + 1]
        args = args[:i] + args[i + 2:]
    names = []
    for a in (args or [g for g in GROUPS if g != "world_alt"]):
        names += list(GROUPS[a]) if a in GROUPS else [a]
    if demo:
        parts, gap = [], np.zeros(int(SR * 0.45))
        for n in names:
            outs = render(n)
            if SOUNDS[n][1] == 0:
                reps = max(1, int(np.ceil(3 * SR / len(outs[0]))))   # short loops play a few times round
                parts += [np.tile(outs[0], reps)[: int(SR * 12)], gap]
                continue
            for x in outs:
                parts += [x, np.zeros(int(SR * (0.18 if n == "step_base" else 0.25)))]
            parts.append(gap)
        write(demo, np.concatenate(parts))
        return
    for n in names:
        write_sound(game, n)
        print("wrote", n)


if __name__ == "__main__":
    main()
