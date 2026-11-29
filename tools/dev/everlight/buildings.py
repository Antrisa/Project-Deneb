# Village buildings for Everlight Falls. Front-facing 3/4 view, straight and 45-degree
# edges only, lit from the west, chest-style outline. Sizes come from the plan footprints.
from PIL import Image, ImageDraw
import random
from sprites import new, outline, poly, rect, glow, crystal, log, log_stack, grade, reshade

WOOD = [(70, 40, 26), (98, 58, 36), (126, 78, 46), (152, 98, 58), (178, 124, 76)]
SLATE = [(52, 54, 66), (72, 74, 88), (94, 98, 112), (118, 122, 136), (146, 150, 160)]
STONE = [(62, 60, 66), (88, 86, 90), (114, 110, 112), (142, 138, 134)]
MOSS = [(64, 100, 48), (90, 132, 58), (122, 162, 72)]
LIT = [(196, 124, 52), (240, 182, 86), (255, 226, 140)]
METAL = [(50, 58, 72), (72, 82, 98), (96, 108, 124), (126, 138, 152), (164, 176, 188)]
CREAM = [(120, 108, 90), (168, 156, 132), (206, 196, 170), (232, 224, 202)]

def planks(d, x0, y0, x1, y1, pal=WOOD, step=4):
    rect(d, x0, y0, x1, y1, pal[2])
    for y in range(y0, y1 + 1, step):
        d.line([(x0, y), (x1, y)], fill=pal[1])
        d.line([(x0, y + 1), (x1, y + 1)], fill=pal[3])
    rect(d, x1 - 2, y0, x1, y1, pal[1])  # east side in shade

def shingles(d, pts, x0, y0, x1, y1, pal=SLATE, seed=0):
    rnd = random.Random(seed)
    poly(d, pts, pal[2])
    for i, y in enumerate(range(y0 + 3, y1, 5)):
        d.line([(x0, y), (x1, y)], fill=pal[1])
        off = (i % 2) * 4
        for x in range(x0 + off, x1, 8):
            d.line([(x, y - 4), (x, y)], fill=pal[1])
            d.point((x + 1, y - 3), fill=pal[3])

def clip_to(img, mask_pts):
    m = Image.new('L', img.size, 0)
    ImageDraw.Draw(m).polygon([tuple(p) for p in mask_pts], fill=255)
    out = new(*img.size); out.paste(img, (0, 0), m)
    return out

def window(d, x, y, w=10, h=10):
    rect(d, x - 1, y - 1, x + w, y + h, WOOD[0])
    rect(d, x, y, x + w - 1, y + h - 1, LIT[1])
    rect(d, x, y, x + w // 2 - 1, y + h // 2 - 1, LIT[2])
    d.line([(x + w // 2, y), (x + w // 2, y + h - 1)], fill=WOOD[1])
    d.line([(x, y + h // 2), (x + w - 1, y + h // 2)], fill=WOOD[1])
    rect(d, x - 2, y + h, x + w + 1, y + h + 1, WOOD[3])  # sill

def door(d, x, y_bottom, w=12, h=20, col=WOOD):
    rect(d, x - 2, y_bottom - h - 2, x + w + 1, y_bottom, col[0])
    rect(d, x, y_bottom - h, x + w - 1, y_bottom, col[1])
    for xx in range(x + 3, x + w - 1, 4):
        d.line([(xx, y_bottom - h), (xx, y_bottom)], fill=col[0])
    d.point((x + w - 3, y_bottom - h // 2), fill=LIT[2])
    rect(d, x - 3, y_bottom + 1, x + w + 2, y_bottom + 3, STONE[2])  # step, flush to wall

def moss_patches(d, x0, y0, x1, y1, n, seed):
    rnd = random.Random(seed)
    for _ in range(n):
        x = rnd.randint(x0, max(x0, x1 - 6)); y = rnd.randint(y0, max(y0, y1 - 3))
        w = rnd.randint(4, 10)
        poly(d, [(x + 2, y), (x + w - 2, y), (x + w, y + 2), (x, y + 2)], MOSS[1])
        d.line([(x + 2, y), (x + w - 3, y)], fill=MOSS[2])

def cabin(fw, fh, seed=0, chimney='right', porch=False, big_chimney=False, boulder=False):
    W = fw * 24; wall_h = 30; roof_h = 34 + fh * 4
    H = wall_h + roof_h + 10
    im = new(W + 2, H + 2); d = ImageDraw.Draw(im)
    gy = H  # ground line
    x0, x1 = 6, W - 6
    if boulder:
        bx1 = 30
        poly(d, [(2, gy), (2, gy - 40), (12, gy - 52), (bx1, gy - 54), (bx1 + 10, gy - 44), (bx1 + 10, gy)], STONE[1])
        poly(d, [(2, gy - 40), (12, gy - 52), (bx1, gy - 54), (14, gy - 40)], STONE[3])
        poly(d, [(bx1, gy - 54), (bx1 + 10, gy - 44), (bx1 + 10, gy), (bx1 + 2, gy)], STONE[0])
        d.line([(8, gy - 30), (20, gy - 18)], fill=STONE[0])
        moss_patches(d, 4, gy - 54, bx1 + 6, gy - 46, 3, seed)
        x0 = bx1 + 4
    wy0 = gy - wall_h
    rect(d, x0, gy - 5, x1, gy, STONE[1]); d.line([(x0, gy - 5), (x1, gy - 5)], fill=STONE[3])
    planks(d, x0 + 1, wy0, x1 - 1, gy - 6)
    # corner posts
    rect(d, x0, wy0, x0 + 2, gy - 6, WOOD[0]); rect(d, x1 - 2, wy0, x1, gy - 6, WOOD[0])
    # roof: eave overhangs the wall by 4px, ridge set back (3/4 view)
    ry0 = wy0 - roof_h
    rp = [(x0 - 5, wy0 + 2), (x0 + 3, ry0), (x1 - 3, ry0), (x1 + 5, wy0 + 2)]
    rimg = new(*im.size); rd = ImageDraw.Draw(rimg)
    shingles(rd, rp, x0 - 6, ry0, x1 + 6, wy0 + 3, seed=seed)
    rimg = clip_to(rimg, rp)
    im.alpha_composite(rimg)
    d = ImageDraw.Draw(im)
    d.line([(x0 + 3, ry0), (x1 - 3, ry0)], fill=SLATE[4])  # ridge
    d.line([(x0 - 5, wy0 + 2), (x1 + 5, wy0 + 2)], fill=SLATE[0])  # eave shadow
    d.line([(x0 - 5, wy0 + 3), (x1 + 5, wy0 + 3)], fill=WOOD[0])
    poly(d, [(x1 - 3, ry0), (x1 + 5, wy0 + 2), (x1 - 4, wy0 + 2)], SLATE[1])  # east roof slope in shade
    # front gable over the door: 45-degree triangle with timber frame
    gx = (x0 + x1) // 2
    gw = min(22, (x1 - x0) // 3)
    poly(d, [(gx - gw, wy0 + 2), (gx, wy0 + 2 - gw), (gx + gw, wy0 + 2)], WOOD[3])
    d.line([(gx - gw, wy0 + 2), (gx, wy0 + 2 - gw)], fill=WOOD[0], width=2)
    d.line([(gx, wy0 + 2 - gw), (gx + gw, wy0 + 2)], fill=WOOD[0], width=2)
    d.line([(gx, wy0 + 2 - gw), (gx, wy0 + 2)], fill=WOOD[1])
    window(d, gx - 4, wy0 - gw // 2 - 2, 8, 6)
    moss_patches(d, x0 + 2, ry0 + 2, x1 - 2, wy0 - 4, 2 + fw, seed)
    # chimney
    if chimney:
        cx = x1 - 18 if chimney == 'right' else x0 + 8
        cw = 14 if big_chimney else 9
        ch = 22 if big_chimney else 14
        top = ry0 - ch + 10
        rect(d, cx, top, cx + cw, ry0 + 12, STONE[2])
        rect(d, cx + cw - 3, top, cx + cw, ry0 + 12, STONE[1])
        for yy in range(top + 3, ry0 + 12, 4):
            d.line([(cx, yy), (cx + cw, yy)], fill=STONE[1])
        rect(d, cx - 1, top - 2, cx + cw + 1, top, STONE[3])
        if big_chimney:  # stone stack runs down the side wall too
            sx = x1 - 14
            rect(d, sx, wy0 - 4, sx + 14, gy - 1, STONE[2]); rect(d, sx + 11, wy0 - 4, sx + 14, gy - 1, STONE[1])
            for yy in range(wy0, gy, 5):
                d.line([(sx, yy), (sx + 14, yy)], fill=STONE[1])
                d.line([(sx + 7 * ((yy // 5) % 2), yy), (sx + 7 * ((yy // 5) % 2), yy + 4)], fill=STONE[1])
    # door + windows (door flush in the wall)
    dw = 12
    door(d, gx - dw // 2, gy - 6, dw, 20)
    spare = (x1 - (14 if big_chimney else 0)) - x0
    for wx in (x0 + spare // 5, gx + gw // 2 + 6):
        if x0 + 4 < wx < (x1 - (16 if big_chimney else 4)) - 12 and abs(wx - gx) > 10:
            window(d, wx, wy0 + 8, 11, 10)
    if porch:
        py = gy - 4
        rect(d, x0 - 2, py - 2, x1 + 2, gy + 6, WOOD[3])
        for xx in range(x0, x1 + 2, 5):
            d.line([(xx, py - 2), (xx, gy + 6)], fill=WOOD[2])
        rect(d, x0 - 2, gy + 5, x1 + 2, gy + 7, WOOD[0])
        for px in (x0, x1 - 2):
            rect(d, px, wy0 + 4, px + 2, gy + 5, WOOD[1])
        rect(d, x0 - 3, wy0 + 2, x1 + 3, wy0 + 5, WOOD[1])
        # railing
        for xx in range(x0 + 4, x1 - 2, 4):
            if abs(xx - gx) > dw:
                d.line([(xx, gy - 4), (xx, gy + 4)], fill=WOOD[1])
        d.line([(x0, gy - 5), (gx - dw, gy - 5)], fill=WOOD[3]); d.line([(gx + dw, gy - 5), (x1, gy - 5)], fill=WOOD[3])
        # planter boxes
        rect(d, x0 + 3, gy - 2, x0 + 13, gy + 3, WOOD[1]); rect(d, x0 + 3, gy - 6, x0 + 13, gy - 3, MOSS[1])
        d.point([(x0 + 5, gy - 6), (x0 + 9, gy - 7), (x0 + 12, gy - 6)], fill=(220, 80, 90))
    return grade(reshade(outline(im)))

def hull_house(fw, fh, seed=0):
    """A ship's hull section laid on its side (octagonal profile, no curves) with a wooden porch."""
    W = fw * 24; H = 86
    im = new(W + 2, H + 2); d = ImageDraw.Draw(im)
    gy = H; x0, x1 = 8, W - 8
    hy0, hy1 = gy - 58, gy - 8
    c = 12
    body = [(x0 + c, hy0), (x1 - c, hy0), (x1, hy0 + c), (x1, hy1 - c), (x1 - c, hy1), (x0 + c, hy1), (x0, hy1 - c), (x0, hy0 + c)]
    poly(d, body, METAL[2])
    # bands: lit top, shaded lower third
    poly(d, [(x0 + c, hy0), (x1 - c, hy0), (x1 - 4, hy0 + 8), (x0 + 4, hy0 + 8)], METAL[3])
    d.line([(x0 + c, hy0 + 1), (x1 - c, hy0 + 1)], fill=METAL[4])
    poly(d, [(x0, hy1 - c), (x1, hy1 - c), (x1 - c, hy1), (x0 + c, hy1)], METAL[1])
    for xx in range(x0 + 16, x1 - 8, 22):  # ribs
        d.line([(xx, hy0), (xx, hy1)], fill=METAL[1]); d.line([(xx + 1, hy0), (xx + 1, hy1)], fill=METAL[3])
        for yy in range(hy0 + 4, hy1 - 2, 6):
            d.point((xx - 2, yy), fill=METAL[4])
    # end caps (45-degree chamfers)
    poly(d, [(x1 - c, hy0), (x1, hy0 + c), (x1, hy1 - c), (x1 - c, hy1), (x1 - c - 4, hy1), (x1 - c - 4, hy0)], METAL[1])
    # moss on top
    for xx in range(x0 + c, x1 - c, 7):
        d.line([(xx, hy0 - 1), (xx + 4, hy0 - 1)], fill=MOSS[1]); d.point((xx + 2, hy0), fill=MOSS[0])
    # chimney pipe
    rect(d, x0 + 20, hy0 - 12, x0 + 25, hy0, METAL[1]); rect(d, x0 + 19, hy0 - 14, x0 + 26, hy0 - 12, METAL[3])
    # square windows in the hull
    for xx in range(x0 + 26, x1 - 30, 22):
        window(d, xx, hy0 + 18, 10, 9)
    # porch with lean-to roof
    px0, px1 = (x0 + x1) // 2 - 26, (x0 + x1) // 2 + 26
    rect(d, px0, gy - 10, px1, gy, WOOD[3])
    for xx in range(px0, px1, 5):
        d.line([(xx, gy - 10), (xx, gy)], fill=WOOD[2])
    rect(d, px0 - 2, gy - 40, px1 + 2, gy - 34, WOOD[1]); d.line([(px0 - 2, gy - 40), (px1 + 2, gy - 40)], fill=WOOD[4])
    moss_patches(d, px0, gy - 42, px1, gy - 40, 3, seed)
    for xx in (px0, px1 - 2):
        rect(d, xx, gy - 34, xx + 2, gy - 9, WOOD[1])
    door(d, (px0 + px1) // 2 - 6, gy - 10, 12, 20, METAL)
    rect(d, px0 - 1, gy - 1, px1 + 1, gy + 1, WOOD[0])
    return grade(reshade(outline(im)))

def bow_house(fw, fh, seed=0):
    """Ship's bow (cream, angular nose) grown into a small cabin."""
    W = fw * 24 + 12; H = 84
    im = new(W + 2, H + 2); d = ImageDraw.Draw(im)
    gy = H
    # bow, nose pointing west
    bx1 = W // 2 + 8
    bow = [(2, gy - 30), (14, gy - 56), (bx1, gy - 64), (bx1, gy - 2), (16, gy - 2), (2, gy - 16)]
    poly(d, bow, CREAM[2])
    poly(d, [(14, gy - 56), (bx1, gy - 64), (bx1, gy - 52), (16, gy - 46)], CREAM[3])
    poly(d, [(2, gy - 16), (16, gy - 2), (bx1, gy - 2), (bx1, gy - 12), (14, gy - 14)], CREAM[1])
    # cockpit glass strip (straight segments)
    poly(d, [(10, gy - 40), (18, gy - 48), (bx1 - 4, gy - 52), (bx1 - 4, gy - 42), (18, gy - 38)], (40, 54, 78))
    for xx in range(20, bx1 - 4, 8):
        d.line([(xx, gy - 51 + (xx - 20) // 12), (xx, gy - 39)], fill=CREAM[2])
    d.line([(18, gy - 47), (bx1 - 6, gy - 51)], fill=(110, 150, 190))
    # rust streaks + panel lines
    rnd = random.Random(seed)
    for _ in range(9):
        x = rnd.randint(16, bx1 - 4); y = rnd.randint(gy - 34, gy - 8)
        d.line([(x, y), (x, y + rnd.randint(2, 5))], fill=(160, 96, 60))
    d.line([(24, gy - 30), (bx1, gy - 30)], fill=CREAM[1])
    rect(d, 30, gy - 24, 40, gy - 18, CREAM[0])  # vent
    for yy in range(gy - 23, gy - 18, 2):
        d.line([(31, yy), (39, yy)], fill=(70, 64, 56))
    # cabin to the east
    cab = cabin(max(2, fw - 2), fh, seed=seed + 3, chimney='right')
    im.alpha_composite(cab, (W - cab.width, H - cab.height + 2))
    return grade(reshade(outline(im)))

def saw_shed(fw, fh, seed=0):
    W = fw * 24; H = 80
    im = new(W + 2, H + 2); d = ImageDraw.Draw(im)
    gy = H; x0, x1 = 6, W - 6
    rect(d, x0, gy - 8, x1, gy, (120, 96, 70))  # packed floor
    stack = log_stack()
    im.alpha_composite(stack, (x0 + 6, gy - 30))
    im.alpha_composite(stack, (x1 - 40, gy - 30))
    d = ImageDraw.Draw(im)
    # sawhorse with a log
    rect(d, W // 2 - 14, gy - 20, W // 2 + 14, gy - 16, WOOD[2])
    for xx in (W // 2 - 12, W // 2 + 10):
        d.line([(xx, gy - 16), (xx - 3, gy - 6)], fill=WOOD[0], width=2); d.line([(xx + 2, gy - 16), (xx + 5, gy - 6)], fill=WOOD[0], width=2)
    lg = log(34, seed=seed, moss=False)
    im.alpha_composite(lg, (W // 2 - 18, gy - 32))
    d = ImageDraw.Draw(im)
    # posts + open roof
    for px in (x0, x1 - 4, (x0 + x1) // 2 - 2):
        rect(d, px, gy - 52, px + 4, gy - 1, WOOD[1]); rect(d, px, gy - 52, px + 1, gy - 1, WOOD[3])
    rp = [(x0 - 6, gy - 46), (x0 + 2, gy - 72), (x1 - 2, gy - 72), (x1 + 6, gy - 46)]
    rimg = new(*im.size); rd = ImageDraw.Draw(rimg)
    shingles(rd, rp, x0 - 6, gy - 72, x1 + 6, gy - 46, seed=seed)
    im.alpha_composite(clip_to(rimg, rp)); d = ImageDraw.Draw(im)
    d.line([(x0 - 6, gy - 45), (x1 + 6, gy - 45)], fill=WOOD[0], width=2)
    d.line([(x0 + 2, gy - 72), (x1 - 2, gy - 72)], fill=SLATE[4])
    moss_patches(d, x0, gy - 70, x1, gy - 50, 5, seed)
    return grade(reshade(outline(im)))

def stall(fw, fh, seed=0, bar=False):
    W = fw * 24 + 8; H = 70
    im = new(W + 2, H + 2); d = ImageDraw.Draw(im)
    gy = H; x0, x1 = 4, W - 4
    # back shelves with goods
    rect(d, x0 + 4, gy - 44, x1 - 4, gy - 18, WOOD[1])
    for yy in (gy - 36, gy - 26):
        d.line([(x0 + 4, yy), (x1 - 4, yy)], fill=WOOD[3])
    rnd = random.Random(seed)
    for yy in (gy - 42, gy - 32):
        for xx in range(x0 + 6, x1 - 8, 5):
            col = rnd.choice([(80, 150, 170), (200, 120, 60), (120, 170, 80), (220, 200, 120), (150, 90, 140)])
            rect(d, xx, yy, xx + 2, yy + 5, col); d.point((xx, yy), fill=(240, 240, 230))
    # counter
    rect(d, x0, gy - 18, x1, gy - 1, WOOD[2])
    for xx in range(x0, x1, 5):
        d.line([(xx, gy - 16), (xx, gy - 1)], fill=WOOD[1])
    rect(d, x0 - 1, gy - 20, x1 + 1, gy - 17, WOOD[4])
    # posts
    for px in (x0, x1 - 3):
        rect(d, px, gy - 56, px + 3, gy - 1, WOOD[1])
    # awning: straight stripes
    aw = [(x0 - 5, gy - 50), (x0, gy - 64), (x1, gy - 64), (x1 + 5, gy - 50)]
    stripe = [(196, 74, 66), (232, 216, 186)] if not bar else [(60, 110, 120), (226, 210, 170)]
    aimg = new(*im.size); ad = ImageDraw.Draw(aimg)
    for i, xx in enumerate(range(x0 - 6, x1 + 6, 6)):
        rect(ad, xx, gy - 64, xx + 5, gy - 50, stripe[i % 2])
    im.alpha_composite(clip_to(aimg, aw)); d = ImageDraw.Draw(im)
    for xx in range(x0 - 5, x1 + 5, 6):  # scalloped (zig-zag) hem
        poly(d, [(xx, gy - 50), (xx + 6, gy - 50), (xx + 3, gy - 47)], stripe[((xx - x0 + 5) // 6) % 2])
    d.line([(x0, gy - 64), (x1, gy - 64)], fill=(255, 245, 225))
    if bar:
        for sx in range(x0 + 4, x1 - 4, 12):
            rect(d, sx, gy + 2, sx + 6, gy + 4, WOOD[3]); rect(d, sx + 2, gy + 4, sx + 4, gy + 9, WOOD[0])
        rect(d, x1 - 12, gy - 28, x1 - 6, gy - 19, (150, 170, 180))  # keg
        lamp = (x0 + 8, gy - 58)
        rect(d, lamp[0], lamp[1], lamp[0] + 3, lamp[1] + 4, LIT[2])
    return grade(reshade(outline(im)))

def fire_pit(fw, fh, seed=0):
    W = fw * 24; H = fh * 24 + 12
    im = new(W + 2, H + 2); d = ImageDraw.Draw(im)
    cx, cy = W // 2, H // 2 + 6
    # benches (logs) on three sides
    lb = log(44, seed=seed)
    im.alpha_composite(lb, (cx - 24, cy - 30))
    im.alpha_composite(lb, (cx - 24, cy + 14))
    d = ImageDraw.Draw(im)
    for sx in (cx - 46, cx + 34):
        rect(d, sx, cy - 10, sx + 10, cy + 12, WOOD[2]); rect(d, sx, cy - 10, sx + 10, cy - 8, WOOD[4]); rect(d, sx + 8, cy - 10, sx + 10, cy + 12, WOOD[1])
    # square stone ring with 45-degree corners
    c = 5
    ring = [(cx - 14 + c, cy - 10), (cx + 14 - c, cy - 10), (cx + 14, cy - 10 + c), (cx + 14, cy + 8 - c), (cx + 14 - c, cy + 8), (cx - 14 + c, cy + 8), (cx - 14, cy + 8 - c), (cx - 14, cy - 10 + c)]
    poly(d, ring, STONE[2])
    inner = [(x + (1 if x < cx else -1) * 0, y) for x, y in ring]
    poly(d, [(cx - 8, cy - 5), (cx + 8, cy - 5), (cx + 8, cy + 3), (cx - 8, cy + 3)], (40, 30, 26))
    for i, (x, y) in enumerate(ring):
        d.point((x, y), fill=STONE[3])
    # flames: stacked triangles
    for fx, fh_, col in ((cx - 4, 14, (220, 90, 40)), (cx + 3, 11, (220, 90, 40)), (cx - 1, 10, (250, 180, 60)), (cx + 1, 6, (255, 240, 170))):
        poly(d, [(fx - 3, cy + 2), (fx, cy + 2 - fh_), (fx + 3, cy + 2)], col)
    return grade(reshade(outline(im)))

def landing_pad(fw, fh):
    """Ground-level shuttle apron, drawn under everything (octagon, 45-degree corners)."""
    W, H = fw * 24, fh * 24
    im = new(W, H); d = ImageDraw.Draw(im)
    c = 18
    oct_ = [(c, 0), (W - c, 0), (W, c), (W, H - c), (W - c, H), (c, H), (0, H - c), (0, c)]
    poly(d, oct_, (92, 94, 100))
    poly(d, [(c + 4, 4), (W - c - 4, 4), (W - 4, c + 4), (W - 4, H - c - 4), (W - c - 4, H - 4), (c + 4, H - 4), (4, H - c - 4), (4, c + 4)], (112, 114, 118))
    for y in range(10, H - 6, 12):
        d.line([(8, y), (W - 8, y)], fill=(100, 102, 108))
    for x in range(12, W - 6, 16):
        d.line([(x, 6), (x, H - 6)], fill=(100, 102, 108))
    # yellow landing square + chevrons
    cx, cy = W // 2, H // 2
    s = min(W, H) // 3
    d.rectangle([cx - s, cy - s, cx + s, cy + s], outline=(224, 184, 64), width=3)
    for k in (-1, 1):
        d.line([(cx - 10, cy + k * (s - 10)), (cx, cy + k * (s - 18)), (cx + 10, cy + k * (s - 10))], fill=(224, 184, 64), width=3)
    poly(d, [(cx - 6, cy - 6), (cx + 6, cy - 6), (cx + 6, cy + 6), (cx - 6, cy + 6)], (200, 70, 50))
    # oil stains
    for (x, y) in ((cx - 30, cy + 14), (cx + 24, cy - 20)):
        poly(d, [(x, y), (x + 8, y), (x + 10, y + 3), (x + 2, y + 5)], (84, 84, 90))
    return grade(im)

def pad_lamp():
    im = new(10, 24); d = ImageDraw.Draw(im)
    rect(d, 4, 6, 5, 22, METAL[1]); rect(d, 2, 21, 7, 23, METAL[2])
    rect(d, 2, 1, 7, 6, (255, 220, 120)); rect(d, 2, 1, 4, 3, (255, 248, 210))
    return grade(reshade(outline(im)))

def mast():
    """Old Collective distress beacon: lattice mast, straight members only."""
    W, H = 40, 150
    im = new(W, H); d = ImageDraw.Draw(im)
    cx = W // 2
    rect(d, cx - 12, H - 10, cx + 12, H - 1, STONE[2]); rect(d, cx - 12, H - 10, cx + 12, H - 8, STONE[3])
    lx0, lx1 = cx - 8, cx + 8
    for (a, b) in (((lx0, H - 10), (cx - 3, 18)), ((lx1, H - 10), (cx + 3, 18))):
        d.line([a, b], fill=METAL[2], width=2)
    y = H - 10; k = 0
    while y > 24:
        t = (H - 10 - y) / (H - 28)
        hw = int(8 - 5 * t)
        y2 = y - 12; hw2 = int(8 - 5 * (H - 10 - y2) / (H - 28))
        d.line([(cx - hw, y), (cx + hw2, y2)] if k % 2 else [(cx + hw, y), (cx - hw2, y2)], fill=METAL[1])
        d.line([(cx - hw, y), (cx + hw, y)], fill=METAL[3])
        y = y2; k += 1
    # antenna panel (angled, not a dish)
    poly(d, [(cx + 3, 30), (cx + 16, 24), (cx + 16, 40), (cx + 3, 42)], METAL[3])
    poly(d, [(cx + 10, 27), (cx + 16, 24), (cx + 16, 40), (cx + 10, 41)], METAL[1])
    rect(d, cx - 1, 6, cx + 1, 20, METAL[3])
    rect(d, cx - 3, 2, cx + 3, 7, (230, 60, 50)); d.point((cx - 2, 3), fill=(255, 200, 190))
    # collective banner
    poly(d, [(cx - 3, 50), (cx - 16, 52), (cx - 16, 66), (cx - 3, 64)], (70, 120, 110))
    d.line([(cx - 13, 56), (cx - 6, 60)], fill=(220, 210, 170))
    return grade(reshade(outline(im)))

def warden_crystal(seed=0):
    W, H = 56, 84
    im = new(W, H); d = ImageDraw.Draw(im)
    cx = W // 2
    # stepped pedestal
    for i, (hw, y0, y1) in enumerate(((24, H - 10, H - 1), (18, H - 18, H - 10), (12, H - 24, H - 18))):
        rect(d, cx - hw, y0, cx + hw, y1, STONE[2]); rect(d, cx - hw, y0, cx + hw, y0 + 1, STONE[3]); rect(d, cx + hw - 3, y0, cx + hw, y1, STONE[1])
    for x in range(cx - 22, cx + 22, 7):
        d.point((x, H - 5), fill=(150, 110, 220))  # runes
    cr = crystal(54, seed=seed)
    im.alpha_composite(cr, (cx - cr.width // 2, H - 24 - cr.height + 2))
    return grade(reshade(outline(im)))
