"""A picture of Glare legs as the game fills them (9 Dec 2026): the map from tools/dev/render_smooth.py with sun-rocks,
veins, crystal caches, a boulder and the band's creatures scattered on it the way main.gd _fill_cavern does (roughly:
the counts and kinds, not the exact random draw). For checking the look without running Godot.

Usage: python3 tools/dev/mock_glare_fill.py GAME_DIR OUT.png
"""
import json, os, random, subprocess, sys
from PIL import Image

GAME = sys.argv[1] if len(sys.argv) > 1 else '.'
OUT = sys.argv[2] if len(sys.argv) > 2 else 'glare_fill.png'
PX = 24                                    # render_smooth draws a 16-unit tile as 24 pixels
MOBS = {'flats': ['glass_beetle', 'glass_beetle', 'sun_skimmer', 'mirage'],
        'canyons': ['cinder_hound', 'slag_spitter', 'slag_spitter', 'ember_swarm'],
        'anchor': ['sentinel', 'lens_drone', 'lens_drone', 'shard_mite', 'shard_mite']}
W_UNITS = {'glass_beetle': 18, 'sun_skimmer': 18, 'mirage': 16, 'cinder_hound': 30, 'slag_spitter': 18, 'ember_swarm': 10,
           'sentinel': 30, 'lens_drone': 18, 'shard_mite': 14}
VEINS = {'flats': ['gold_ore', 'titanium_ore', 'rare_earths', 'precursor_ore'],
         'canyons': ['precursor_ore', 'titanium_ore', 'cobalt_60', 'basalt_core', 'gold_ore'],
         'anchor': ['precursor_ore', 'precursor_ore', 'cobalt_60', 'basalt_core', 'rare_earths']}


def sunward():
    s = open(os.path.join(GAME, 'scripts', 'map_data.gd')).read()
    i = s.index('const SUNWARD = ') + len('const SUNWARD = ')
    return json.loads(s[i:].split('\n')[0])


def art(name):
    return Image.open(os.path.join(GAME, 'art', name + '.png')).convert('RGBA')


def frame0(sheet, cols=2):
    w = sheet.width // cols
    return sheet.crop((0, 0, w, sheet.height))


def put(canvas, img, tile, scale=1.0, foot=0):
    """Draw img with its bottom centre on the tile's lower middle."""
    if scale != 1.0:
        img = img.resize((max(1, int(img.width * scale)), max(1, int(img.height * scale))), Image.NEAREST)
    x = int((tile[0] + 0.5) * PX - img.width / 2)
    y = int((tile[1] + 1) * PX - img.height + foot)
    canvas.alpha_composite(img, (x, y))


def leg(key, band, leg_no, seed):
    path = '/tmp/_glare_%s.png' % key
    subprocess.run([sys.executable, os.path.join(GAME, 'tools', 'dev', 'render_smooth.py'), GAME, key, path], check=True,
                   stdout=subprocess.DEVNULL)
    im = Image.open(path).convert('RGBA')
    info = sunward()['maps'][key]
    rnd = random.Random(seed)
    spots = [tuple(s) for s in info['spots']]
    rnd.shuffle(spots)
    up = tuple(info['up'])
    spots = [s for s in spots if abs(s[0] - up[0]) + abs(s[1] - up[1]) > 3]
    mobs = []
    for _ in range(min(5 + leg_no // 5, 10)):
        k = rnd.choice(MOBS[band])
        mobs += [k, k, k] if k == 'ember_swarm' else [k]
    veins, caches = rnd.randint(6, 10), min(3, rnd.randint(1, 1 + leg_no // 8))
    rocks = rnd.randint(40, 55)
    stones = [frame0(art('stone_%s_%d' % (band, i))) for i in range(3)]
    draw = []                               # (y, img, tile, scale)
    i = 0
    for s in spots:
        if i < len(mobs):
            pass
        elif i < len(mobs) + veins:
            draw.append((s[1], frame0(art(rnd.choice(VEINS[band]))), s, 1.0))
        elif i < len(mobs) + veins + caches:
            draw.append((s[1], frame0(art('sun_cache')), s, 1.0))
        elif i < len(mobs) + veins + caches + rocks:
            draw.append((s[1], rnd.choice(stones), s, 1.0))
        else:
            break
        i += 1
    swarm = None
    for k, s in zip(mobs, spots):
        sheet = art('enemy_' + k)
        fw, fh = sheet.width // 4, sheet.height // 5
        fr = sheet.crop((0, 0, fw, fh))
        tile = s
        if k == 'ember_swarm':
            if swarm is None:
                swarm = s
            else:
                tile = (swarm[0] + rnd.uniform(-0.45, 0.45), swarm[1] + rnd.uniform(-0.3, 0.3))
        draw.append((tile[1] + 0.2, fr, tile, W_UNITS[k] * 1.5 / fw))
    for _, img, tile, sc in sorted(draw, key=lambda d: d[0]):
        put(im, img, tile, sc)
    return im


def main():
    data = sunward()
    picks = [('sun_1', 'flats', 4, 3), ('sun_6_m', 'canyons', 14, 7), ('sun_7', 'anchor', 22, 11)]
    legs = [leg(k, b, n, sd) for k, b, n, sd in picks]
    w = max(l.width for l in legs)
    sheet = Image.new('RGBA', (w, sum(l.height for l in legs) + 16 * (len(legs) - 1)), (20, 16, 24, 255))
    y = 0
    for l in legs:
        sheet.alpha_composite(l, (0, y))
        y += l.height + 16
    sheet.convert('RGB').save(OUT)
    print('wrote', OUT, [p[0] for p in picks])


if __name__ == '__main__':
    main()
