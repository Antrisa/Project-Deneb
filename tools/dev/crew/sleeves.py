"""Upper body, cuffs and hands. Poses consist of shoulder, elbow and
palm keys, in native pixels. Only the closer arm crosses the watering can.
"""
from ink import Cell
from uniforms import (
    FRONTS, BACKS, SIDES, TEE, VEST, FLIGHT, COVERALL, SWEATER,
    HOODIE, COAT, ARMOUR, SHIRT, CIRCUIT,
)


def in_between(a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    size = max(abs(dx), abs(dy), 1)
    return [(a[0] + round(dx * t / size), a[1] + round(dy * t / size)) for t in range(size)]


def torso(style, view, drop, shift=(0, 0)):
    # The buckle stays over the belt while the shoulders follow the head.
    body = Cell()
    art = (FRONTS, BACKS, SIDES)[view][style]
    start = 8 if view == 2 else 6
    dx, lean = shift
    for y, pixels in enumerate(art):
        row = 22 + drop + y
        if y == 0:
            row += min(lean, 0)
        side = round(dx * max(0, 1 - y / 10))
        body.paint(start + side, row, [pixels])
    return body


def dab(arm, x, y, key, radius):
    arm.box(x - radius, y - radius + 1, x + radius, y + radius - 1, key)
    arm.box(x - radius + 1, y - radius, x + radius - 1, y + radius, key)


def sleeve_colours(style, t, far):
    if style == TEE and t > .2:
        return "ccb" if far else "ddc"
    if style == VEST:
        return "rrq" if far else "ssr"
    if style == SWEATER and (.13 <= t <= .26 or .58 <= t <= .71):
        return "444" if far else "554"
    if style == ARMOUR:
        if t < .31:
            return "rqq" if far else "srq"
        if t > .65:
            return "rqq" if far else "rsr"
    if style == COAT and .20 < t <= .54:
        return "kjj" if far else "mmk"
    if style == CIRCUIT and .26 <= t < .45:
        return "tt2" if far else "uut"
    if style == SHIRT and t >= .64:
        return "333" if far else "554"
    if t > .86:
        return "211" if far else "322"
    if far:
        return "321" if t < .4 else "221"
    return "432" if t < .4 else "332"


def sleeve(style, shoulder, elbow, hand, far=False, left=False):
    arm = Cell()
    route = in_between(shoulder, elbow) + in_between(elbow, hand) + [hand]
    # One dark silhouette. The forward cuff shades the previous pixel where
    # an arm doubles back on itself (bracing, carrying and pouring).
    for x, y in route[:-1]:
        dab(arm, x, y, "0", 2)
    count = max(2, len(route) - 2)
    for i, (x, y) in enumerate(route[:-1]):
        t = i / count
        lit, mid, dark = sleeve_colours(style, t, far)
        a, b = route[max(0, i - 1)]
        u, v = route[i + 1]
        # Choose the direction across the arm, keeping the highlight on top.
        dx, dy = ((1, 0) if abs(v - b) >= abs(u - a) else (0, 1))
        dab(arm, x, y, mid, 1)
        arm.put(x - dx, y - dy, lit)
        arm.put(x + dx, y + dy, dark)
    x, y = hand
    skin = ["0aa0", "0cb0", "0bb0", ".00."] if far else ["0bbb0", "0ddc0", "0cdb0", ".000."]
    if style in (ARMOUR, COVERALL):
        skin = ["0AA0", "0BB0", "0BA0", ".00."]
    if style == TEE:
        skin[0] = "0cb0" if far else "0ddc0"
    arm.paint(x - 2 + int(not left and len(skin[0]) == 4), y - 1, skin, flip=left)
    return arm


def walk_top(style, view, beat):
    h = int(beat in (1, 2))
    if view >= 2:
        body = torso(style, 2, h)
        # Near arm trails the forward leg, crosses on the next passing pose.
        hand = [(11, 33), (6, 32), (17, 31), (11, 33), (13, 33)][beat]
        elbow = [(11, 29), (8, 30), (13, 30), (10, 29), (12, 29)][beat]
        far_hand = [(16, 32), (18, 31), (7, 32), (16, 32), (15, 32)][beat]
        far = sleeve(style, (14, 25 + h), (far_hand[0] - 1, 29 + h), far_hand, True)
        far.paste(body)
        far.paste(sleeve(style, (11, 25 + h), elbow, hand))
        # The folded shearling lies over the sleeve seam.
        if style == FLIGHT:
            far.paint(8, 23 + h, ["0nmmkk0", "0kmnnmmk0", "..00jjkm0"])
            far.bar(10 if beat != 1 else 9, 27 + h, 2, "G")
        elif style == COAT:
            far.paint(7, 23 + h, ["0nnnmmmk0", "0mnnnnmmk0", ".0kkjjjkm0"])
        return far.flip() if view == 2 else far
    body = torso(style, view, h)
    f = Cell()
    for left in (True, False):
        # The visible swing is towards the viewer. Going north the
        # advancing arm goes round the torso instead of showing a second
        # hand on the back of the jacket. Mirror for the other contact.
        near = (beat in (2, 4)) == left
        if view == 1:
            near = not near
        # Swing the hand across the hem on the near side and shorten it on
        # the far side. The passing arms return to within one pixel of rest.
        if not beat:
            palm = (5, 33)
            joint = (5, 29)
        elif h:
            palm = (7 if view == 1 else 8, 32) if near else (9, 31)
            joint = (5, 30) if near else (5, 29)
        else:
            palm = (6, 33) if near else (5, 32)
            joint = (5, 29) if near else (6, 29)
        if not left:
            palm = (23 - palm[0], palm[1])
            joint = (23 - joint[0], joint[1])
        behind = bool(beat) and not near
        arm = sleeve(style, (6 if left else 17, 26 + h), joint, palm, behind, left)
        (f if behind else body).paste(arm)
    f.paste(body)
    if style == FLIGHT and view == 0:
        f.bar(8, 29 + h, 2, "G")
        f.bar(14, 29 + h, 2, "G")
    return f
