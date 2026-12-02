#!/usr/bin/env python3
"""Stand-in art for the mine's treasure floors and the Leviathan fight (2 Dec 2026). Claude's placeholders until the
artist's own (all on the Art Fix List, and in the Project doc claude/echo-landing-leviathan-art-handoff.md, which says
exactly what each file must hold so the artist's version drops in with no code change).

  python3 -I tools/dev/mine_boss_art.py      (safe to repeat: it rewrites the same files and icon slots)

Writes:
  art/items.png icons 334-340: blaster, titanium_blaster, precursor_blaster, blaster_pack, survey_boots,
      survey_armour (the artist's own icons from art/items/), and leech_ring (a stand-in drawn here)
  art/lunar/treasure_chest.png   48 x 24: two 24 x 24 frames, shut and open (shut is the artist's chest icon)
  art/boss/leviathan_boss.png   1024 x 128: eight 128 x 128 frames of the Leviathan in the water, cut from its walk
      sheet (art/enemy_leviathan.png): idle, idle, rear back, throw, roar, hurt, half under, all but under. Coarser
      than the game's 24 px a tile: the artist's is 1536 x 192 (192 x 192 frames); the game scales either to 8 tiles.
  art/boss/tentacle_segment.png  24 x 24, art/boss/tentacle_tip.png 24 x 24: a tentacle is drawn as a chain of these
  art/boss/boss_rock.png         48 x 24: two 24 x 24 frames, a thrown rock and a falling one
  art/boss/tide_pool.png        144 x 48: three 48 x 48 frames, still, bubbling, churning
  art/fx/blaster_bolt.png        18 x 9: the bolt, pointing right (the game turns it)
Everything round is a faceted octagon (the house rule: no circles). The artist's versions come in through
tools/dev/boss_art/boss_import.py and are listed in art/hand_edited.txt; this script never overwrites a file listed there.
and /tmp/mine_boss_preview.png.
"""
import math
import os
import random

from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ART = os.path.join(ROOT, "art")
ATLAS = os.path.join(ART, "items.png")
ITEMS = os.path.join(ART, "items")
FIRST_SLOT = 334
CELL = 24
OUTLINE = (74, 42, 40, 255)              # the palette's near-black warm brown, #4a2a28


def octagon(cx, cy, rx, ry):
    """A faceted round shape: the game's house rule is no circles."""
    return [(cx + math.cos(math.pi / 8 + k * math.tau / 8) * rx, cy + math.sin(math.pi / 8 + k * math.tau / 8) * ry)
            for k in range(8)]

# [item id, art/items name, or None for a stand-in drawn here]
ICONS = [
    ["blaster", "blaster_steel"],
    ["titanium_blaster", "blaster_titanium"],
    ["precursor_blaster", "blaster_precursor"],
    ["blaster_pack", "ammo_cell"],
    ["survey_boots", "boots_steel"],
    ["survey_armour", "body_armour_steel"],
    ["leech_ring", "leech_ring"],          # the stand-in below until art/items/leech_ring.png comes back
]


def hand_edited(rel):
    """The artist's (art/hand_edited.txt): leave it alone."""
    path = os.path.join(ART, "hand_edited.txt")
    return os.path.exists(path) and rel in {ln.strip() for ln in open(path) if not ln.startswith("#")}


def save(img, rel):
    if hand_edited(rel):
        print("kept the artist's art/" + rel)
        return
    path = os.path.join(ART, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)


def leech_ring():
    """A dark steel band seen at a slant, a chip of violet crystal set on top."""
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon(octagon(11.5, 14.5, 8, 6), fill=OUTLINE)
    d.polygon(octagon(11.5, 14.5, 7, 5), fill=(150, 156, 170, 255))
    d.polygon(octagon(11.5, 15.5, 7, 4), fill=(96, 100, 118, 255))        # the band's shadowed underside
    d.polygon(octagon(11.5, 14.5, 7, 5)[4:8], fill=(214, 220, 232, 255))  # and its lit top
    d.polygon(octagon(11.5, 14.5, 4.5, 2.5), fill=OUTLINE)
    d.polygon(octagon(11.5, 14.5, 3.5, 1.5), fill=(0, 0, 0, 0))
    d.polygon([(11, 3), (15, 7), (11, 12), (7, 7)], fill=OUTLINE)        # the crystal
    d.polygon([(11, 4), (14, 7), (11, 11), (8, 7)], fill=(150, 82, 200, 255))
    d.polygon([(11, 4), (14, 7), (11, 7)], fill=(196, 140, 236, 255))
    img.putpixel((10, 5), (250, 236, 255, 255))
    return img


def icons():
    atlas = Image.open(ATLAS).convert("RGBA")
    need = FIRST_SLOT + len(ICONS)
    if atlas.width < need * CELL:
        grown = Image.new("RGBA", (need * CELL, CELL), (0, 0, 0, 0))
        grown.paste(atlas, (0, 0))
        atlas = grown
    for i, (item, art) in enumerate(ICONS):
        x = (FIRST_SLOT + i) * CELL
        src = os.path.join(ITEMS, art + ".png")
        pic = Image.open(src).convert("RGBA") if os.path.exists(src) else leech_ring()
        atlas.paste(Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0)), (x, 0))
        atlas.paste(pic, (x, 0), pic)
    atlas.save(ATLAS)
    print("art/items.png icons %d-%d" % (FIRST_SLOT, need - 1))


def treasure_chest():
    shut = Image.open(os.path.join(ITEMS, "chest_steel.png")).convert("RGBA")
    sheet = Image.new("RGBA", (48, 24), (0, 0, 0, 0))
    sheet.paste(shut, (0, 0), shut)
    # open: the same chest with its lid swung up behind it and a glow inside
    body = shut.crop((0, 11, 24, 24))
    lid = shut.crop((0, 2, 24, 11)).transpose(Image.FLIP_TOP_BOTTOM)
    opened = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    opened.paste(lid, (0, 0), lid)
    d = ImageDraw.Draw(opened)
    d.rectangle((3, 9, 20, 12), fill=OUTLINE)
    d.rectangle((4, 10, 19, 12), fill=(255, 214, 120, 255))               # light spilling out
    opened.paste(body, (0, 11), body)
    for (x, y) in [(8, 7), (15, 6), (12, 4)]:
        opened.putpixel((x, y), (255, 244, 200, 255))
    sheet.paste(opened, (24, 0), opened)
    save(sheet, "lunar/treasure_chest.png")
    return sheet


def leviathan():
    """The front-facing frames of the walk sheet, cut off at the waterline (the code draws the water round it)."""
    src = Image.open(os.path.join(ART, "enemy_leviathan.png")).convert("RGBA")
    front = [src.crop((0, 96 * r, 96, 96 * r + 96)) for r in range(5)]
    W, H, WATER = 128, 128, 112           # the waterline in each frame; the code puts it on the water
    # [source row, how much of it shows above the water (px from its top), lift above the waterline, brighten]
    plan = [(0, 72, 0, 0), (1, 72, 2, 0), (2, 72, 10, 0), (3, 72, -4, 0), (4, 72, 14, 0), (0, 72, 0, 70),
            (0, 44, 0, 0), (0, 18, 0, 0)]
    sheet = Image.new("RGBA", (W * len(plan), H), (0, 0, 0, 0))
    for i, (row, show, lift, bright) in enumerate(plan):
        part = front[row].crop((0, 0, 96, show))
        if bright:
            px = part.load()
            for y in range(part.height):
                for x in range(part.width):
                    r, g, b, a = px[x, y]
                    if a:
                        px[x, y] = (min(255, r + bright), min(255, g + bright), min(255, b + bright), a)
        sheet.paste(part, (i * W + 16, WATER - show - lift), part)
    save(sheet, "boss/leviathan_boss.png")
    return sheet


def tentacle():
    seg = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(seg)
    d.polygon(octagon(11.5, 11.5, 11, 11), fill=OUTLINE)
    d.polygon(octagon(11.5, 11.5, 9.5, 9.5), fill=(62, 140, 128, 255))
    d.polygon(octagon(9, 8.5, 5, 4), fill=(96, 182, 158, 255))            # lit top-left
    d.polygon(octagon(14, 15, 3.5, 3.5), fill=(150, 82, 200, 255))        # a sucker
    d.point((13, 14), fill=(210, 160, 240, 255))
    tip = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(tip)
    d.polygon([(1, 4), (23, 12), (1, 20)], fill=OUTLINE)                  # points right; the game turns it
    d.polygon([(3, 7), (19, 12), (3, 17)], fill=(62, 140, 128, 255))
    d.line([(4, 9), (13, 10)], fill=(96, 182, 158, 255))
    for name, img in (("tentacle_segment", seg), ("tentacle_tip", tip)):
        save(img, "boss/%s.png" % name)
    return seg, tip


def rocks():
    sheet = Image.new("RGBA", (48, 24), (0, 0, 0, 0))
    rnd = random.Random(45)
    for f in range(2):
        img = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        pts = []
        for k in range(8):
            a = math.pi / 8 + k / 8.0 * math.tau
            r = rnd.uniform(8.0, 10.5)
            pts.append((11.5 + math.cos(a) * r, 12 + math.sin(a) * r * 0.85))
        d.polygon(pts, fill=OUTLINE)
        inner = [(11.5 + (x - 11.5) * 0.84, 12 + (y - 12) * 0.84) for x, y in pts]
        d.polygon(inner, fill=(92, 104, 128, 255) if f == 0 else (110, 96, 104, 255))
        d.polygon([(7, 7), (13, 6), (12, 10), (7, 12)], fill=(150, 162, 186, 255))  # lit face
        if f == 1:
            d.line([(9, 13), (15, 16)], fill=OUTLINE)                                  # a crack
        sheet.paste(img, (24 * f, 0), img)
    save(sheet, "boss/boss_rock.png")
    return sheet


def pools():
    sheet = Image.new("RGBA", (144, 48), (0, 0, 0, 0))
    for f in range(3):
        img = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        d.polygon(octagon(23.5, 24.5, 22, 19), fill=(48, 54, 66, 255))   # a lip of wet rock
        d.polygon(octagon(23.5, 24.5, 19, 16), fill=(20, 34, 54, 255))
        d.polygon(octagon(23.5, 24.5, 16, 13), fill=(18, 40, 70, 255))   # the water
        d.line([(12, 18), (20, 14), (30, 14)], fill=(70, 120, 160, 255))  # its sheen
        if f >= 1:
            rnd = random.Random(f)
            for k in range(3 if f == 1 else 7):
                x, y = rnd.randint(14, 32), rnd.randint(17, 31)
                r = rnd.randint(1, 3)
                d.polygon(octagon(x, y, r, r), outline=(140, 200, 220, 255))
        if f == 2:
            d.polygon(octagon(23.5, 24.5, 10, 7), outline=(200, 236, 245, 255))   # churning
        sheet.paste(img, (48 * f, 0), img)
    save(sheet, "boss/tide_pool.png")
    return sheet


def bolt():
    img = Image.new("RGBA", (18, 9), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(0, 4), (3, 1), (15, 1), (17, 3), (17, 5), (15, 7), (3, 7)], fill=(232, 120, 48, 255))
    d.polygon([(5, 3), (14, 3), (16, 4), (14, 5), (5, 5)], fill=(255, 232, 150, 255))
    d.point((15, 4), fill=(255, 250, 236, 255))
    save(img, "fx/blaster_bolt.png")
    return img


def main():
    icons()
    chest = treasure_chest()
    lev = leviathan()
    seg, tip = tentacle()
    rock = rocks()
    pool = pools()
    b = bolt()
    prev = Image.new("RGBA", (1024, 340), (60, 66, 80, 255))
    prev.alpha_composite(lev, (0, 0))
    x = 0
    for img in (chest, seg, tip, rock, pool, b):
        prev.alpha_composite(img, (x, 140))
        x += img.width + 8
    atlas = Image.open(ATLAS).convert("RGBA").crop((FIRST_SLOT * CELL, 0, (FIRST_SLOT + len(ICONS)) * CELL, CELL))
    prev.alpha_composite(atlas, (0, 200))
    prev.resize((prev.width * 2, prev.height * 2), Image.NEAREST).save("/tmp/mine_boss_preview.png")
    print("written: treasure_chest, leviathan_boss, tentacle_segment, tentacle_tip, boss_rock, tide_pool, blaster_bolt")


if __name__ == "__main__":
    main()
