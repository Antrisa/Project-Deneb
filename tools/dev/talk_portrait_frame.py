"""The wooden frame and old paper behind a face in the talk box: datapad/art/talk_portrait_frame.png, 144 x 144.
The middle 128 x 128 is where the face goes, pixel for pixel. Run from the project root."""
import numpy as np
from PIL import Image

SIDE, EDGE = 144, 8
RINGS = ["#6d3524", "#a8581c", "#d98420", "#c8741d", "#a8581c", "#6d3524", "#ead09a", "#d3a062"]
PAPER, SPECK, SHADE, DEEP = "#dcb173", "#d5a768", "#d09c5e", "#c48c50"


def rgb(h):
    return [int(h[i:i + 2], 16) for i in (1, 3, 5)]


def main():
    rng = np.random.default_rng(128)
    a = np.zeros((SIDE, SIDE, 3), np.uint8)
    a[:] = rgb(PAPER)
    yy, xx = np.mgrid[0:SIDE, 0:SIDE]
    rim = np.minimum(np.minimum(xx, SIDE - 1 - xx), np.minimum(yy, SIDE - 1 - yy))
    # worn patches: blobs of a darker paper, dithered at their edges and heavier in the corners
    corner = np.minimum(np.minimum(np.hypot(xx - 8, yy - 8), np.hypot(xx - 135, yy - 8)),
                        np.minimum(np.hypot(xx - 8, yy - 135), np.hypot(xx - 135, yy - 135)))
    wear = np.clip(1 - corner / 44, 0, 1) + np.clip(1 - (rim - EDGE) / 7, 0, 1) * 0.55
    check = ((xx // 2 + yy // 2) % 2) * 0.22
    a[wear + check > 0.55] = rgb(SHADE)
    a[wear + check > 1.0] = rgb(DEEP)
    for _ in range(70):
        y, x = rng.integers(EDGE + 2, SIDE - EDGE - 3, 2)
        a[y:y + 1 + rng.integers(2), x:x + 2] = rgb(SPECK)
    for i, color in enumerate(RINGS):
        a[rim == i] = rgb(color)
    # light falls from the top left: the lower and right wood is a step darker
    low = (rim < 6) & ((yy > SIDE - 7) | (xx > SIDE - 7)) & (rim > 0)
    a[low] = (a[low] * 0.88).astype(np.uint8)
    # joints in the wood
    for k in (30, 82, 112):
        a[1:5, k] = rgb(RINGS[0])
        a[-5:-1, SIDE - k] = rgb(RINGS[0])
        a[SIDE - k, 1:5] = rgb(RINGS[0])
        a[k, -5:-1] = rgb(RINGS[0])
    Image.fromarray(a).save("datapad/art/talk_portrait_frame.png")


if __name__ == "__main__":
    main()
