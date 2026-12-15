"""Ten lower-body options. Each leg has a separate contact, passing
and recovery drawing. Coordinates are in the 24 x 48 art cell.
"""
from ink import Cell

STAND, STEP_A, STEP_B, PASS_A, PASS_B = range(5)
# Facing east. Each row gives the x centre of the thigh, knee and ankle,
# and the last row of the sole. The player's world pivot stays at (12,45).
# Draw both half strides from the same hips. The closer foot travels
# from heel strike to mid-stance to push-off to a raised passing knee.
# The far hip sits one pixel to the right in profile. In a passing pose
# only the weight-bearing foot is flat, never two copies of that foot.
NEAR = [(11, 11, 11, 45), (11, 14, 16, 45), (11, 9, 7, 44),
        (11, 11, 11, 45), (11, 15, 11, 42)]
FAR = [(13, 14, 14, 45), (13, 10, 8, 44), (13, 15, 17, 45),
       (13, 15, 10, 42), (13, 13, 13, 45)]

# A separate toe, heel and three-quarter sole keep the boots readable at 1x.
TOE = ["0ABA0.", "0BBA0.", "0BBA0.", "0BCBA0", "0ACCB0", "000000"]
HEEL = ["0ABA0.", "0BBA0.", "0ABA0.", "0ABA00", "0ABAA0", "000000"]
SIDE = ["0ABA0...", "0BBB0...", "0BCBA0..", "0ABCBA0.", "0ABBCCA0", "00000000"]
ROLL = ["..0ABA0.", ".0BBB0..", "0BCBA0..", "0ABBB00.", ".00BCCA0", "...00000"]
LIFT = ["..0ABB0.", ".0BCB0..", "0ABBB0..", "0ABCCA0.", ".00ABBA0", "...0000."]


def shade(rows):
    table = str.maketrans("BCDG5432", "ABCD4321")
    return [row.translate(table) for row in rows]


def shoe(f, style, x, bottom, side, back, far, passing, flip=False):
    if side and bottom < 45:
        rows = LIFT if passing else ROLL
        start = x - (4 if passing else 3)
    elif side:
        rows = SIDE
        start = x - 2
    else:
        rows = HEEL if back else TOE
        start = x - (3 if flip else 2)
    if side and not far:
        # A glint identifies the same ankle through lift, heel strike and push-off.
        rows = [row.replace("B", "C", 1) if y in (1, 2) else row for y, row in enumerate(rows)]
    if style in (2, 3, 8):  # lighter flight boots
        rows = [s.translate(str.maketrans("ABC", "12q" if style != 8 else "12t")) for s in rows]
    if style == 6:
        rows = ["0CjB0" + "." * (len(rows[0]) - 5)] + rows[1:]
    f.paint(start, bottom - 5, shade(rows) if far else rows, flip=flip)


def leg(f, style, joints, side, back, far, beat, left=False):
    hip, knee, boot, ground = joints
    ankle = ground - 5
    middle = min(ankle - 1, 37)
    if side and beat and ankle < 40:
        middle = 35 if beat in (PASS_A, PASS_B) else 36
    # Both calves keep their weight as they trade places. The raised boot
    # clears the planted heel even when the knees cross.
    centers = {}
    for y in range(32, ankle + 1):
        a, b = (hip, knee) if y < middle else (knee, boot)
        t = (y - 32) / (middle - 32) if y < middle else (y - middle) / (ankle - middle)
        x = round(a + (b - a) * t)
        centers[y] = x
        width = 6 if y <= middle and style not in (3, 5, 8) else 5
        if side and beat:
            width = 6
        if side and y < 36 and style not in (3, 8):
            width += 1
        at = x - width // 2 + int(left and width == 6)
        lit = ("1" if far else "2") if y == 32 else ("2" if far else "3")
        f.bar(at, y, width, "0")
        f.bar(at + 1, y, width - 2, lit)
        f.put(at + width - 2, y, "1" if far or y < 34 else "2")
        if side and far and beat and y >= 35:
            f.put(at + 1, y, "3")
        if not far and 34 <= y <= middle:
            f.put(at + 1, y, "4" if style != 8 else "3")
        if style == 4 and y >= middle:
            f.bar(at + 1, y, width - 2, "b" if far else "c")
            f.put(at + 1, y, "c" if far else "d")
        elif style == 5 and y >= middle:
            f.bar(at + 1, y, width - 2, "1")
            f.put(at + 1, y, "2")
    if not far:
        x, y = centers[35], 35
        if style == 1 and not side:
            # Flapped cargo pocket, on the outside of each leg.
            x += -1 if left else 1
            f.paint(x - 2, y - 1, ["00000", "04430", "01210", "03220", ".000."])
        elif style == 2:
            f.line("4", x - 1, 34, x - 1, 36)
            f.bar(knee - 2, middle, 5, "1")
            f.bar(knee - 2, middle + 1, 4, "4")
        elif style == 3:
            f.line("2", x + 1, 34, knee + 1, middle)
        elif style == 4:
            f.bar(knee - 2, middle, 5, "1")
            f.bar(knee - 2, middle - 1, 5, "4")
            f.put(knee - 2, middle - 1, "2")
        elif style == 6:
            f.paint(knee - 2, middle - 2, ["01110", "04320", "03220", "01110"])
        elif style == 7:
            if not back:
                f.paint(knee - 2, middle - 1, ["0AA00", "0kmj0", "0jjA0"])
            else:
                f.paint(x - 2, y - 1, ["01110", "0kkj0", "0AA00"])
        elif style == 8:
            at = -1 if side or left else 1
            f.line("t", x + at, 34, knee + at, middle, boot + at, ankle)
            f.line("u", x + at, 34, knee + at, middle)
        elif style == 9:
            f.bar(boot - 2, ankle - 2, 5, "1")
            f.bar(boot - 2, ankle - 1, 5, "4")
            f.put(boot + 2, ankle - 1, "2")
        elif style == 0:
            f.bar(knee - 1, middle, 2, "2")
    shoe(f, style, boot, ground, side, back, far, beat in (3, 4), flip=left)


def bottoms(style, view, beat):
    f = Cell()
    side = view >= 2
    back = view == 1
    h = int(beat in (1, 2))
    if side:
        leg(f, style, FAR[beat], True, False, True, beat)
        leg(f, style, NEAR[beat], True, False, False, beat)
        f.box(8, 30 + h, 16, 34, "2", "0")
        f.box(9, 32, 15, 34, "3")
        f.bar(9, 32, 7, "1")
        f.bar(10, 33, 4, "4")
    else:
        for left in (False, True):
            x = 9 if left else 14
            lead = (beat in (1, 3)) == left
            if back:
                lead = not lead
            lift = 0 if not beat or lead else (3 if h else 1)
            inward = (1 if left else -1) if lift else 0
            leg(f, style, (x, x + inward, x + inward, 45 - lift),
                False, back, lift == 3, beat, left)
        f.box(6, 30 + h, 17, 34, "2", "0")
        f.box(7, 32, 16, 34, "3")
        f.bar(7, 32, 10, "1")
        f.bar(8, 33, 8, "4")
        f.bar(11, 34, 2, "1")
        if back:
            for x in [7, 13]:
                f.bar(x, 33 + h, 4, "2")
                f.bar(x, 34 + h, 3, "4")
    if style == 5:
        y = 31 + h
        if side:
            f.paint(6, y, [
                "..000000000..", "..023333320..", ".02343333320.",
                ".02334333220.", ".02334432220.", "0122233211200", "0000000000000"])
        else:
            f.paint(4, y, [
                "..000000000000..", "..023333333320..", ".02334333333220.",
                ".02334332333220.", ".02334332333220.", "0122333223322110", "0000000000000000"])
        if not back:
            f.paint(9 if side else 5, y + 1, ["0110", "0440", "0220", "0000"])
    if side and style == 1:
        f.paint(NEAR[beat][1] - 2, 34 + h, ["00000", "04430", "01210", "03220", ".000."])
    return f.flip() if view == 2 else f
