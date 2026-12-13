"""Native-scale Everlight architecture and outdoor props.

Numbers in MATS are art pixels relative to the front centre of each
building. They mark the red threshold, independent of roof height, porch
colour or flowers in front. The loft uses a ladder beside the stall.
"""
from functools import lru_cache
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
T = 24
HOUSES = {
    'bow': (250, 223), 'corvin': (150, 221), 'ilvessa': (220, 190), 'garo': (186, 207),
    'wren': (192, 223), 'okko': (261, 207), 'saw': (186, 140), 'hall': (240, 223),
    'store': (168, 207), 'hens': (84, 72), 'smoke': (144, 207), 'cott_w': (168, 223),
    'cott_e': (168, 207), 'cott_l': (168, 223), 'shed': (84, 72), 'mast': (40, 150),
}
MATS = {'bow': (50, -29), 'garo': (4, -25), 'wren': (-2, -28),
        'okko': (37, -22), 'ilvessa': (0, -27), 'corvin': (84, -6)}
GROVE = ('lamp bench planter well pots tackle fruit cart market notice bees pennant '
         'citrus blossom willow cedar mossrock bole roses bells rushes lotus daisies fern '
         'ochre cactus glass cairn dreamtree caps chime geode arch pillar ruins shelf').split()


@lru_cache(None)
def _sheet(name):
    return Image.open(HERE / name).convert('RGBA')


@lru_cache(None)
def house(name):
    row, col = divmod(list(HOUSES).index(name), 4)
    width, height = HOUSES[name]
    x, y = col * 264 + 132 - width // 2, (row + 1) * 224
    return _sheet('homesteads.png').crop((x, y - height, x + width, y))


WAYSIDE = ('woodpile stores sign washing hedge fence scarecrow grain shrine log crag vine').split()


@lru_cache(None)
def sprite(name):
    if name in WAYSIDE:
        row, col = divmod(WAYSIDE.index(name), 4)
        sheet = _sheet('wayside.png')
    else:
        row, col = divmod(GROVE.index(name), 6)
        sheet = _sheet('grove.png')
    tile = sheet.crop((col * 96, row * 96, (col + 1) * 96, (row + 1) * 96))
    return tile.crop(tile.getbbox())


def thresholds(placed):
    doors = {}
    for name, (dx, dy) in MATS.items():
        fx, fy = placed[name]['foot']
        # A mat centred across a tile boundary admits either approach.
        x = (fx + dx) / T
        doors[name] = {'tiles': sorted({int(x - .29), int(x + .29)}), 'row': int((fy + dy) // T)}
    return doors


@lru_cache(None)
def fixture(name):
    row, col = divmod(('bar', 'canopy', 'cargo', 'fire').index(name), 2)
    tile = _sheet('shelters.png').crop((col * 184, row * 112, (col + 1) * 184, (row + 1) * 112))
    return tile.crop(tile.getbbox())


@lru_cache(None)
def tree(kind):
    i, j = divmod(kind, 4)
    art = _sheet('canopy.png').crop((j*80, i*88, j*80+80, i*88+88))
    return art.crop(art.getbbox())


@lru_cache(None)
def relic(name):
    i, j = divmod(('warden', 'ward', 'split', 'seam').index(name), 2)
    tile = _sheet('warden.png').crop((j*96, i*112, j*96+96, i*112+112))
    return tile.crop(tile.getbbox())


def barrier(kind, width, height, index):
    """Variant at its native footprint. Images include a 4 px overhang."""
    row = ((2,2),(3,2),(3,3),(4,3)).index((width,height))*2 + (kind == 'bramble')
    cell = _sheet('thickets.png').crop((index*112,row*84,index*112+112,row*84+84))
    return cell.crop(cell.getbbox())
