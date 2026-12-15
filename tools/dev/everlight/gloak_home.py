"""Preview the exported Gloak papers, paving and inventory icons together.

Use the Gloak sheet in artwork/station/rooms and the inventory sheets in
artwork/inventory for edits. Run the two Aseprite exporters listed in
artwork/README.md before producing this contact sheet.
"""

from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
ART = HERE.parents[2] / "art"
FIRST_ICON = 349

PAPERS = ("gloak_panelling", "moonquilt_paper", "gloak_leaf_paper", "nightfall_stripe")
FLOORS = ("gloak_boards", "gloak_herringbone", "nightstone_pavers", "gloak_chip_path")


def main():
    preview = Image.new("RGBA", (616, 164), (40, 36, 56, 255))
    with Image.open(ART / "lunar/wallpapers.png") as atlas:
        assert atlas.size == (48 * len(PAPERS), 48)
        for i, _ in enumerate(PAPERS):
            piece = atlas.crop((48*i, 0, 48*(i+1), 48)).convert("RGBA")
            for x in range(3):
                preview.alpha_composite(piece, (8 + i*152 + 48*x, 4))
    for i, name in enumerate(FLOORS):
        with Image.open(ART / "decor" / (name + ".png")) as patch:
            assert patch.size == (24, 24)
            tile = patch.convert("RGBA")
            for y in range(3):
                for x in range(4):
                    preview.alpha_composite(tile, (8 + i*152 + 24*x, 60 + 24*y))
    with Image.open(ART / "items.png") as items:
        for i, name in enumerate(PAPERS + FLOORS):
            left = (FIRST_ICON + i) * 24
            icon = items.crop((left, 0, left + 24, 24)).convert("RGBA")
            assert icon.getbbox(), name
            preview.alpha_composite(icon, (8 + i*28, 136))
    out = HERE / "out/gloak_home.png"
    out.parent.mkdir(exist_ok=True)
    preview.resize((preview.width*2, preview.height*2), Image.Resampling.NEAREST).save(out)
    print(out)


if __name__ == "__main__":
    main()
