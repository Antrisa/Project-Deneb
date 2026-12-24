"""Turn a square painted picture (ChatGPT, 1024 x 1024) into one 256 x 256 dialogue portrait frame.

    python3 tools/dev/portrait_from_picture.py picture.png frame.png [--detail 128] [--tolerance 40]
    python3 tools/dev/portrait_from_picture.py --strip neutral.png happy.png sad.png surprised.png love.png angry.png shocked.png -o art/portrait_ana.png

A picture painted in clean 8 px blocks is read on a 128 x 128 grid, one color a block, and saved with every pixel
doubled. Anything finer keeps its detail at 256 x 256 (Z, 24 Dec: "if it needs to be more than 128 then so be it").
--detail picks one by hand. The colors are kept as painted: cutting them to a small palette is what made earlier
portraits flat. A transparent background is used as it is. A plain one is cleared from the edges inwards.
"""
import argparse
from collections import deque

import numpy as np
from PIL import Image

FRAME = 256
MOODS = 7


def offsets(a, cell):
    """Where the painted blocks start (they can sit a few pixels in), and how much sharper the color jumps are there."""
    found = []
    for axis in (0, 1):
        jumps = np.abs(np.diff(a.astype(np.int16), axis=axis)).sum(axis=(1 - axis, 2))
        by_phase = np.array([jumps[k::cell].mean() for k in range(cell)])
        at = (int(by_phase.argmax()) + 1) % cell
        found.append((at - cell if at > cell // 2 else at, by_phase.max() / (np.median(by_phase) + 1e-6)))
    return found


def read_grid(picture, detail=0):
    """One RGBA color for each cell of the grid: the median of the cell, clear of its soft edges."""
    if picture.width != picture.height:
        raise SystemExit("The picture must be square, one face at a time: it is %d x %d" % picture.size)
    if picture.width != 1024:
        picture = picture.resize((1024, 1024), Image.LANCZOS)
    a = np.asarray(picture.convert("RGBA"))
    (dy, clear_y), (dx, clear_x) = offsets(a, 8)
    if not detail:
        detail = 128 if min(clear_y, clear_x) > 4 else 256
    cell = 1024 // detail
    if detail == 256:
        dy = dx = 0
    a = np.pad(a, ((8, 8), (8, 8), (0, 0)), mode="edge")[8 + dy:1032 + dy, 8 + dx:1032 + dx]
    rim = cell // 4
    cells = a.reshape(detail, cell, detail, cell, 4).transpose(0, 2, 1, 3, 4)[:, :, rim:cell - rim, rim:cell - rim]
    return np.median(cells.reshape(detail, detail, -1, 4), axis=2).astype(np.uint8)


def clear_background(grid, tolerance):
    """Use the picture's own transparency, or flood in from the top and sides over the plain background."""
    n = len(grid)
    if (grid[..., 3] < 128).mean() > 0.05:
        empty = grid[..., 3] < 128
    else:
        rgb = grid[..., :3].astype(np.int16)
        back = np.median(np.concatenate([rgb[0], rgb[: n // 2, 0], rgb[: n // 2, -1]]), axis=0)
        near = np.sqrt(((rgb - back) ** 2).sum(axis=2)) <= tolerance
        empty = np.zeros((n, n), bool)
        todo = deque([(0, x) for x in range(n)] + [(y, x) for y in range(n) for x in (0, n - 1)])
        while todo:
            y, x = todo.popleft()
            if 0 <= y < n and 0 <= x < n and near[y, x] and not empty[y, x]:
                empty[y, x] = True
                todo.extend(((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)))
    # keep the one big shape; specks left in the background go
    solid, best = ~empty, []
    for y0, x0 in zip(*np.nonzero(~empty)):
        if not solid[y0, x0]:
            continue
        part, todo = [], [(y0, x0)]
        solid[y0, x0] = False
        while todo:
            y, x = todo.pop()
            part.append((y, x))
            for v, u in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                if 0 <= v < n and 0 <= u < n and solid[v, u]:
                    solid[v, u] = False
                    todo.append((v, u))
        best = max(best, part, key=len)
    if not best:
        raise SystemExit("Nothing left after clearing the background: try a smaller --tolerance")
    out = np.zeros((n, n, 4), np.uint8)
    for y, x in best:
        out[y, x, :3] = grid[y, x, :3]
        out[y, x, 3] = 255
    return out


def frame(path, tolerance=40, detail=0):
    small = clear_background(read_grid(Image.open(path), detail), tolerance)
    k = FRAME // len(small)
    return Image.fromarray(small.repeat(k, axis=0).repeat(k, axis=1), "RGBA")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("pictures", nargs="+")
    ap.add_argument("-o", "--out")
    ap.add_argument("--strip", action="store_true", help="seven pictures, in dialogue order, into one strip")
    ap.add_argument("--detail", type=int, choices=(128, 256), default=0)
    ap.add_argument("--tolerance", type=float, default=40)
    args = ap.parse_args()
    if args.strip:
        if len(args.pictures) != MOODS or not args.out:
            ap.error("--strip needs seven pictures and -o")
        strip = Image.new("RGBA", (FRAME * MOODS, FRAME))
        for i, path in enumerate(args.pictures):
            strip.paste(frame(path, args.tolerance, args.detail), (i * FRAME, 0))
        strip.save(args.out)
    else:
        if len(args.pictures) + bool(args.out) != 2:
            ap.error("give one picture and one output")
        frame(args.pictures[0], args.tolerance, args.detail).save(args.out or args.pictures[1])


if __name__ == "__main__":
    main()
