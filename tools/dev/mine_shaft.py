"""West gallery. Paint the shaft and both states of its sliding safety fence.

24 art pixels per tile. The stair well occupies the west two tiles, the
landing the next two. The moving fence sits on the eastern edge of the
landing, between the fixed rails to the north and south.
"""

from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "art/lunar"
IRON = ["21172a", "36263a", "5d4050", "896364", "c58a69", "f7c67f"]
GOLD = ["392132", "732e31", "b14325", "e67a29", "ffb843", "ffdf82"]
STEEL = ["171528", "2c233b", "4a4054", "666079", "9a8a8a", "d9c3a1"]


def gate(locked):
    rng = Random(72)
    image = Image.new("RGBA", (96, 168))
    pen = ImageDraw.Draw(image)

    def box(x, y, r, b, color):
        pen.rectangle((x, y, r, b), "#" + color)

    def plate(x, y, r, b, pal=STEEL, n=3):
        box(x, y, r, b, pal[0])
        box(x + 1, y + 1, r - 1, b - 1, pal[n-1])
        box(x + 1, y + 1, r - 2, b - 3, pal[n])
        box(x + 1, y + 1, r - 1, y + 1, pal[n+1])

    def bolt(x, y):
        box(x, y, x + 1, y + 1, STEEL[0])
        box(x, y, x + 1, y, STEEL[5])

    def stripe(x, y, w, h):
        box(x, y, x + w - 1, y + h - 1, IRON[0])
        for j in range(1, h-1):
            for i in range(1, w-1):
                if (i-j) % 13 < 6:
                    pen.point((x+i, y+j), "#" + GOLD[5 if j == 1 else (2 if j == h-2 else 3)])
                elif j == 1:
                    pen.point((x+i, y+j), "#" + STEEL[3])

    # The shaft cuts into the west wall. Receding rusty iron hoops, cap
    # stones and a ladder fading into the unlit bottom of the pit.
    box(0, 29, 51, 149, "180f249c")
    box(0, 40, 46, 147, "130f1e")
    for j in range(7):
        x = 0
        while x < 44:
            r = min(44, x + rng.randint(8, 17))
            y = 42 + 8*j
            pal = ["5a3240", "4f2a36", "432438", "372239", "2d1b2e", "24182c", "1c1426"]
            box(x, y, r, y+6, pal[j])
            box(x, y+1, min(r, x+4), y+1, pal[max(0, j-1)])
            x = r+2
    for j in [54, 76, 98, 120]:
        box(1, j, 44, j+4, "171326")
        box(1, j, 44, j, "492635" if j < 80 else "292035")
        if j < 80:
            bolt(6, j+1)
    for x in [13, 33]:
        box(x-1, 33, x+4, 126, "140f21")
        for j in range(9):
            y = 34 + 10*j
            box(x, y, x+2, y+9, IRON[max(1, 3-j//3)])
            box(x, y, x, y+9, IRON[max(1, 5-j//2)])
        plate(x-2, 31, x+4, 42, GOLD)
        bolt(x, 35)
    for i in range(8):
        n = max(1, 4-i//2)
        y = 43 + i*10
        box(14, y, 35, y+4, IRON[0])
        box(14, y, 34, y+2, IRON[n])
        box(15, y, 34, y, IRON[n+1])
    # The low metal apron stays below the boots of an entering player.
    for y in range(46, 141, 16):
        plate(44, y, 50, y+15, IRON)
        bolt(46, y+3)
        plate(51, y, 80, y+15, STEEL, 2)
        for x in range(54, 78, 6):
            box(x, y+4, x+1, y+10, STEEL[1])
            box(x+2, y+4, x+2, y+9, STEEL[3])
    for y in [46, 135]:
        stripe(51, y, 30, 7)

    # Paired box beams. Their sockets and foot shadows are still visible
    # once the panels have retracted into the rails.
    for y in [39, 156]:
        box(0, y-3, 94, y+6, "200f2277")
        plate(1, y-18, 91, y-10, IRON)
        plate(1, y-8, 91, y-2, IRON, 2)
        for x in [2, 39, 73]:
            plate(x, y-23, x+9, y+2)
            bolt(x+3, y-16)
            bolt(x+3, y-3)
        for x in [12, 49]:
            stripe(x, y-18, 27 if x == 12 else 24, 8)
        plate(76, y-27, 95, y+3, IRON)
        plate(78, y-23, 93, y-6, STEEL, 2)
        for i in range(3):
            box(81, y-18 + 4*i, 90, y-17 + 4*i, STEEL[0])
        plate(79, y-32, 92, y-23, GOLD if locked else STEEL)
        box(81, y-30, 90, y-26, "fb562c" if locked else "309992")
        box(82, y-30, 89, y-29, "ffe671" if locked else "99ffcf")
    if locked:
        box(79, 41, 95, 128, "1b142574")
        for y in [31, 81]:
            plate(80, y, 92, y+49, STEEL, 2)
            for row in range(y+4, y+41, 9):
                plate(77, row, 92, row+7, STEEL)
                box(78, row+2, 82, row+2, STEEL[4])
            stripe(84, y+1, 10, 48)
            for row in [y+2, y+41]:
                plate(77, row, 94, row+7, IRON)
                bolt(80, row+3)
                bolt(90, row+3)
        plate(74, 70, 94, 89, STEEL, 2)
        plate(76, 72, 92, 86, GOLD, 2)
        box(78, 74, 90, 83, "b63535")
        box(79, 77, 89, 80, "fff0b2")
    return image


if __name__ == "__main__":
    for name, closed in [("shaft_mouth", False), ("shaft_fence", True)]:
        gate(closed).save(OUT / (name + ".png"))
