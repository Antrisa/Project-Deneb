"""New hair for Corvin and Ilvessa (30 Nov 2026), so they don't read as Quill and Evarra with new colours.

    (called by villager_art.py)

Zachary: "i think ilvessa and corwin needs different hairstyles to not get confused with other NPCs".
From his portraits:
    Corvin    dark burgundy hair swept up and back off his forehead, short at the sides
    Ilvessa   cream hair drawn close to her head and pinned up in a bun on top, her pointed ears showing
The new hair is hand-placed pixel by pixel (the templates below), lit from the top left like the rest of the cast and
outlined in the sheet's own outline colour. The face (eyes, mouth, cheeks) stays the artist's.

Template characters: '.' keep the sheet, '_' clear, '0' outline, '1'-'5' hair (dark -> light), 'a'-'e' skin
(dark -> light). Each template starts at a row of the standing frame; walking frames that bob are matched by their
top row. The right-facing view is the left one mirrored.
"""
import numpy as np

FW, FH = 24, 48

# '.' keep base, '_' clear, '0' outline, 1-5 hair (dark->light), a-e skin (dark->light)
ILV = {
'down': (1, [
"..........0000..........",
".........045530.........",
".........044320.........",
"........00111100........",
"......004554432100......",
".....04554443322100.....",
"....0455443332221100....",
"....0454433322221110....",
"...045443322222211110...",
"...044433222111111110...",
"...0333221dddddd11110...",
"__0__0221.........1220__",
"_0e0_0............._0e0_",
"_0de0_0...........0_0ed0",
"__0dc00...........00cd0_",
"___0bc0...........0cb0__",
"____00.............00___",
"_____0.............0____",
"______0...........0_____",
"______0...........0_____",
"___________.........____",
]),
'up': (1, [
"..........0000..........",
".........045530.........",
".........044320.........",
"........00111100........",
"......004554432100......",
".....04554443322100.....",
"....0455443332221100....",
"....0454433322221110....",
"...045443322222211110...",
"...044433222211111110...",
"...034432222211111110...",
"__0_03322222111111100_0_",
"_0e0_0332221111111110e0_",
"_0de00233322211111100ed0",
"__0dc0022233221111100cd0",
"___0bc00222222111100cb0_",
"____00_0011111111000_0__",
"________000000000_______",
"________0abbbbba0_______",
"________0abbbbba0_______",
"________0aabbbaa0_______",
]),
'left': (1, [
"...............0000.....",
"..............045530....",
"..............034420....",
".............00322300...",
"........0045544322100...",
"......005544433322100...",
".....05544333222211100..",
"....0554433222211111100.",
"....0d44332222111111110.",
"...0dd2433222111111110..",
"...0ddd1332221111111100.",
"...........01221111110..",
"...........0e0111111100.",
"..........0de0d0111100..",
"..........0dcc0_000000..",
"..........0bcb0_________",
"...........000__________",
"..............__________",
"..............__________",
"..............__________",
"..............__________",
]),
}

COR = {
# slicked up and back off the forehead, combed into lines, tied at the nape in a short tail
'down': (3, [
"..........0000..........",
"........00433400........",
"......0043443443100.....",
".....034434434432100....",
"....03443443443322110...",
"....03443443443322110...",
"....03432bccccb232110...",
"....021bccddddcb12110...",
"..0221bccdddccb11110....",
]),
'up': (3, [
"..........0000..........",
"........00434300........",
"......0043434343100.....",
".....034343434332110....",
"....03434343433221110...",
"...034343434322211110...",
"...034343433222111110...",
"...033333322222111110...",
"...033222221111111110...",
"....0322221111111110....",
"....0022221111111100....",
"......00221111100.......",
"..........0440..........",
"..........0430..........",
"..........0320..........",
"...........00...........",
]),
'left': (3, [
"........0000............",
"......00443300..........",
"....00434434433100......",
"...034434434433210......",
"...0443443443432110.....",
"...0434343432211100.....",
"...02bc3333222111100....",
"....0bcb12222111111100..",
"................0344310.",
".................034320.",
".................03420..",
".................0320...",
"..................00....",
]),
}


def _top(f):
    ys = np.nonzero(f[..., 3].any(axis=1))[0]
    return int(ys.min()) if len(ys) else 0


def _shift(f, ref):
    """How far this frame's face sits below the standing frame's: the shift (-2..2) that best lines up rows 12-22
    (the face and neck; hair bounces on its own as she walks, so the top row can't be trusted)."""
    best, best_d = 0, None
    r = ref[12:23].astype(int)
    for d in range(-2, 3):
        g = f[12 + d:23 + d].astype(int)
        diff = np.abs(g - r).sum()
        if best_d is None or diff < best_d:
            best, best_d = d, diff
    return best


def apply(a, tpls, hair, skin, outline, recolour=None, clear_old=None):
    """tpls: {'down'|'up'|'left': (first row, rows)}. recolour(rgb) -> ramp index or None: old hair left showing
    under the template is moved onto the new hair ramp. clear_old: a set of old hair colours to lift off (in the head
    rows) before the template goes down."""
    a = a.copy()
    stand = {col: a[0:FH, col * FW:(col + 1) * FW].copy() for col in range(4)}
    for row in range(a.shape[0] // FH):
        for col, view in ((0, 'down'), (1, 'up'), (2, 'left'), (3, 'left')):
            f = a[row * FH:(row + 1) * FH, col * FW:(col + 1) * FW]
            y0, rows = tpls[view]
            dy = _shift(f, stand[col])
            y_from, y_to = max(0, y0 + dy), min(FH, y0 + dy + len(rows))
            if clear_old is not None:
                for y in range(0, min(FH, y_to + 1)):
                    for x in range(FW):
                        if f[y, x, 3] and tuple(int(v) for v in f[y, x, :3]) in clear_old:
                            f[y, x] = 0
            if recolour is not None:
                for y in range(0, min(FH, y_to + 8)):
                    for x in range(FW):
                        if f[y, x, 3]:
                            k = recolour(tuple(int(v) for v in f[y, x, :3]))
                            if k is not None:
                                f[y, x, :3] = hair[k]
            for i, line in enumerate(rows):
                y = y0 + dy + i
                if not 0 <= y < FH:
                    continue
                for x0, ch in enumerate(line):
                    x = FW - 1 - x0 if col == 3 else x0
                    if ch == '.':
                        continue
                    if ch == '_':
                        f[y, x] = 0
                    elif ch == '0':
                        f[y, x, :3] = outline; f[y, x, 3] = 255
                    elif ch in '12345':
                        f[y, x, :3] = hair[int(ch) - 1]; f[y, x, 3] = 255
                    elif ch in 'abcde':
                        f[y, x, :3] = skin['abcde'.index(ch)]; f[y, x, 3] = 255
            # close any edge the lifting opened: opaque pixels next to empty ones in the head get the outline
            op = f[..., 3] > 0
            for y in range(max(0, y0 + dy - 1), min(FH, y0 + dy + len(rows) + 2)):
                for x in range(FW):
                    if op[y, x] and (x in (0, FW - 1) or not op[y, x - 1] or not op[y, x + 1] or
                                     (y > 0 and not op[y - 1, x]) or (y + 1 < FH and not op[y + 1, x])):
                        f[y, x, :3] = outline
    return a
