"""Bake the indexed crew keys to native layer and dye-mask PNGs with Pillow.
Run from the project root with python tools/dev/crew/build_layers.py
"""
from pathlib import Path
from PIL import Image

from boots import bottoms
from heads import HAIR, face, hair
from sleeves import walk_top
from ink import SIZE
from gestures import action, ROWS, WATER

ROOT = Path(__file__).resolve().parents[3]
ART = ROOT / "art" / "player"


def atlas(width, height):
    return [Image.new("RGBA", (width * SIZE[0], height * SIZE[1])) for _ in range(2)]


def write(layer, sheets):
    for tag, sheet in zip(("", "_mask"), sheets):
        sheet.save(ART / (layer + tag + ".png"), optimize=True)


def make_walk():
    draws = {"bottoms": bottoms, "faces": lambda _, d, b: face(d, b),
             "tops": walk_top, "hair": hair}
    for layer, draw in draws.items():
        choices = len(HAIR) if layer == "hair" else 10
        sheets = atlas(4, 5 * choices)
        for style in range(choices):
            for beat in range(5):
                for view in range(4):
                    cell = draw(style, view, beat)
                    left = view * SIZE[0]
                    top = (style * 5 + beat) * SIZE[1]
                    for sheet, sprite in zip(sheets, cell.pixels(layer)):
                        sheet.paste(sprite, (left, top))
        write(layer, sheets)


def make_actions():
    sheets = atlas(40, len(ROWS))
    front = Image.new("RGBA", sheets[0].size)
    # Preserve the old second-body space for readers of the two-body layout.
    mask = Image.new("RGBA", (40 * SIZE[0], len(WATER) * SIZE[1] * 2))
    for style in range(10):
        for row, pose in enumerate(ROWS):
            for view in range(4):
                cell, arm = action(style, view, row)
                x = (style * 4 + view) * SIZE[0]
                for sheet, sprite in zip(sheets, cell.pixels("action_tops")):
                    sheet.paste(sprite, (x, row * SIZE[1]))
                if arm:
                    y = row * SIZE[1]
                    front.paste("white", (x, y, x + SIZE[0], y + SIZE[1]), arm.opaque())
                    if pose in WATER:
                        y = WATER.index(pose) * SIZE[1]
                        mask.paste("white", (x, y, x + SIZE[0], y + SIZE[1]), arm.opaque())
    write("action_tops", sheets)
    front.save(ART / "action_front_mask.png", optimize=True)
    mask.save(ART / "watering_arm_mask.png", optimize=True)


if __name__ == "__main__":
    make_walk()
    make_actions()
