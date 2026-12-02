#!/usr/bin/env python3
"""The Neutral Zone Summit's three envoys (2 Dec 2026), for scripts/story_scenes.gd "neutral_summit" (shown with
the cutscene's wsprite step, front-facing and still, like Refugee Night's people).

Claude's stand-ins until the artist draws them (on the Art Fix List), made the way tools/dev/guest_art.py makes the
hotel guests:
  - Commodore Adair Hale (Terran Empire): a human from the character creator's layers, in Navy blue with a medal,
    grey hair cut short.
  - Hierarch Kesh'val (the Zaa'sh Junta's Temple): Tar'Besh's sheet recoloured, slate-teal scales and indigo robes.
  - Delegate Aurel Dacre (the Collective): Corvin's sheet recoloured, sky-blue skin, copper hair and a Collective green-grey coat.

  python3 -I tools/dev/envoy_art.py

Writes art/story/envoy_navy.png, envoy_temple.png and envoy_collective.png (24 x 48 each, the standing frame facing
you) and /tmp/envoys/preview.png.
"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import guest_art as g  # noqa: E402

ROOT = g.ROOT
OUT = os.path.join(ROOT, "art", "story")


def commodore():
    look = {"hair": 6, "tops": 2, "bottoms": 1, "faces": 0, "hairColor": "#d9d9df", "eyeColor": "#3f6fb3",
            "skinColor": "#c68652", "topColor": "#3f5a8a", "bottomColor": "#30343c"}
    out = g.tinted("bottoms", look)
    for k in ["faces", "tops", "hair"]:
        out.alpha_composite(g.tinted(k, look))
    return out


def recolour(template, skin, clothes):
    """A resident's sheet with the head's colours put through skin() and everything else through clothes()."""
    sheet = Image.open(os.path.join(ROOT, "art", "npc_%s.png" % template)).convert("RGBA")
    head = g.head_colours(sheet)
    px = sheet.load()
    done = {}
    for y in range(sheet.height):
        for x in range(sheet.width):
            r, gg, b, a = px[x, y]
            if a == 0:
                continue
            key = (r, gg, b)
            if key not in done:
                import colorsys
                h, s, v = colorsys.rgb_to_hsv(r / 255.0, gg / 255.0, b / 255.0)
                if v < 0.2 or s < 0.1:
                    done[key] = key                     # outlines, blacks, greys and whites stay
                else:
                    done[key] = skin(key) if key in head else clothes(key)
            px[x, y] = done[key] + (a,)
    return sheet


def main():
    os.makedirs(OUT, exist_ok=True)
    envoys = [
        ("envoy_navy", commodore()),
        # Tar'Besh is gold in crimson: the Hierarch is slate-teal in indigo
        ("envoy_temple", recolour("tarbesh", g.shifter(0.42, 0.45, 0.9), g.shifter(0.70, 0.9, 0.85))),
        # Corvin is teal and red-haired in plum: the delegate is sky-blue and copper-haired in a Collective green-grey coat
        ("envoy_collective", recolour("corvin", g.shifter(0.08, 0.8, 1.0), g.shifter(0.32, 0.45, 1.0))),
    ]
    scale = 4
    prev = Image.new("RGBA", (len(envoys) * 28 * scale, 48 * scale), (214, 210, 200, 255))
    for i, (name, sheet) in enumerate(envoys):
        still = sheet.crop((0, 0, 24, 48))
        path = os.path.join(OUT, name + ".png")
        still.save(path)
        print(os.path.relpath(path, ROOT))
        prev.alpha_composite(still.resize((24 * scale, 48 * scale), Image.NEAREST), (i * 28 * scale, 0))
    os.makedirs("/tmp/envoys", exist_ok=True)
    prev.save("/tmp/envoys/preview.png")


if __name__ == "__main__":
    main()
