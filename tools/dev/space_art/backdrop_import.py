"""Brings the redrawn space backdrops into the game (8 Dec 2026; the handoff is docs/SPACE_BACKDROP_HANDOFF.md).

    python3 -I tools/dev/space_art/backdrop_import.py <returns folder or .zip> [--preview out.png] [--dry]

Zachary, 8 Dec: the backdrops aren't "as exciting and colorful as FTL's art". ChatGPT paints the 12 scenes again;
this takes what comes back. For each <scene>.png it finds (NAMES; read straight from the zip, nothing unpacked):
 1. keeps the picture it replaces once, in art/ships/backdrops/old/ (the pixel-art pack), so nothing is lost;
 2. crops it to 16:9 about its middle and scales it to 1920 x 1080 (ui/ship_screen.gd backdrop_xf covers the
    battle with a picture this wide exactly, not in whole screen pixels);
 3. writes it as art/ships/backdrops/<scene>.png;
 4. writes the copy the battles and the story's space scenes draw, art/ships/backdrops/far/<scene>.png, pushed
    back much more lightly than the old pack was (tools/dev/backdrop_depth.py took away almost half the colour and
    a third of the contrast; this keeps most of both, since the point is colour).
Then a contact sheet (--preview, default /tmp/backdrops_in.png) of what came in as the battle shows it: the top and
bottom the battle hides are shaded. --dry writes only the contact sheet.

The light animation over them (scripts/space_life.gd LIFE) is placed by each scene's layout; if a picture comes
back with its comet, storm or eclipse somewhere else, move that scene's entry to match.
"""
import io, os, sys, zipfile
import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
ART = os.path.join(ROOT, "art", "ships", "backdrops")
NAMES = ["home", "empty", "asteroids", "comet", "eclipse", "ion_storm", "nebula", "ice_field", "ice_moon", "moons",
         "ocean_planet", "ringed_planet"]
SIZE = (1920, 1080)
SHOWN = 0.75              # the share of the picture's height a battle shows (its view is about 2.37 : 1)

# the battles' copy: a little darker and a little toward the navy of space, most of the colour kept
COLOUR_KEPT = 0.88
CONTRAST = 0.86
DARKER = 0.86
HAZE = np.array([0.05, 0.06, 0.11])


def push_back(im):
    rgb = np.asarray(im.convert("RGB")).astype(np.float32) / 255.0
    grey = rgb @ np.array([0.299, 0.587, 0.114])
    rgb = rgb * COLOUR_KEPT + grey[..., None] * (1.0 - COLOUR_KEPT)
    rgb = HAZE + (rgb - HAZE) * CONTRAST
    rgb *= DARKER
    return Image.fromarray((np.clip(rgb, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB")


def to_size(im):
    im = im.convert("RGB")
    want = SIZE[0] / SIZE[1]
    if im.width / im.height > want:
        w = round(im.height * want)
        im = im.crop(((im.width - w) // 2, 0, (im.width - w) // 2 + w, im.height))
    else:
        h = round(im.width / want)
        im = im.crop((0, (im.height - h) // 2, im.width, (im.height - h) // 2 + h))
    return im.resize(SIZE, Image.LANCZOS)


def found(src):
    """[(scene, PIL image)] from a folder or a zip, by file name (any folder inside the zip)."""
    out = []
    if src.lower().endswith(".zip"):
        with zipfile.ZipFile(src) as z:
            for info in z.infolist():
                base = os.path.basename(info.filename).lower()
                stem, ext = os.path.splitext(base)
                if stem in NAMES and ext in (".png", ".jpg", ".jpeg", ".webp") and not info.is_dir():
                    out.append((stem, Image.open(io.BytesIO(z.read(info)))))
    else:
        for base in sorted(os.listdir(src)):
            stem, ext = os.path.splitext(base.lower())
            if stem in NAMES and ext in (".png", ".jpg", ".jpeg", ".webp"):
                out.append((stem, Image.open(os.path.join(src, base))))
    return out


def sheet(done):
    tw, th = 480, 270
    c = Image.new("RGB", (tw * 3 + 40, (th + 30) * ((len(done) + 2) // 3) + 10), (24, 26, 34))
    d = ImageDraw.Draw(c)
    for i, (name, im) in enumerate(done):
        x, y = 10 + (i % 3) * (tw + 10), 10 + (i // 3) * (th + 30)
        c.paste(push_back(im).resize((tw, th), Image.LANCZOS), (x, y))
        band = round(th * (1 - SHOWN) / 2)
        shade = Image.new("RGBA", (tw, band), (0, 0, 0, 150))
        c.paste(shade, (x, y), shade)
        c.paste(shade, (x, y + th - band), shade)
        d.text((x, y + th + 6), name + "  (shaded: hidden in battle)", fill=(220, 214, 200))
    return c


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not args:
        print(__doc__)
        return
    preview = "/tmp/backdrops_in.png"
    if "--preview" in sys.argv:
        preview = sys.argv[sys.argv.index("--preview") + 1]
        args = [a for a in args if a != preview]
    dry = "--dry" in sys.argv
    done = [(name, to_size(im)) for name, im in found(args[0])]
    if not done:
        print("no pictures named", ", ".join(n + ".png" for n in NAMES), "in", args[0])
        return
    os.makedirs(os.path.join(ART, "old"), exist_ok=True)
    os.makedirs(os.path.join(ART, "far"), exist_ok=True)
    for name, im in done:
        if dry:
            continue
        here = os.path.join(ART, name + ".png")
        keep = os.path.join(ART, "old", name + ".png")
        if os.path.exists(here) and not os.path.exists(keep):
            os.replace(here, keep)
        im.save(here, optimize=True)
        push_back(im).save(os.path.join(ART, "far", name + ".png"), optimize=True)
    sheet(done).save(preview)
    missing = [n for n in NAMES if n not in {d[0] for d in done}]
    print("%s %d: %s" % ("checked" if dry else "brought in", len(done), ", ".join(d[0] for d in done)))
    if missing:
        print("not in this lot:", ", ".join(missing))
    print("contact sheet:", preview)


if __name__ == "__main__":
    main()
