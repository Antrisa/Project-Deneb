"""Entrance to Wellspring. The broken gate is a separate, removable sprite."""

from fieldcraft import LEAF, frond, tuft
from rafters import BRASS, HERE, IRON, MOSS, OAK, PINE, STONE, Joiner, footgrass


def arch():
    a = Joiner(96, 113, 43)
    for x in (11, 84):
        a.stonework(x - 8, 91, x + 8, 110, STONE, 6, 10)
        a.beam(x - 6, 22, x + 6, 94, OAK, 4, True)
        a.beam(x - 7, 77, x + 7, 81, IRON, 4, True)
        a.beam(x - 7, 90, x + 7, 95, IRON, 4, True)
        a.brace(x, 50, x + (17 if x < 20 else -17), 31)
        footgrass(a, x, 111, 11)
    a.beam(2, 22, 93, 34, OAK, 4, True)
    a.slope(2, 5, 93, 23, MOSS, OAK, course=6)
    a.lamp(11, 53)
    a.lamp(84, 53)
    a.beam(31, 17, 64, 40, OAK, 4, True)
    # A low sun above three furrows on the lintel.
    a.d.pieslice((40, 22, 54, 37), 180, 360, fill=BRASS[6], outline=OAK[1])
    for x in (38, 44, 50, 56):
        a.line(x, 31, x - 4, 35, BRASS[4], 2)
    a.line(35, 30, 60, 30, BRASS[7])
    for x, y in ((13, 12), (21, 20), (11, 25), (71, 18), (80, 23), (85, 30)):
        tuft(a, x, y, 7, 5, LEAF, -1)
        frond(a, x, y, 3, 3, 12)
    return a.im


def broken():
    # From the gate's centre tile boundary to either post (36 art px).
    a = Joiner(72, 39, 224)
    for x, h in ((2, 29), (11, 27), (20, 31), (29, 19), (43, 28), (52, 31), (61, 30)):
        a.beam(x, 33 - h, x + 7, 35, OAK, 4, True)
    a.beam(0, 25, 71, 31, OAK, 4, True)
    a.beam(0, 8, 28, 14, PINE, 4, True)
    a.beam(44, 8, 71, 14, PINE, 4, True)
    a.poly([(28, 8), (34, 11), (29, 12), (31, 15), (27, 14)], OAK[4], OAK[1])
    a.brace(42, 19, 69, 10, PINE)
    a.line(43, 18, 46, 18, PINE[1])
    for x in (0, 62):
        a.beam(x, 9, x + 9, 13, IRON, 4, True)
    return a.im


if __name__ == '__main__':
    broken().save(HERE.parents[2] / 'art/lunar/spring_latch.png')
