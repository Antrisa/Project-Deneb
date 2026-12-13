"""Work and carry poses. The primary hand and head are keyed in the
game's player_poses.gd, so moving the grip there moves the sleeve here.
"""
import re
from pathlib import Path
from ink import Cell
from sleeves import sleeve, torso, FLIGHT, COAT

POSES = (Path(__file__).resolve().parents[3] / "scripts/player_poses.gd").read_text(encoding="utf-8")
ROWS = [key.strip() for key in POSES.split("enum {", 1)[1].split("COUNT")[0].strip(" ,").split(",")]
WATER = [s.strip() for s in POSES.split("const WATER_ROWS := [", 1)[1].split("]")[0].split(",")]


def anchors(name):
    table = POSES.split("const " + name + " := [", 1)[1].split("\n]")[0]
    values = [tuple(map(int, v)) for v in re.findall(r"Vector2i\((-?\d+), (-?\d+)\)", table)]
    assert len(values) == (len(ROWS) - 5) * 3
    return {k: values[3 * i:3 * i + 3] for i, k in enumerate(ROWS[5:])}


PALM, HEAD = anchors("PALM"), anchors("HEAD")
# Elbow position on the main arm, then the support elbow and palm.
# South and north use opposite shoulders when winding back. In profile
# the closer arm swings past the chest and the far one stays behind it.
FRONT = {
    "GRIP": ((18, 30), (6, 30), (10, 29)),
    "LIFT": ((3, 20), (15, 26), (9, 22)),
    "STRIKE": ((19, 31), (7, 32), (10, 32)),
    "POUR": ((20, 29), (6, 30), (10, 29)),
    "WINDUP": ((4, 26), (16, 28), (12, 26)),
    "SWEEP": ((9, 30), (18, 27), (17, 30)),
    "FOLLOW": ((11, 31), (18, 27), (15, 29)),
    "REACH": ((18, 33), (6, 33), (9, 35)),
    "BRACE": ((19, 28), (6, 29), (10, 28)),
    "RECOIL": ((18, 29), (5, 28), (9, 27)),
    "RECOVER": ((18, 31), (5, 31), (8, 32)),
    "WATER_GATHER": ((19, 31), (6, 31), (10, 30)),
    "WATER_RAISE": ((19, 29), (5, 29), (10, 28)),
    "WATER_READY": ((20, 27), (5, 27), (10, 26)),
}
REAR = {
    "GRIP": ((18, 28), (5, 28), (10, 26)),
    "LIFT": ((19, 20), (4, 20), (10, 13)),
    "STRIKE": ((19, 27), (5, 27), (10, 24)),
    "POUR": ((3, 26), (17, 28), (11, 25)),
    "WINDUP": ((20, 25), (6, 28), (11, 25)),
    "SWEEP": ((17, 28), (5, 28), (7, 26)),
    "FOLLOW": ((13, 29), (6, 27), (7, 25)),
    "REACH": ((18, 31), (5, 31), (9, 32)),
    "BRACE": ((18, 27), (5, 27), (10, 24)),
    "RECOIL": ((19, 28), (4, 28), (10, 23)),
    "RECOVER": ((18, 29), (5, 29), (8, 28)),
    "WATER_GATHER": ((4, 29), (17, 28), (12, 27)),
    "WATER_RAISE": ((3, 27), (17, 27), (12, 26)),
    "WATER_READY": ((3, 25), (17, 27), (12, 25)),
}
SIDE = {
    "GRIP": ((12, 30), (17, 29), (18, 26)),
    "LIFT": ((7, 20), (15, 23), (9, 17)),
    "STRIKE": ((16, 31), (20, 28), (20, 32)),
    "POUR": ((16, 26), (18, 27), (20, 24)),
    "WINDUP": ((5, 23), (15, 26), (17, 24)),
    "SWEEP": ((13, 29), (16, 28), (17, 30)),
    "FOLLOW": ((16, 29), (18, 29), (18, 30)),
    "REACH": ((16, 32), (19, 30), (20, 32)),
    "BRACE": ((14, 29), (18, 29), (21, 27)),
    "RECOIL": ((11, 30), (16, 29), (19, 26)),
    "RECOVER": ((12, 31), (17, 31), (19, 30)),
    "WATER_GATHER": ((12, 30), (17, 29), (19, 27)),
    "WATER_RAISE": ((13, 27), (18, 27), (20, 24)),
    "WATER_READY": ((14, 25), (18, 25), (21, 22)),
}


def overhead(style, view, row):
    # An open arc around the face, leaving the eyes clear of the forearms.
    h = int(row in (1, 2))
    body = torso(style, view, h)
    if view == 2 and style in (FLIGHT, COAT):
        body.paint(8, 23 + h, ["0nmmkk0", "0kmnnmmk0", "..00jjkm0"])
    show = row == ROWS.index("SHOW_ITEM")
    high = 4 + h
    if view == 2:
        far = sleeve(style, (15, 24 + h), (16, 15 + h), (16, high), True)
        # Keep the grasp above the crown. The arm passes behind the face.
        far.box(12, 8 + h, 23, 21 + h, ".")
        far.paste(body)
        arm = sleeve(style, (10, 24 + h), (7, 15 + h), (10 if show else 8, high))
        far.paste(arm)
        return far, arm
    x = 8 if show else 6
    if view == 1 and show:
        x = 9
    arms = Cell()
    for left in (True, False):
        hand = (x if left else 23 - x, high)
        joint = (3 if left else 20, 14 + h)
        shoulder = (6 if left else 17, 25 + h)
        arms.paste(sleeve(style, shoulder, joint, hand, False, left))
    body.paste(arms)
    return body, arms if view == 0 else None


def action(style, view, row):
    d = min(2, view)
    key = ROWS[row]
    if row < 5 or key == "SHOW_ITEM":
        body, arm = overhead(style, d, row)
        return (body.flip(), arm.flip()) if view == 2 else (body, arm)
    dx, dy = HEAD[key][d]
    bend = max(-1, min(1, dy))
    torso_cell = torso(style, d, bend, (dx, 0))
    if d == 2 and style in (FLIGHT, COAT):
        torso_cell.paint(8 + dx, 23 + bend, ["0nmmkk0", "0kmnnmmk0", "..00jjkm0"])
    hand = PALM[key][d]
    elbow, other_joint, other_hand = (FRONT, REAR, SIDE)[d][key]
    if d == 2:
        near, other = 11 + dx, 14 + dx
    else:
        left = (d == 0 and key in ("LIFT", "WINDUP", "SWEEP", "FOLLOW")) or (d == 1 and key in WATER)
        near, other = (6, 17) if left else (17, 6)
        near += dx
        other += dx
    y = 25 + bend
    arm = sleeve(style, (near, y), elbow, hand, left=near < 10 and d != 2)
    assist = sleeve(style, (other, y), other_joint, other_hand, d != 0, other < 10)
    if d == 0:
        assist.paste(arm)
        arm = assist
        torso_cell.paste(arm)
        body = torso_cell
    elif d == 1:
        assist.paste(arm)
        assist.paste(torso_cell)
        body = assist
    else:
        if key == "LIFT":
            assist.box(0, 0, 23, 21, ".")
        assist.paste(torso_cell)
        assist.paste(arm)
        body = assist
    if view == 2:
        body, arm = body.flip(), arm.flip()
    return body, arm if d != 1 else None
