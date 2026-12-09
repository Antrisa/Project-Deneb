"""The Glare's creatures (9 Dec 2026; docs: echo-landing-sunward-dungeon): Claude's stand-in sheets, drawn in code.

Each sheet is laid out like the other creatures' (scripts/enemy.gd): four columns (facing down, up, left, right) and
five rows (standing, then four steps of the walk; for fliers, four wingbeats). Small creatures are 24 x 24 a frame,
big ones 48 x 48. Lit from the top left, each part outlined in its own darkest colour, straight and 45-degree edges.

    python3 tools/dev/sunward_creatures.py <repo>

Writes art/enemy_<kind>.png for: glass_beetle, sun_skimmer, mirage, cinder_hound, slag_spitter, ember_swarm,
sentinel, lens_drone, shard_mite; and art/fx/slag_glob.png, art/fx/lens_beam.png (their shots)."""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

ROOT = sys.argv[1] if len(sys.argv) > 1 else '.'
ART = os.path.join(ROOT, 'art')

GLASS = [(70, 96, 120), (128, 168, 190), (190, 222, 232), (236, 248, 250)]
AMBER = [(120, 60, 24), (190, 110, 40), (236, 170, 70), (255, 226, 140)]
ROCK = [(62, 26, 34), (110, 44, 40), (160, 72, 50), (206, 112, 70)]
EMBER = [(150, 40, 20), (230, 96, 30), (255, 170, 60), (255, 236, 160)]
CHAR = [(30, 24, 30), (54, 44, 50), (82, 68, 72), (112, 96, 96)]
VIOLET = [(40, 30, 64), (72, 58, 108), (112, 96, 152), (160, 146, 196)]
GOLD = [(110, 64, 24), (176, 118, 40), (232, 180, 70), (255, 236, 150)]
CYAN = [(28, 74, 100), (50, 130, 160), (96, 200, 222), (190, 244, 252)]
HEAT = [(150, 110, 70), (214, 170, 110), (246, 214, 160), (255, 246, 220)]
EYE = (255, 250, 236)


def outline(img, darken=0.42):
    a = np.array(img)
    al = a[..., 3] > 0
    out = a.copy()
    H, W = al.shape
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        src = np.zeros_like(al)
        nb = np.zeros_like(a)
        ys = slice(max(dy, 0), H + min(dy, 0)); yd = slice(max(-dy, 0), H + min(-dy, 0))
        xs = slice(max(dx, 0), W + min(dx, 0)); xd = slice(max(-dx, 0), W + min(-dx, 0))
        src[yd, xd] = al[ys, xs]
        nb[yd, xd] = a[ys, xs]
        m = src & ~al & (out[..., 3] == 0)
        out[m, :3] = (nb[m, :3].astype(float) * darken).astype(np.uint8)
        out[m, 3] = 255
    return Image.fromarray(out)


def oct_(x0, y0, x1, y1, c):
    return [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]


def body(d, x0, y0, x1, y1, pal, c=2):
    """A chunky body lit from the top left: base, shadow side, lit band, gloss."""
    d.polygon(oct_(x0, y0, x1, y1, c), fill=pal[1])
    d.polygon(oct_(x0, y0, x1 - max(1, (x1 - x0) // 3), y1 - max(1, (y1 - y0) // 3), c), fill=pal[2])
    d.line([(x0 + c, y0), (x0 + (x1 - x0) // 2, y0)], fill=pal[3])
    d.line([(x0, y0 + c), (x0, y0 + (y1 - y0) // 2)], fill=pal[3])


def legs(d, cx, y, n, spread, phase, col, length=2):
    """n pairs of little legs under a body; phase moves them alternately."""
    for i in range(n):
        x = cx - spread + i * (2 * spread // max(1, n - 1)) if n > 1 else cx
        lift = (1 if (i + phase) % 2 else 0) if phase else 0
        d.line([(x, y), (x - 1, y + length - lift)], fill=col)


def sheet(draw, size, fly=False):
    """draw(d, dir, phase) on a size x size frame; returns the 4 x 5 sheet."""
    im = Image.new('RGBA', (size * 4, size * 5), (0, 0, 0, 0))
    for col, dir_ in enumerate(('down', 'up', 'left', 'right')):
        for row in range(5):
            fr = Image.new('RGBA', (size, size), (0, 0, 0, 0))
            d = ImageDraw.Draw(fr)
            phase = row if row else 0
            bob = 0 if fly else (1 if row in (2, 4) else 0)
            draw(d, 'left' if dir_ == 'right' else dir_, phase, bob)     # facing right: the left one, mirrored
            fr = outline(fr)
            if dir_ == 'right':
                fr = fr.transpose(Image.FLIP_LEFT_RIGHT)
            im.alpha_composite(fr, (col * size, row * size))
    return im


# ---------------------------------------------------------------- the Glass Flats
def glass_beetle(d, dir_, ph, bob):
    """A beetle as big as a dog, with a dome of sun-glass and an amber shield on its brow (the front glances bolts)."""
    y = 8 - bob
    if dir_ in ('down', 'up'):
        legs(d, 12, y + 11, 3, 7, ph, ROCK[0], 3)
        body(d, 4, y, 20, y + 12, GLASS, 4)
        d.line([(12, y + 1), (12, y + 11)], fill=GLASS[0])              # the seam of its wing cases
        if dir_ == 'down':
            d.polygon(oct_(6, y + 7, 18, y + 14, 2), fill=AMBER[2])       # the shield
            d.line([(7, y + 8), (12, y + 8)], fill=AMBER[3])
            d.point([(9, y + 11), (15, y + 11)], fill=EYE)
    else:
        legs(d, 12, y + 11, 3, 6, ph, ROCK[0], 3)
        body(d, 6, y, 21, y + 12, GLASS, 4)
        d.polygon(oct_(2, y + 5, 8, y + 13, 2), fill=AMBER[2])            # shield to the front (left)
        d.line([(3, y + 6), (6, y + 6)], fill=AMBER[3])
        d.point((4, y + 9), fill=EYE)


def sun_skimmer(d, dir_, ph, bob):
    """A ray-like flier of amber membrane on a white spine; it dives out of the glare."""
    flap = [0, -3, -1, 2, 0][ph]
    y = 10
    if dir_ in ('down', 'up'):
        d.polygon([(12, y - 2), (22, y + flap), (12, y + 6), (2, y + flap)], fill=AMBER[1])
        d.polygon([(12, y - 2), (2, y + flap), (12, y + 3)], fill=AMBER[2])
        d.line([(12, y - 3), (12, y + 9)], fill=HEAT[3])
        if dir_ == 'down':
            d.point([(11, y), (13, y)], fill=(40, 20, 10))
    else:
        d.polygon([(4, y + 2), (18, y - 1 + flap), (21, y + 2), (18, y + 5)], fill=AMBER[1])
        d.polygon([(4, y + 2), (18, y - 1 + flap), (14, y + 2)], fill=AMBER[2])
        d.line([(3, y + 2), (22, y + 2)], fill=HEAT[3])
        d.point((5, y + 1), fill=(40, 20, 10))


def mirage(d, dir_, ph, bob):
    """A shimmer of heat in a shape almost like a person, hollow-eyed. The game fades it in only when it's close."""
    sway = [0, 1, 0, -1, 0][ph]
    y = 3 - bob
    d.polygon([(12 + sway, y), (17, y + 5), (18, y + 14), (15, y + 20), (9, y + 20), (6, y + 14), (7, y + 5)], fill=HEAT[1])
    d.polygon([(12 + sway, y), (7, y + 5), (6, y + 14), (9, y + 20), (12, y + 20), (11, y + 6)], fill=HEAT[2])
    d.line([(8, y + 4), (12 + sway, y)], fill=HEAT[3])
    for x in (8, 12, 16):                                                  # ragged trailing hem
        d.line([(x, y + 20), (x + sway, y + 22)], fill=HEAT[1])
    if dir_ != 'up':
        ex = (0 if dir_ == 'down' else -3)
        d.rectangle([9 + ex, y + 6, 10 + ex, y + 8], fill=(90, 50, 30))
        d.rectangle([14 + ex, y + 6, 15 + ex, y + 8], fill=(90, 50, 30))


# ---------------------------------------------------------------- the Sunscar Canyons
def cinder_hound(d, dir_, ph, bob):
    """A lean hound of cooled cinder with ember-light in its cracks (48 x 48). It crouches, then charges."""
    y = 18 - bob
    leg_off = [0, 2, 0, -2, 0][ph]
    if dir_ in ('down', 'up'):
        for x, o in ((14, leg_off), (20, -leg_off), (27, leg_off), (33, -leg_off)):
            d.rectangle([x, y + 16, x + 2, y + 24 + o // 2], fill=CHAR[1])
        body(d, 12, y + 4, 36, y + 18, CHAR, 4)
        d.polygon(oct_(16, y - 6, 32, y + 8, 4), fill=CHAR[2])               # head
        if dir_ == 'down':
            d.rectangle([18, y, 20, y + 1], fill=EMBER[3]); d.rectangle([28, y, 30, y + 1], fill=EMBER[3])
            d.polygon([(20, y + 4), (28, y + 4), (26, y + 7), (22, y + 7)], fill=EMBER[1])   # glowing jaw
        else:
            d.line([(24, y + 6), (24, y + 16)], fill=EMBER[2])
        for p in ((15, y + 10), (31, y + 12), (22, y + 15)):
            d.line([p, (p[0] + 3, p[1] - 3)], fill=EMBER[2])
    else:
        for x, o in ((14, leg_off), (18, -leg_off), (30, leg_off), (34, -leg_off)):
            d.line([(x, y + 14), (x - o, y + 24)], fill=CHAR[1], width=2)
        body(d, 12, y + 4, 38, y + 16, CHAR, 4)
        d.polygon([(4, y + 2), (14, y - 2), (18, y + 4), (16, y + 10), (6, y + 10)], fill=CHAR[2])   # head, to the left
        d.polygon([(4, y + 7), (10, y + 7), (9, y + 10), (5, y + 10)], fill=EMBER[1])
        d.rectangle([8, y + 2, 9, y + 3], fill=EMBER[3])
        d.polygon([(38, y + 6), (44, y), (45, y + 2), (40, y + 9)], fill=CHAR[2])                    # tail
        for p in ((20, y + 8), (28, y + 11), (34, y + 7)):
            d.line([p, (p[0] + 3, p[1] - 3)], fill=EMBER[2])


def slag_spitter(d, dir_, ph, bob):
    """A squat toad of red rock with a molten throat; it spits globs from a distance."""
    y = 8 - bob
    puff = 1 if ph in (2, 4) else 0
    if dir_ in ('down', 'up'):
        d.rectangle([5, y + 12, 8, y + 14], fill=ROCK[1]); d.rectangle([16, y + 12, 19, y + 14], fill=ROCK[1])
        body(d, 3, y + 1 - puff, 21, y + 13, ROCK, 4)
        if dir_ == 'down':
            d.polygon(oct_(8, y + 6, 16, y + 12, 2), fill=EMBER[2])
            d.line([(9, y + 7), (13, y + 7)], fill=EMBER[3])
            d.point([(7, y + 3), (17, y + 3)], fill=EMBER[3])
    else:
        d.rectangle([7, y + 12, 10, y + 14], fill=ROCK[1]); d.rectangle([15, y + 12, 18, y + 14], fill=ROCK[1])
        body(d, 5, y + 1 - puff, 21, y + 13, ROCK, 4)
        d.polygon(oct_(2, y + 6, 9, y + 12, 2), fill=EMBER[2])
        d.point((7, y + 3), fill=EMBER[3])


def ember_swarm(d, dir_, ph, bob):
    """A burning moth the size of a hand: they come in threes and fours."""
    flap = [0, -2, -1, 1, 0][ph]
    y = 11
    d.polygon([(12, y + 1), (5, y - 3 + flap), (6, y + 3)], fill=EMBER[2])
    d.polygon([(12, y + 1), (19, y - 3 + flap), (18, y + 3)], fill=EMBER[1])
    d.polygon(oct_(10, y - 2, 14, y + 6, 1), fill=EMBER[3])
    d.point((12, y - 1), fill=(255, 255, 230))


# ---------------------------------------------------------------- the Anchor
def sentinel(d, dir_, ph, bob):
    """A Precursor sentinel (48 x 48): violet stone on legs like pillars, a cyan crystal heart, gold bands. Slow."""
    y = 8 - bob
    step = [0, 1, 0, -1, 0][ph]
    if dir_ in ('down', 'up'):
        d.rectangle([13, y + 28, 19, y + 38 + step], fill=VIOLET[1]); d.rectangle([29, y + 28, 35, y + 38 - step], fill=VIOLET[1])
        body(d, 9, y + 8, 39, y + 30, VIOLET, 6)
        d.rectangle([9, y + 20, 39, y + 22], fill=GOLD[2])
        d.polygon(oct_(17, y - 2, 31, y + 10, 4), fill=VIOLET[2])
        if dir_ == 'down':
            d.polygon([(24, y + 11), (29, y + 16), (24, y + 21), (19, y + 16)], fill=CYAN[2])
            d.polygon([(24, y + 11), (24, y + 21), (19, y + 16)], fill=CYAN[3])
            d.rectangle([21, y + 3, 27, y + 4], fill=CYAN[3])
        for x in (8, 40):
            d.rectangle([x - 2, y + 10, x + 1, y + 26], fill=VIOLET[1])
    else:
        d.rectangle([17, y + 28, 23, y + 38 + step], fill=VIOLET[1]); d.rectangle([26, y + 28, 32, y + 38 - step], fill=VIOLET[1])
        body(d, 12, y + 8, 38, y + 30, VIOLET, 6)
        d.rectangle([12, y + 20, 38, y + 22], fill=GOLD[2])
        d.polygon(oct_(8, y - 2, 24, y + 10, 4), fill=VIOLET[2])
        d.rectangle([10, y + 3, 14, y + 4], fill=CYAN[3])
        d.polygon([(16, y + 12), (20, y + 16), (16, y + 20), (12, y + 16)], fill=CYAN[2])
        d.rectangle([22, y + 10, 26, y + 28], fill=VIOLET[1])


def lens_drone(d, dir_, ph, bob):
    """A Precursor lens on a ring of gold, hovering; it keeps away and fires a beam of light."""
    hover = [0, -1, -1, 0, 0][ph]
    y = 6 + hover
    d.polygon(oct_(4, y, 20, y + 14, 4), fill=GOLD[1])
    d.polygon(oct_(4, y, 16, y + 10, 4), fill=GOLD[2])
    d.line([(8, y), (12, y)], fill=GOLD[3])
    if dir_ == 'up':
        d.polygon(oct_(8, y + 3, 16, y + 11, 2), fill=VIOLET[1])
    else:
        ex = {'down': 0, 'left': -2}[dir_]
        d.polygon(oct_(8 + ex, y + 3, 16 + ex, y + 11, 2), fill=CYAN[1])
        d.polygon(oct_(9 + ex, y + 4, 14 + ex, y + 9, 1), fill=CYAN[2])
        d.point((10 + ex, y + 5), fill=CYAN[3])
    d.line([(12, y + 15), (12, y + 17)], fill=GOLD[0])


def shard_mite(d, dir_, ph, bob):
    """A mite of living crystal on needle legs; hit it once and it splits in two."""
    y = 10 - bob
    for i, x in enumerate((6, 10, 14, 18)):
        lift = (1 if (i + ph) % 2 else 0) if ph else 0
        d.line([(x, y + 6), (x + (-2 if x < 12 else 2), y + 10 - lift)], fill=CYAN[0])
    d.polygon([(12, y - 2), (18, y + 4), (12, y + 9), (6, y + 4)], fill=CYAN[1])
    d.polygon([(12, y - 2), (12, y + 9), (6, y + 4)], fill=CYAN[2])
    d.line([(7, y + 3), (11, y - 1)], fill=CYAN[3])
    if dir_ != 'up':
        ex = 0 if dir_ == 'down' else -3
        d.point([(10 + ex, y + 4), (14 + ex, y + 4)], fill=(250, 255, 255))


def shots():
    glob = Image.new('RGBA', (10, 10), (0, 0, 0, 0))
    d = ImageDraw.Draw(glob)
    d.polygon(oct_(1, 1, 8, 8, 2), fill=EMBER[1]); d.polygon(oct_(1, 1, 6, 6, 2), fill=EMBER[2]); d.point((3, 3), fill=EMBER[3])
    beam = Image.new('RGBA', (16, 6), (0, 0, 0, 0))
    d = ImageDraw.Draw(beam)
    d.rectangle([0, 1, 15, 4], fill=CYAN[1]); d.rectangle([2, 2, 15, 3], fill=CYAN[3]); d.line([(12, 2), (15, 2)], fill=(255, 255, 255))
    return outline(glob), beam


CREATURES = {
    'glass_beetle': (glass_beetle, 24, False), 'sun_skimmer': (sun_skimmer, 24, True), 'mirage': (mirage, 24, False),
    'cinder_hound': (cinder_hound, 48, False), 'slag_spitter': (slag_spitter, 24, False), 'ember_swarm': (ember_swarm, 24, True),
    'sentinel': (sentinel, 48, False), 'lens_drone': (lens_drone, 24, False), 'shard_mite': (shard_mite, 24, False),
}


def main():
    for kind, (fn, size, fly) in CREATURES.items():
        sheet(fn, size, fly).save(os.path.join(ART, 'enemy_%s.png' % kind))
    glob, beam = shots()
    os.makedirs(os.path.join(ART, 'fx'), exist_ok=True)
    glob.save(os.path.join(ART, 'fx', 'slag_glob.png'))
    beam.save(os.path.join(ART, 'fx', 'lens_beam.png'))
    print('sunward creatures written')


if __name__ == '__main__':
    main()
