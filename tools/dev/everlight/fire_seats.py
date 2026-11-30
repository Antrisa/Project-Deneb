"""The village campfire's seats (30 Nov 2026): log benches and stumps you and the villagers sit on.

    python3 tools/dev/everlight/fire_seats.py

Writes art/lunar/log_seat_s.png and log_seat_n.png (a three-tile log: sitters face down, or up, toward the fire),
stump_e.png and stump_w.png (a one-tile stump: the sitter faces east, or west). They are props in tools/everlight.py,
with hip slots in scripts/main.gd SEATS. The stone ring and the fire are painted into the ground
(sec_everlight.py campfire()). Straight and 45-degree edges only; the stump top is an octagon, not a circle.
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from sprites import log, grade, reshade, outline, new, poly, rect
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
LUNAR = os.path.join(ROOT, 'art', 'lunar')
BARK = [(48, 24, 24), (88, 48, 34), (130, 78, 46), (172, 114, 64), (212, 158, 96)]
END = [(70, 40, 26), (176, 128, 78), (214, 172, 110), (236, 204, 146), (252, 236, 190)]
MOSS = [(88, 150, 64), (150, 200, 96)]


def log_seat(seed):
    lg = log(64, seed=seed)                       # 67 x 17, end grain on the right
    im = new(72, 20)
    im.alpha_composite(lg, (2, 2))
    return im


def stump(flip=False):
    im = new(20, 22); d = ImageDraw.Draw(im)
    # bark sides, a little wider at the foot
    poly(d, [(3, 7), (16, 7), (17, 19), (2, 19)], BARK[2])
    rect(d, 3, 8, 5, 18, BARK[3]); rect(d, 13, 8, 16, 18, BARK[1])
    for x in (7, 10):
        d.line([(x, 10), (x, 18)], fill=BARK[1])
    poly(d, [(1, 19), (5, 17), (5, 20), (1, 20)], BARK[1])       # roots
    poly(d, [(18, 19), (14, 17), (14, 20), (18, 20)], BARK[1])
    # the cut top: an octagon of growth rings
    top = [(6, 2), (13, 2), (16, 5), (16, 8), (13, 11), (6, 11), (3, 8), (3, 5)]
    poly(d, top, END[2])
    poly(d, [(7, 4), (12, 4), (14, 6), (14, 7), (12, 9), (7, 9), (5, 7), (5, 6)], END[3])
    poly(d, [(8, 5), (11, 5), (12, 6), (12, 7), (11, 8), (8, 8), (7, 7), (7, 6)], END[1])
    poly(d, [(9, 6), (10, 6), (10, 7), (9, 7)], END[0])
    d.line([(3, 9), (6, 12)], fill=MOSS[0]); d.point((4, 9), fill=MOSS[1])
    out = grade(outline(im))
    return out.transpose(Image.FLIP_LEFT_RIGHT) if flip else out


def main():
    imgs = {'log_seat_s': log_seat(11), 'log_seat_n': log_seat(17), 'stump_e': stump(), 'stump_w': stump(True)}
    for k, im in imgs.items():
        im.save(os.path.join(LUNAR, k + '.png'))
    hand = os.path.join(ROOT, 'art', 'hand_edited.txt')
    lines = open(hand).read().splitlines()
    for k in imgs:
        if k + '.png' not in lines:
            lines.append(k + '.png')
    open(hand, 'w').write('\n'.join(lines) + '\n')
    print({k: im.size for k, im in imgs.items()})


if __name__ == '__main__':
    main()
