"""Builds the ChatGPT art handoff for the Leviathan fight and the mine's treasure floors (2 Dec 2026).

    python3 -I tools/dev/boss_art/boss_handoff.py [out.zip]

Zachary: "make placeholders then make a handoff". The pack has the instructions (docs/LEVIATHAN_ART_HANDOFF.md),
one prompt per picture, each picture's current stand-in as its reference, the master palette, and the stand-ins at
the game's size beside a player. What comes back goes through tools/dev/boss_art/boss_import.py.
"""
import io
import os
import sys
import zipfile

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
ART = os.path.join(ROOT, "art")
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "Echo_Landing_Leviathan_ChatGPT_Handoff.zip")
MAGENTA = (255, 0, 255, 255)
sys.path.insert(0, HERE)
from boss_import import PAL  # noqa: E402

PROPS = ("Pixel art for a cozy sci-fi life sim (Stardew Valley's level of detail and charm, an original design, not "
         "a copy). Top-down 3/4 view, light from the top left. Use ONLY the colours in the attached palette "
         "(echo_landing_palette.png). Lit tops, clearly darker fronts, near-black undersides and gaps. Textured: "
         "chipped stone, wet glints, metal rivets and scuffs. Chunky, slightly exaggerated shapes with 45-degree corner "
         "cuts; no circles: round things are faceted. Selective outline: dark local colour on the lit side, near-black "
         "warm brown (#4a2a28) on the bottom and shadow side. Hard pixels, no anti-aliasing, no blur, no gradients.")
CREATURE = ("Pixel art for a cozy sci-fi life sim (Stardew Valley's level of detail and charm, an original design, not "
            "a copy). Top-down 3/4 view, seen from the front and a little above, light from the top left. Use ONLY the "
            "colours in the attached palette (echo_landing_palette.png), 3 to 5 shades per colour. A 1-px warm "
            "dark-brown outline (#5b332d) round the silhouette, never black. Chunky, readable shapes; scary, but in "
            "the way a cozy game's boss is: big eyes, a big mouth, a clear silhouette. Hard pixels, no anti-aliasing, "
            "no blur, no gradients.")
RULES = ("One subject only, centred on a flat solid magenta background (#FF00FF). No ground shadow, no floor, no "
         "frame, no text, no signature, no glow or haze spreading onto the magenta. Keep the subject, layout and "
         "proportions of the attached reference ({ref}) and draw it far better.")
LEVIATHAN = ("The Leviathan, the boss at the bottom of the mine: a sea serpent the size of a shuttle that lives in a "
             "black underground ocean on the Moon. Long teal neck and body, a pale cream throat and belly banded in "
             "ridges, a broad flat head with two short horns, a wide mouth full of pale fangs, and big eyes glowing "
             "orange like a reactor core. A frill of violet fins either side of its head, a row of violet spines down "
             "its back. Two long front flippers ending in three hooked claws. Wet, glinting skin with darker scales.")
WATERLINE = (" It is rising out of the water: draw only the part above the water, and cut the body off with a "
             "straight, flat edge along the bottom of the picture, where the water would be. Draw no water, no "
             "splash and no ripples (the game draws those).")

# [file name, what, which reference, style, the prompt's own lines]
PICS = [
    ("leviathan_idle", "The Leviathan, waiting", "leviathan_idle_ref", CREATURE,
     LEVIATHAN + WATERLINE + " It faces you, head held high in the upper middle of the picture, both flippers resting on "
     "the water either side of it, claws spread. Calm and menacing, mouth a little open. Big: it will be shown 8 tiles "
     "(192 pixels) wide, a player is 24 x 48."),
    ("leviathan_rear", "The Leviathan, rearing back to throw", "leviathan_rear_ref", CREATURE,
     LEVIATHAN + WATERLINE + " Match the attached picture of it (leviathan_idle.png) exactly: the same creature, "
     "colours, size and markings. Here it rears back, head pulled up and back, its right flipper raised high behind "
     "its head clutching a big black boulder. Same scale as the idle."),
    ("leviathan_throw", "The Leviathan, throwing", "leviathan_throw_ref", CREATURE,
     LEVIATHAN + WATERLINE + " Match the attached picture of it (leviathan_idle.png) exactly: the same creature, "
     "colours, size and markings. Here it lunges forward and down towards you, mouth open, its right flipper flung "
     "forward and empty (the rock has just left it). Same scale as the idle."),
    ("leviathan_roar", "The Leviathan, roaring", "leviathan_roar_ref", CREATURE,
     LEVIATHAN + WATERLINE + " Match the attached picture of it (leviathan_idle.png) exactly: the same creature, "
     "colours, size and markings. Here it throws its head straight up and back, jaws wide open in a roar, both "
     "flippers raised high to beat the cavern roof above. Same scale as the idle."),
    ("tentacle_segment", "One section of a tentacle", "tentacle_segment_ref", PROPS,
     "One round section of one of the Leviathan's thick tentacles, seen from straight above: a faceted round slice of "
     "teal skin, lit top-left and darker bottom-right, with one violet sucker showing on its lower right. The game "
     "draws a tentacle as a chain of these, so it must look right overlapping copies of itself and must be round, "
     "not long. It will be shown 24 x 24."),
    ("tentacle_tip", "The tip of a tentacle", "tentacle_tip_ref", PROPS,
     "The tapering tip of one of the Leviathan's tentacles, seen from the side, pointing straight to the RIGHT and "
     "curling up slightly at the very end, teal on top with a row of small violet suckers along its underside. The "
     "thick end on the left is cut off round, where it joins the chain of sections. It will be shown 24 x 24."),
    ("boss_rock", "A thrown rock", "boss_rock_ref", PROPS,
     "A fist-sized boulder of wet blue-black sea rock, the kind the Leviathan hurls from the shore: jagged facets, a "
     "lit top-left face, a wet glint, darker underside. It will be shown 24 x 24."),
    ("boss_rock_falling", "A falling rock from the cavern roof", "boss_rock_falling_ref", PROPS,
     "A chunk of cave roof broken loose: paler grey-violet rock than the sea boulder, jagged, with a crack across it "
     "and a few flecks of moss on top. It will be shown 24 x 24."),
    ("tide_pool", "A tide pool", "tide_pool_ref", PROPS,
     "A small tide pool in a dark shingle beach, seen from above: a faceted round rim of wet black rock and pebbles, "
     "deep blue-black water inside with a pale sheen at the top left. The Leviathan's tentacles burst out of these. "
     "Nothing outside the rim: the beach around it is the game's floor. It fills a 2 x 2-tile square (48 x 48)."),
    ("treasure_chest", "A Navy survey cache, shut", "treasure_chest_ref", PROPS,
     "An old Terran Navy survey cache found deep in the mine, sealed sixty years ago: a squat steel footlocker with "
     "brass corner caps, a faded blue Navy stripe across the lid, a stencilled survey mark and a heavy latch. Shut. "
     "Seen from the top-down 3/4 angle, so you see its lid and its front. It will be shown 24 x 24, one tile."),
    ("treasure_chest_open", "The same cache, open", "treasure_chest_open_ref", PROPS,
     "Match the attached shut cache (treasure_chest.png) exactly. Here its lid is swung up and back, standing open "
     "behind it, and warm yellow light spills up out of it. The same size and angle as the shut one."),
    ("blaster_bolt", "A blaster bolt", "blaster_bolt_ref", PROPS,
     "A short blaster bolt seen from the side, pointing straight to the RIGHT: a stubby dart of orange energy with a "
     "bright yellow core and a near-white tip at the right end. A crisp shape with hard edges and no soft glow. It "
     "will be shown 18 x 9."),
    ("leech_ring", "The Leech ring (inventory icon)", "leech_ring_ref", PROPS.replace(
        "Top-down 3/4 view", "Inventory icon, a straight-on view"),
     "A 24 x 24 inventory icon of the Leech ring: a band of dark steel seen at a slant, a chip of violet crystal set "
     "on top that faintly glows. The ring fills about 20 px, centred, with a closed 1-px outline. One main colour, "
     "one accent, a 1-2 px highlight at the top left."),
]


def png(im):
    b = io.BytesIO()
    im.save(b, "PNG")
    return b.getvalue()


def on_magenta(im, k):
    big = im.resize((im.width * k, im.height * k), Image.NEAREST)
    bg = Image.new("RGBA", (big.width + 40, big.height + 40), MAGENTA)
    flat = Image.new("RGBA", big.size, MAGENTA)
    flat.alpha_composite(big)
    bg.paste(flat, (20, 20), big.split()[3].point(lambda v: 255 if v > 40 else 0))
    return bg


def refs():
    """Each picture's stand-in, cut out of the game's files."""
    out = {}
    lev = Image.open(os.path.join(ART, "boss", "leviathan_boss.png")).convert("RGBA")
    fw = lev.width // 8
    for name, frame in (("leviathan_idle", 0), ("leviathan_rear", 2), ("leviathan_throw", 3), ("leviathan_roar", 4)):
        cell = lev.crop((frame * fw, 0, frame * fw + fw, lev.height))
        out[name + "_ref"] = on_magenta(cell.crop(cell.getbbox()), 4)
    for name in ("tentacle_segment", "tentacle_tip"):
        out[name + "_ref"] = on_magenta(Image.open(os.path.join(ART, "boss", name + ".png")).convert("RGBA"), 10)
    rock = Image.open(os.path.join(ART, "boss", "boss_rock.png")).convert("RGBA")
    h = rock.height
    out["boss_rock_ref"] = on_magenta(rock.crop((0, 0, h, h)), 10)
    out["boss_rock_falling_ref"] = on_magenta(rock.crop((h, 0, 2 * h, h)), 10)
    pool = Image.open(os.path.join(ART, "boss", "tide_pool.png")).convert("RGBA")
    out["tide_pool_ref"] = on_magenta(pool.crop((0, 0, pool.height, pool.height)), 6)
    chest = Image.open(os.path.join(ART, "lunar", "treasure_chest.png")).convert("RGBA")
    h = chest.height
    out["treasure_chest_ref"] = on_magenta(chest.crop((0, 0, h, h)), 10)
    out["treasure_chest_open_ref"] = on_magenta(chest.crop((h, 0, 2 * h, h)), 10)
    out["blaster_bolt_ref"] = on_magenta(Image.open(os.path.join(ART, "fx", "blaster_bolt.png")).convert("RGBA"), 12)
    atlas = Image.open(os.path.join(ART, "items.png")).convert("RGBA")
    out["leech_ring_ref"] = on_magenta(atlas.crop((340 * 24, 0, 341 * 24, 24)), 10)
    return out


def palette_files():
    rows = list(PAL.items())
    sw, lab = 64, 110
    im = Image.new("RGBA", (lab + sw * 5 + 10, len(rows) * (sw + 18) + 10), (36, 32, 40, 255))
    d = ImageDraw.Draw(im)
    for r, (name, ramp) in enumerate(rows):
        y = 6 + r * (sw + 18)
        d.text((8, y + sw // 2 - 6), name, fill=(240, 232, 220, 255))
        for i, h in enumerate(ramp):
            c = tuple(int(h[k:k + 2], 16) for k in (0, 2, 4))
            d.rectangle((lab + i * sw, y, lab + i * sw + sw - 4, y + sw - 4), fill=c + (255,))
            d.text((lab + i * sw, y + sw - 2), "#" + h, fill=(240, 232, 220, 255))
    hexes = "\n".join(h for ramp in PAL.values() for h in ramp) + "\n"
    gpl = "GIMP Palette\nName: Echo Landing\nColumns: 5\n#\n" + "".join(
        "%3d %3d %3d\t%s %d\n" % (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), name, i + 1)
        for name, ramp in PAL.items() for i, h in enumerate(ramp))
    return png(im), hexes, gpl


def look():
    """The stand-ins at the game's size (24 px a tile), beside a player, on a shingle shore by the water, x3."""
    W, H = 24 * 22, 24 * 12
    c = Image.new("RGBA", (W, H), (52, 48, 62, 255))
    d = ImageDraw.Draw(c)
    for x in range(0, W, 24):
        d.line((x, 0, x, H), fill=(60, 56, 72, 255))
    for y in range(0, H, 24):
        d.line((0, y, W, y), fill=(60, 56, 72, 255))
    d.rectangle((24 * 13, 0, W, H), fill=(18, 28, 46, 255))                  # the sea
    lev = Image.open(os.path.join(ART, "boss", "leviathan_boss.png")).convert("RGBA")
    fw = lev.width // 8
    body = lev.crop((0, 0, fw, lev.height)).resize((192, 192), Image.NEAREST)   # at the size the game shows it
    c.alpha_composite(body, (24 * 13 + 12, H - 192 - 30 + 24))
    pool = Image.open(os.path.join(ART, "boss", "tide_pool.png")).convert("RGBA")
    c.alpha_composite(pool.crop((0, 0, pool.height, pool.height)).resize((48, 48), Image.NEAREST), (24 * 2, 24 * 6))
    seg = Image.open(os.path.join(ART, "boss", "tentacle_segment.png")).convert("RGBA").resize((24, 24), Image.NEAREST)
    tip = Image.open(os.path.join(ART, "boss", "tentacle_tip.png")).convert("RGBA").resize((24, 24), Image.NEAREST)
    for i in range(5):                                                          # a tentacle lying stunned
        s = seg.resize((22 - i * 2, 22 - i * 2), Image.NEAREST)
        c.alpha_composite(s, (24 * 3 + 6 + i * 14 + (22 - s.width) // 2, 24 * 6 + 14 + (22 - s.height) // 2))
    c.alpha_composite(tip.resize((14, 14), Image.NEAREST), (24 * 3 + 6 + 5 * 14, 24 * 6 + 18))
    pl = Image.open(os.path.join(ROOT, "docs", "player_turnaround_24x48.png")).convert("RGBA").crop((0, 0, 24, 48))
    c.alpha_composite(pl, (24 * 9, 24 * 7))
    rock = Image.open(os.path.join(ART, "boss", "boss_rock.png")).convert("RGBA")
    h = rock.height
    c.alpha_composite(rock.crop((0, 0, h, h)).resize((24, 24), Image.NEAREST), (24 * 10 + 6, 24 * 4))
    c.alpha_composite(rock.crop((h, 0, 2 * h, h)).resize((24, 24), Image.NEAREST), (24 * 7, 24 * 2))
    chest = Image.open(os.path.join(ART, "lunar", "treasure_chest.png")).convert("RGBA")
    h = chest.height
    c.alpha_composite(chest.crop((0, 0, h, h)).resize((24, 24), Image.NEAREST), (24 * 1, 24 * 1))
    c.alpha_composite(chest.crop((h, 0, 2 * h, h)).resize((24, 24), Image.NEAREST), (24 * 2, 24 * 1))
    bolt = Image.open(os.path.join(ART, "fx", "blaster_bolt.png")).convert("RGBA").resize((18, 9), Image.NEAREST)
    c.alpha_composite(bolt, (24 * 10 + 8, 24 * 7 + 14))
    return png(c.resize((W * 3, H * 3), Image.NEAREST))


def frames_sheet():
    """How the eight frames are made from the four poses, with the waterline marked, at 192 x 192 a frame."""
    lev = Image.open(os.path.join(ART, "boss", "leviathan_boss.png")).convert("RGBA")
    big = lev.resize((192 * 8, 192), Image.NEAREST)
    c = Image.new("RGBA", (big.width, big.height + 30), (40, 44, 58, 255))
    c.alpha_composite(big, (0, 0))
    d = ImageDraw.Draw(c)
    names = ["0 idle", "1 idle (made)", "2 rear", "3 throw", "4 roar", "5 hurt (made)", "6 half under (made)",
             "7 sunk (made)"]
    for i, n in enumerate(names):
        d.rectangle((i * 192, 0, i * 192 + 191, 191), outline=(90, 96, 120, 255))
        d.line((i * 192, 168, i * 192 + 191, 168), fill=(80, 170, 220, 255))
        d.text((i * 192 + 6, 196), n, fill=(236, 230, 214, 255))
    return png(c)


def prompts():
    out = ["# Prompts: the Leviathan fight and the treasure floors\n",
           "Attach to every prompt: `palette/echo_landing_palette.png` and that picture's reference from `refs/`. For "
           "the three Leviathan poses after the first, and the open cache, also attach the picture you've already "
           "made (named in the prompt). Paste the grey block. Save what comes back in `returns/` under the heading's "
           "file name.\n"]
    for name, title, ref, style, what in PICS:
        out.append("## %s.png\n\n%s. Attach `refs/%s.png`.\n\n```\nDraw this for a game: %s.\n\n%s\n\n%s\n\n%s\n```\n" % (
            name, title, ref, title, what, style, RULES.format(ref=ref + ".png")))
    return "\n".join(out)


def main():
    pal_png, pal_hex, pal_gpl = palette_files()
    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("README.md", open(os.path.join(ROOT, "docs", "LEVIATHAN_ART_HANDOFF.md")).read())
        z.writestr("PROMPTS.md", prompts())
        for name, im in refs().items():
            z.writestr("refs/%s.png" % name, png(im))
        z.writestr("palette/echo_landing_palette.png", pal_png)
        z.writestr("palette/echo_landing_palette.hex", pal_hex)
        z.writestr("palette/echo_landing_palette.gpl", pal_gpl)
        z.writestr("look/arena_at_game_size.png", look())
        z.writestr("look/leviathan_frames.png", frames_sheet())
        z.writestr("returns/PUT_CHATGPT_PICTURES_HERE.txt",
                   "Save each picture here under its exact name: " + ", ".join(p[0] + ".png" for p in PICS) + "\n")
    print("wrote", OUT)


if __name__ == "__main__":
    main()
