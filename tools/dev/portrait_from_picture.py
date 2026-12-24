"""Turn a square painted picture (ChatGPT, 1024 x 1024) into one 256 x 256 dialogue portrait frame.

    python3 tools/dev/portrait_from_picture.py picture.png frame.png [--tolerance 40]
    python3 tools/dev/portrait_from_picture.py --strip neutral.png happy.png sad.png surprised.png love.png angry.png shocked.png -o art/portrait_ana.png

The picture is read on a 128 x 128 grid, one color a cell, and saved with every pixel doubled, the size the game's
portraits use. The colors are kept as painted: cutting them to a small palette is what made earlier portraits flat.
The background is cleared from the edges inwards, so ask for a plain one, in a color the character doesn't wear.
"""
import argparse
from collections import deque

import numpy as np
from PIL import Image

GRID = 128
MOODS = 7


def read_grid(picture):
    """One color for each of the 128 x 128 cells: the median of the cell's middle, clear of its soft edges."""
    if picture.width != picture.height:
        raise SystemExit("The picture must be square, one face at a time: it is %d x %d" % picture.size)
    cell = 8
    a = np.asarray(picture.convert("RGB").resize((GRID * cell, GRID * cell), Image.LANCZOS if
                   picture.width != GRID * cell else Image.NEAREST))
    # the painted blocks may start a few pixels in: find the offset where the color jumps are
    def offset(axis):
        jumps = np.abs(np.diff(a.astype(np.int16), axis=axis)).sum(axis=(1 - axis, 2))
        return (int(np.argmax([jumps[k::cell].mean() for k in range(cell)])) + 1) % cell
    dy, dx = offset(0), offset(1)
    dy, dx = dy - cell if dy > cell // 2 else dy, dx - cell if dx > cell // 2 else dx
    a = np.pad(a, ((cell, cell), (cell, cell), (0, 0)), mode="edge")
    a = a[cell + dy:cell + dy + GRID * cell, cell + dx:cell + dx + GRID * cell]
    cells = a.reshape(GRID, cell, GRID, cell, 3).transpose(0, 2, 1, 3, 4)[:, :, 2:6, 2:6]
    return np.median(cells.reshape(GRID, GRID, -1, 3), axis=2).astype(np.uint8)


def clear_background(grid, tolerance):
    """Flood in from the top and sides over colors close to the background's."""
    rgb = grid.astype(np.int16)
    border = np.concatenate([rgb[0], rgb[: GRID // 2, 0], rgb[: GRID // 2, -1]])
    back = np.median(border, axis=0)
    near = np.sqrt(((rgb - back) ** 2).sum(axis=2)) <= tolerance
    seen = np.zeros((GRID, GRID), bool)
    todo = deque([(0, x) for x in range(GRID)] + [(y, x) for y in range(GRID) for x in (0, GRID - 1)])
    while todo:
        y, x = todo.popleft()
        if 0 <= y < GRID and 0 <= x < GRID and near[y, x] and not seen[y, x]:
            seen[y, x] = True
            todo.extend(((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)))
    # keep the one big shape; specks and paper edges left in the background go
    solid, best = ~seen, []
    for y0, x0 in zip(*np.nonzero(~seen)):
        if not solid[y0, x0]:
            continue
        part, todo = [], [(y0, x0)]
        solid[y0, x0] = False
        while todo:
            y, x = todo.pop()
            part.append((y, x))
            for v, u in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                if 0 <= v < GRID and 0 <= u < GRID and solid[v, u]:
                    solid[v, u] = False
                    todo.append((v, u))
        best = max(best, part, key=len)
    seen[:] = True
    for y, x in best:
        seen[y, x] = False
    return np.dstack([np.where(seen[..., None], 0, grid), np.where(seen, 0, 255)]).astype(np.uint8)


def frame(path, tolerance):
    small = clear_background(read_grid(Image.open(path)), tolerance)
    return Image.fromarray(small.repeat(2, axis=0).repeat(2, axis=1), "RGBA")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("pictures", nargs="+")
    ap.add_argument("-o", "--out")
    ap.add_argument("--strip", action="store_true", help="seven pictures, in dialogue order, into one strip")
    ap.add_argument("--tolerance", type=float, default=40)
    args = ap.parse_args()
    if args.strip:
        if len(args.pictures) != MOODS or not args.out:
            ap.error("--strip needs seven pictures and -o")
        strip = Image.new("RGBA", (GRID * 2 * MOODS, GRID * 2))
        for i, path in enumerate(args.pictures):
            strip.paste(frame(path, args.tolerance), (i * GRID * 2, 0))
        strip.save(args.out)
    else:
        if len(args.pictures) + bool(args.out) != 2:
            ap.error("give one picture and one output")
        frame(args.pictures[0], args.tolerance).save(args.out or args.pictures[1])


if __name__ == "__main__":
    main()
