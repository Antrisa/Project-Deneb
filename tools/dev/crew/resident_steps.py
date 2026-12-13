"""Repaint the travelling feet in the native character and animation atlases.

Run python tools/dev/crew/resident_steps.py from the project directory.
Only side walk cells change. The entry height is the end of the tunic, not
the top of a bounding box. Hands, tails, fur, head turns and clothing are
kept from each costume's own drawing. Kit has chronological atlas rows.
"""

from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[3] / "art"
POSES = (1, 3, 2, 4)
# First trouser row, centre, leg width, outline, two cloth and three shoe colours.
# The shorter frogs and hemmed dresses get their own compact step below.
KEYS = {
    "ana":      (36, 12, 6, "2d1e20 352428 554144 4c2824 744236 92553e"),
    "artie":    (35, 11, 5, "21151a 37322d 5b5646 492829 633634 845047"),
    "bram":     (39, 11, 6, "38282b 604338 866049 686737 98a357 b7bb6c"),
    "corvin":   (36, 11, 5, "35262f 51434e 6c5961 704140 ba6e59 c99876"),
    "evarra":   (38, 12, 6, "382633 453441 785c69 6b443e 985e44 cb8a55"),
    "freya":    (36, 12, 6, "4a2a28 8a3a2a c9844a 6b3a2c 9a5b36 c9844a"),
    "garo":     (38, 11, 5, "35232e 59405e 7b587f 59405e a079a2 c49fc1"),
    "garrick":  (36, 12, 6, "34242d 343449 494b62 593a39 80513e ad775c"),
    "ilvessa":  (38, 12, 6, "392a35 483442 644653 503842 73505a 966871"),
    "ixali":    (36, 11, 6, "4a2a28 5a3a33 86593f 6b3a2c 9a5b36 c9844a"),
    "jasper":   (37, 12, 5, "4a2a28 4b4659 6f6878 6b3a2c 9a5b36 c9844a"),
    "job":      (36, 11, 6, "39282c 393039 695663 52362f 79503c a56e48"),
    "kit":      (38, 11, 5, "503033 65484b a17b67 603e36 986354 d38762"),
    "maren":    (38, 11, 6, "4c323b 413844 786a77 674749 90604e b38562"),
    "merrow":   (39, 13, 7, "28313b 365962 4c7278 315655 619687 81ae97"),
    "moro":     (38, 13, 6, "2e2530 4e4451 715463 543637 794831 a36d4d"),
    "nub":      (40, 11, 5, "413139 413d49 79666b 51353b 714a40 a56f50"),
    "ooma":     (41, 12, 6, "392735 5c4656 986064 80513f a87150 d18d50"),
    "owen":     (37, 12, 6, "39282c 60403c 93634c 563330 704435 9d6950"),
    "pip":      (38, 11, 5, "4e302f bc7857 f4b788 78383c bf5142 ead8b7"),
    "quill":    (37, 12, 6, "352832 442c3b 705361 66423d 795043 a56d4d"),
    "rusk":     (37, 12, 6, "452c2c 4d4046 82503d 60352e 82503d a46a46"),
    "saffi":    (40, 12, 6, "3e2c32 344e4a 698b78 5f423c 825641 a87453"),
    "sara_solid":(35,11, 5, "1d202c 28323e 375c6a 222e3c 314d5b 45889a"),
    "stu":      (37, 12, 6, "38282b 422e39 735768 565032 838741 a0aa5b"),
    "tarbesh":  (40, 11, 6, "3a282d 483740 754059 553735 885741 ac7753"),
    "tavrin":   (37, 12, 6, "38272c 543c41 71494a 523738 724d41 b38263"),
    "tobbin":   (39, 12, 6, "432d30 704034 a65b3c 654134 8b563c b47b50"),
    "vzzket":   (37, 12, 6, "3d2931 463943 866872 60403f 815546 b37c5e"),
    "wren":     (38, 12, 6, "392f38 48414b 695862 62433e 896048 b58158"),
    "zaas":     (37, 12, 6, "3b2934 5e3934 77503e 5e3934 ad6b47 cb8c56"),
    "01":       (36, 11, 6, "381d14 501b1c 7c2f2f 462417 663623 92553e"),
    "02":       (40, 13, 5, "252128 3a4240 495357 213423 2f7344 897575"),
    "03":       (38, 10, 5, "211016 2c3e21 324a2f 603d68 bd5ea9 ce6fc7"),
    "04":       (38, 12, 5, "1e0e16 a07293 edc8db 173825 429e99 edc8db"),
    "05":       (36, 11, 6, "42281f 846853 ccb88c 462417 663623 92553e"),
    "06":       (41, 13, 5, "130518 2e1825 757c41 2e101a 387769 63ad94"),
    "07":       (36, 12, 5, "200c17 2c3c25 455644 2d0e20 3e3a61 706690"),
    "09":       (39, 12, 6, "2a1219 3c2a2c 624440 322125 513737 856354"),
    "10":       (36, 11, 6, "2b2023 35383b 516364 462417 663623 92553e"),
}

# Rightmost tail pixel by height in the outward-facing profile (before
# the one-pixel dip on a contact). Never cut a tail to fit a stride.
TAILS = {
    "jasper": {37: 8, 38: 8, 39: 7, 40: 7, 41: 6, 42: 5},
    "kit": {38: 7, 39: 7},
    "rusk": {37: 7, 38: 6, 39: 6, 40: 6, 41: 5},
    "saffi": {40: 5, 41: 4, 42: 4, 43: 3},
    "wren": {38: 9, 39: 9, 40: 8, 41: 7},
    "02": {40: 10, 41: 9},
    "09": {39: 7, 40: 6, 41: 4},
}

# The sole points right. A rear heel rises on push-off. At mid-swing
# the toe hangs below the heel and one knee passes in front of the other.
BOOTS = {
    "plant": ("0ABA0...", "0BCB0...", "0ABBA00.", "0ABBCCA0", "00000000"),
    "push":  ("..0AB0.", ".0BCB0.", "0ABBA0.", ".00BCA0", "...0000"),
    "lift":  ("..0ABA0", ".0BCB0.", "0ABBA0.", ".00BCA0", "...0000"),
    "short": ("0ABA0..", "0BCBA0.", "0ABBBC0", "0000000"),
    "roll":  (".0AB0.", "0BCBA0", ".0BBC0", "..0000"),
    "shoe":  ("0ABA0.", "0BBBC0", "000000"),
    "tuck":  ("0ABA0.", ".0BBC0", "..000."),
}


def colours(ramp, far):
    palette = {}
    for index, value in zip("012ABC", ramp.split()):
        rgb = bytes.fromhex(value)
        if far and index != "0":
            rgb = [round(c * .74) for c in rgb]
        palette[index] = (*rgb, 255)
    return palette


def draw_leg(pose, spec, near, phase):
    hip, x, width, ramp = spec
    palette = colours(ramp, not near)
    short = hip >= 38
    tiny = hip >= 40
    # Phase 0 = heel strike, 1 = stance, 2 = push off, 3 = swing.
    stride = 3 if tiny else (4 if short else 5)
    start = hip + int(phase % 2 == 0)
    root = x + (0 if near else 1)
    knee_x = root + (2, 0, -2 if near else -1, 2)[phase]
    # Give the supporting leg room to read either side of the raised boot.
    # A repeated mid-stance is invisible at native size, even with new colours.
    stance = x - 1 if near else x + 1
    carry = x - 1 if near else x - (2 if tiny else 3)
    reach = min(16 if near else 17, root + stride - int(near and not tiny))
    heel = root - stride
    sole = (reach, stance, heel, carry)[phase]
    bottom = 45 - (0, 0, 1 + int(not near and not short), 2 if short else 3)[phase]
    pattern = ("plant", "plant", "push", "lift")[phase]
    if short:
        pattern = ("short" if phase < 2 else "roll")
    if tiny:
        pattern = ("shoe" if phase < 2 else "tuck")
    boot = BOOTS[pattern]
    ankle = bottom - len(boot) + 1
    knee = max(start + 1, (start + ankle) // 2)
    # Keep a broad thigh through the coat hem. Work back from the ankle
    # on a very short leg so it connects even under a floor-length tunic.
    for y in range(start, max(ankle, start) + 1):
        if y >= knee:
            k = (y - knee) / max(1, ankle - knee)
            cx = round(knee_x + k * (sole - knee_x))
        else:
            k = (y - start) / (knee - start)
            cx = round(root + k * (knee_x - root))
        if start >= ankle:
            cx = round((root + sole) * .5)
        size = width + int(y == start) - int(y > knee and width >= 6)
        left = cx - size // 2
        for j in range(size):
            ink = "0" if j in (0, size-1) else ("2" if 1 <= j < size-2 else "1")
            pose.putpixel((left+j, y), palette[ink])
    for j, line in enumerate(boot):
        if width == 5 and pattern == "plant":
            line = line[:5] + line[6:]
        for i, ink in enumerate(line):
            if ink != ".":
                xx = sole - (3 if phase >= 2 and not tiny else 2) + i
                assert 0 <= xx < 24
                pose.putpixel((xx, ankle+j), palette[ink])


def make_cell(old, still, key, beat, west):
    src = old.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if west else old
    belt = still.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if west else still
    spec = KEYS[key]
    dip = int(beat % 2 == 0)
    canvas = Image.new("RGBA", src.size)
    draw_leg(canvas, spec, False, (beat + 2) % 4)
    draw_leg(canvas, spec, True, beat)
    split = spec[0] + dip
    seam = min(split, max(37, split - 2)) if dip else split
    canvas.paste(src.crop((0, 0, 24, seam)))
    if seam < split:
        canvas.paste(belt.crop((0, seam - 1, 24, split - 1)), (0, seam))
    for y0, end in TAILS.get(key, {}).items():
        y = y0 + dip
        for x in range(end + 1):
            pixel = src.getpixel((x, y))
            if pixel[3]:
                canvas.putpixel((x, y), pixel)
    return canvas.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if west else canvas


def rebuild(root, name, key, src=None, track=None, ordered=False):
    path = root / (src or ("npc_" + name + ".png"))
    sheet = Image.open(path).convert("RGBA")
    assert sheet.size == (96, 240)
    clips = Image.open(root / track).convert("RGBA") if track else None
    for beat, row in enumerate(POSES):
        for facing in (2, 3):
            x = facing * 24
            y = (beat + 1 if ordered else row) * 48
            old = sheet.crop((x, y, x + 24, y + 48))
            still = sheet.crop((x, 0, x + 24, 48))
            cell = make_cell(old, still, key, beat, facing == 2)
            sheet.paste(cell, (x, y))
            if clips:
                clips.paste(cell, (beat * 24, facing * 48))
    sheet.save(path, optimize=True)
    if clips:
        clips.save(root / track, optimize=True)


def suitcase(root, folder):
    # Stu has a wider 36-pixel cel while carrying luggage. The case
    # stays in front of his knees, bobbing with the original hand keys.
    path = root / folder / "luggage_walk.png"
    sheet = Image.open(path).convert("RGBA")
    assert sheet.size == (144, 192)
    walk = Image.open(root / folder / "walk.png").convert("RGBA")
    for beat in range(4):
        for facing in (2, 3):
            start = 39 + int(beat % 2 == 0)
            left, top = 36 * beat, 48 * facing
            side = (left, top + start, left + 36, top + 48)
            sheet.paste((0, 0, 0, 0), side)
            x = 24 * beat
            feet = walk.crop((x, top + start, x + 24, top + 48))
            sheet.paste(feet, (left + 6, top + start))
    sheet.save(path, optimize=True)


def run(root=ROOT):
    for key in KEYS:
        if key.isdigit():
            rebuild(root, key, key, f"guests/guest_{key}.png")
        elif key == "sara_solid":
            rebuild(root, key, key)
        else:
            variants = [""]
            if key in ("tavrin", "tobbin", "vzzket", "wren", "zaas"):
                variants += ["summer", "winter"]
            if key == "ana":
                variants += ["chernog"]
            if key == "maren":
                variants += ["weekend", "winter"]
            if key == "stu":
                variants += ["uniform"]
            for outfit in variants:
                name = key + ("_" + outfit if outfit else "")
                folder = name if key == "ana" else key + ("/" + outfit if outfit else "")
                if name == "maren":
                    folder = "maren/clinic"
                rebuild(root, name, key, track=folder + "/walk.png")
                if key == "maren":
                    rebuild(root, name, key, src=folder + "/walk_motion.png")
                if key == "stu":
                    suitcase(root, folder)
                if key == "kit":
                    rebuild(root, name, key, "kit/walk_motion.png", "kit/walk.png", True)
                    rebuild(root, name, key, "kit/cap_motion.png", "kit/cap_walk.png", True)


if __name__ == "__main__":
    run()
