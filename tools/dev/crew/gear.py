"""Equipped gear in the same 24 x 48 keys as the player.

Names match equipment identifiers. Every row shares the anchors, foot
positions and head bob of the walk layers. Colours are fixed by the items,
so a dye chosen in the locker never changes a piece of armour.
"""
from pathlib import Path
from PIL import Image
from boots import bottoms
from ink import Cell, FIXED, SIZE


INK = dict(FIXED, **{
    "1": "63303a", "2": "a3423e", "3": "ce5142", "4": "ed7653",
    "5": "ffab6c", "6": "ffd8ad", "7": "f4ae51", "8": "ffda73",
    "9": "fff2ad", "L": "2c424f", "M": "346276", "N": "49a5a7",
    "O": "96d6c2", "P": "4c2859", "Q": "694497", "R": "9b74c8",
    "S": "d8b9f2", "T": "552431", "U": "824349", "W": "abb6ce",
    "Y": "5a7089", "Z": "ffe3b5", "l": "287ea1", "h": "5ac6ec",
    "y": "b4eeff", "z": "df923e",
})


def sprite(f):
    im = Image.new("RGBA", SIZE)
    for y in range(SIZE[1]):
        for x in range(SIZE[0]):
            value = chr(f.image.getpixel((x, y)))
            if value in INK:
                im.putpixel((x, y), tuple(bytes.fromhex(INK[value])) + (255,))
            else:
                assert value == ".", value
    return im


def straw_hat(f, d, y):
    # Amber straw. Paired highlights mark the braid. The red band knots
    # at the back, with a folded field flower tucked into the right side.
    f.paint(1, 1 + y, [
        ".......0000000........",
        "......0789898700......",
        ".....078978778870.....",
        ".....087789878770.....",
        "....07898877877z70....",
        "....08887787777z70....",
        "....077777777zzzC0....",
        "...0A233322222221A0...",
        ".007A343333333321A700.",
        "07887A2222222221A78770",
        "08987877777777778877z0",
        "0787989898878878777zC0",
        "0Cz77zzz77777zzzzzCCC0",
        ".00CCzzzzzzzzzzzzCC00.",
        "...0000000000000000...",
    ])
    if d == 0:
        f.paint(4, 6 + y, [".t..t.", ".OOwsN", ".ww8wn", ".twnn.", "..n..."])
    elif d == 1:
        f.paint(8, 8 + y, [".00..00.", "04200230", "023H8320", "01203210",
                            ".030020.", ".210.230", "020..010"])
    else:
        f.paint(2, 8 + y, [".00.", "0420", "0230", "0120", ".020", "0210", "00.."])
        f.paint(8, 7 + y, [".t..t.", ".Ouw9.", ".w9Gw.", ".79w.."])


def knit_cap(f, d, y):
    f.paint(2, 1 + y, [
        "........0000........",
        ".......0wwwn0.......",
        ".......0wnnm0.......",
        "......003mm300......",
        "....004544433300....",
        "...04454343333320...",
        "..0443433233322320..",
        "..0434332333222320..",
        ".033233232322212210.",
        "00222222122212121100",
        "04545443443433433220",
        "04343323233223223210",
        "03243323233223223210",
        ".011212121211211110.",
        "..0000000000000000..",
    ])
    if d != 1:
        f.paint(5 if d == 0 else 15, 11 + y, ["0Gm0", "0nG0", ".00."])


def scarf(f, d, y):
    if d == 0:
        f.paint(5, 22 + y, [
            ".000......000.", "0OuN000000NNO0", "0NOOuuOOOOONM0", "0MNNOOOOOONML0",
            ".0MMNNNNNMML0.", "..00LLLLLL00.."])
        f.paint(7, 25 + y, [
            "0NOM0", "0ONM0", "0NNM0", "0HGG0", "0NMML", "0ONM0", ".G.k."])
    elif d == 1:
        f.paint(5, 22 + y, [
            ".000000000000.", "0NOOOOOOOOONM0", "0ONNNNOONNNMM0", ".0LMMMMMMMML0.",
            "..0000000000.."])
    else:
        f.paint(7, 22 + y, [
            ".000...000.", "0uNO000NNO0", "0NOuuOOONM0", "0MNNNOONML0",
            ".00MMMMML0.", "...000000.."])


def hard_hat(f, d, y):
    f.paint(1, 3 + y, [
        ".......00000000.......",
        ".....007989888700.....",
        "....078887z78877z0....",
        "...078887zC788777z0...",
        "..0788877zC787777zC0..",
        "..0878777zC7877zzzC0..",
        "..0777777zC77zzzzCB0..",
        ".0CABBBBBBBBBBBBAAAC0.",
        "00777z777777777777zC00",
        "0788888888888777777zC0",
        "0z77zzzzzzzzzzzzzCCCC0",
        ".00000000000000000000.",
    ])
    if d == 1:
        f.paint(8, 9 + y, ["00000000", "0BMqqMB0", "0AAAAAA0", ".000000."])
    else:
        f.paint(8 if d == 0 else 15, 6 + y, [
            "..000..", ".0kHGj0", "0kww9G0", "0Gww87A", "0C8GzB0",
            ".0BCC0.", "..000.."])


def aegis_helm(f, d, y):
    f.paint(1, 2 + y, [
        ".......00000000.......",
        ".....00ONwwwwON00.....",
        "....0wsOuwZnnNNww0....",
        "...0swwOMwnZnMNnwn0...",
        "..0wwwwOuwwwsONnnnr0..",
        "..0wZnnnOnssONnnnrr0..",
        ".0snZnnnnuOOunnnrrrq0.",
        ".0nnrrrnnnNNnnrrrrrq0.",
        "0snnnnnrrrNNrrrnnrrrq0",
        "0urnnnnnrrNNrrnnnrrqN0",
        "0MNOOOOONNMMNNOOOONMM0",
        "0LMLLLLLLLLLLLLLLLLML0",
        "0Mr0..............0rM0",
        "0Ns0..............0rN0",
        "0Ns0..............0rM0",
        ".00................00.",
    ])
    if d == 0:
        f.paint(8, 9 + y, ["...00...", "..0ys0..", ".0yhyh0.", "..0hl0..", "...00..."])
    elif d == 1:
        f.paint(4, 12 + y, ["MOOOOOOONNNNNNMM", "MLLLLLMMMMMMMMLM", "0MLLLLLLLLLLLLL0", ".00000000000000."])
    else:
        f.paint(5, 10 + y, [
            ".00000.", "0OnnsN0", "0NwwnN0", "0NnnrM0", ".0rqM0.", ".0rM0..", "..00..."])
        f.box(19, 14 + y, 22, 17 + y, ".")


def visor(f, d, y):
    # Wear the dark lens tipped up so conversations retain the eyes.
    f.paint(2, 9 + y, [
        ".000000000000000000.", "087GGGGGGGGGGGGG77z0", "07CBCCCCCCCCCCCCBCC0",
        "0CBBCCCCCCCCCCCCBBj0", ".0BBAAAAAAAAAAAABB0.", "..0000000000000000.."])
    if d == 1:
        f.paint(8, 10 + y, ["0nqqqqn0", "0rAAAAq0", "0rrrrrq0", ".000000."])
    else:
        f.paint(4 if d == 0 else 10, 8 + y, [
            ".000000000000.", "0nHHH88888GGG0", "0GPRSRQRRQQPC0", "0GQSQQRQPPQPC0",
            "0GRQQQPPQPPPC0", "0zCCCCCCCCCCB0", ".000000000000."])
    f.paint(2, 10 + y, ["0GG0", "0CBC", "0AAB", ".00."])


BOOTS = {
    # Dark leather, seams, toe caps, upper edge and strap.
    "work_boots": ("A", "B", "D", "G", "C"),
    "survey_boots": ("T", "U", "W", "n", "q"),
    "aegis_greaves": ("M", "r", "s", "u", "N"),
    "sunstride_boots": ("1", "v", "4", "H", "G"),
}
LAYERS = [knit_cap, straw_hat, hard_hat, aegis_helm, visor, scarf]


def make_footwear(item, view, beat):
    f = Cell()
    # Work pants use A, B and C only for the shoes. Reading the finished
    # cell respects the nearer shin crossing a shoe on the passing step.
    key = bottoms(0, view, beat).image
    dark, leather, toe, edge, band = BOOTS[item]
    for y in range(36, 46):
        for x in range(SIZE[0]):
            code = chr(key.getpixel((x, y)))
            if code in "ABC":
                colour = {"A": dark, "B": leather, "C": toe}[code]
                if chr(key.getpixel((x, y - 1))) not in "ABC":
                    colour = edge if code == "B" else band
                f.put(x, y, colour)
    return f


def make_icon(art):
    f = Cell()
    f.paint(1, 2, [
        "........000000........",
        "......0078898700......",
        ".....078989878770.....",
        "....07887878878770....",
        "....089888777877z0....",
        "...0788878887877zC0...",
        "...087788777777zzC0...",
        "...07zz777777zzzzB0...",
        "..0A222BBBBBBBBB2A00..",
        ".07A34433333333321070.",
        "0787A233322222221A8770",
        "078870AAAAABBBBA078770",
        "07898877777777777877z0",
        "0z87788898988787777zC0",
        ".0Czz77777877777zzCC0.",
        "..00CCCCzzzzzzCCCC00..",
        "....00000000000000....",
    ])
    f.paint(4, 9, ["..t..t.", ".OOwsN.", ".ww8wn.", ".tnGn..", "..n...."])
    # The small flower uses the same golden centre as the worn brim.
    icon = sprite(f).crop((0, 0, 24, 24))
    icon.save(art / "items" / "straw_hat.png", optimize=True)
    old = Image.open(art / "items.png").convert("RGBA")
    slot = 432
    assert old.height == 24 and old.width >= slot * 24
    atlas = Image.new("RGBA", (max(old.width, (slot + 1) * 24), 24))
    atlas.paste(old, (0, 0))
    atlas.paste(icon, (slot * 24, 0))
    atlas.save(art / "items.png", optimize=True)


def build(art):
    texture = Image.new("RGBA", (SIZE[0] * 4, (len(LAYERS) + len(BOOTS)) * 5 * SIZE[1]))
    for view in range(4):
        for beat in range(5):
            for index, item in enumerate(LAYERS + list(BOOTS)):
                if callable(item):
                    f = Cell()
                    item(f, min(2, view), int(beat in (1, 2)))
                    if view == 2:
                        f = f.flip()
                else:
                    f = make_footwear(item, view, beat)
                texture.paste(sprite(f), (SIZE[0] * view, (index * 5 + beat) * SIZE[1]))
    texture.save(art / "player" / "gear.png", optimize=True)
    make_icon(art)


if __name__ == "__main__":
    build(Path(__file__).resolve().parents[3] / "art")
