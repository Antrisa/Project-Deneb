"""Physical tile plans for the pressure dome. The body of each bay
is shared between the map builder, the street paving and the roof artist.
Coordinates are inclusive. Outward shoulders follow the hull and the
last row stops at the inside edge of each public threshold.
"""

CX, CY, RADIUS = 115, 95, 69
# One quadrant in whole blocks, from the equator to the north lift.
# Each pair is the last row of a straight run and its inclusive reach.
# Swapping the axes yields exactly the same shape, with no diagonals.
PROFILE = [
    (15, 69),
    (24, 67),
    (31, 64),
    (37, 60),
    (43, 56),
    (48, 52),
    (52, 48),
    (56, 43),
    (60, 37),
    (64, 31),
    (67, 24),
    (69, 15),
]

# East and west entrances have equipment bays behind them. All public
# doors on the south walls can have a full 15-tile pressure frontage.
BAYS = {
    "common": (80, 54, "S"),
    "aptB": (97, 48, "S"),
    "aptA": (133, 48, "S"),
    "mess": (150, 54, "S"),
    "library": (102, 68, "S"),
    "weaver": (128, 68, "S"),
    "bram": (143, 83, "W"),
    "aptDoc": (164, 83, "S"),
    "aptSec": (66, 107, "S"),
    "bar": (87, 107, "E"),
    "furn": (102, 122, "S"),
    "armoury": (149, 116, "S"),
    "fab": (80, 136, "S"),
    "aptMoog": (97, 142, "S"),
    "aptEmpty": (133, 142, "S"),
    "medbay": (150, 136, "S"),
}


# The outer lip steps in whole blocks, with longer runs at the poles,
# and a door always has a flat support. The curved ends of the wards
# are kept out of the walking lanes.
def outer(y, radius=RADIUS):
    for end, width in PROFILE:
        if abs(y - CY) * RADIUS <= end * radius:
            return width * radius // RADIUS
    return 0


# Each address is one plain building: a rectangle as wide as its painted
# front, and at most one low annex whose face stands a tile further back.
# (24 Dec: the old bodies followed the curve of the hull in one-tile steps,
# which left loose scraps of wall and roof on both sides of every front.)
# Boxes are inclusive (left, top, right, bottom). The body comes first.
PLANS = {
    "common": [(73, 43, 87, 53), (88, 48, 89, 52)],
    "aptB": [(90, 36, 104, 47)],
    "aptA": [(126, 35, 140, 47)],
    "mess": [(143, 43, 157, 53), (141, 48, 142, 52)],
    "library": [(95, 58, 109, 67), (91, 61, 94, 66)],
    "weaver": [(121, 57, 135, 67)],
    "bram": [(144, 74, 152, 89)],
    "aptDoc": [(157, 70, 171, 82)],
    "aptSec": [(59, 99, 73, 106), (56, 101, 58, 105)],
    "bar": [(78, 100, 86, 115)],
    "furn": [(95, 111, 109, 121)],
    "armoury": [(142, 104, 156, 115), (157, 108, 158, 114)],
    "fab": [(73, 126, 87, 135)],
    "aptMoog": [(90, 132, 104, 141), (105, 135, 106, 140)],
    "aptEmpty": [(126, 131, 140, 141), (124, 135, 125, 140)],
    "medbay": [(143, 126, 157, 135)],
}


def cells(name):
    return {(x, y) for l, t, r, b in PLANS[name] for x in range(l, r + 1) for y in range(t, b + 1)}


def ground(rect):
    # The pressure ring frames the lunar sky. The interior edge
    # has two shoulders flanking the lifts and shallow side galleries.
    for y in range(CY - RADIUS, CY + RADIUS + 1):
        w = outer(y)
        rect(CX - w, y, CX + w, y, "#")
    for y in range(CY - 60, CY + 61):
        w = outer(y, 60)
        rect(CX - w, y, CX + w, y, "a")
    # Small courts fit into the four bulges of the station. No player
    # can enter the narrow void between a curved wing and the hull.
    rect(66, 54, 164, 135, "a")
    rect(74, 48, 156, 142, "a")
    rect(88, 43, 142, 146, "a")
    rect(62, 62, 168, 128, "a")
    rect(65, 122, 165, 134, "a")
    rect(66, 132, 164, 138, "a")
    rect(68, 138, 162, 140, "a")
    rect(71, 139, 159, 141, "a")
    # The west promenade overlooks a conservatory. The two dissimilar
    # terraces interrupt the ring without forming new walking barriers.
    for l, t, r, b in [
        (65, 64, 70, 65),
        (62, 66, 72, 69),
        (62, 70, 73, 74),
        (63, 75, 72, 76),
        (65, 77, 70, 77),
    ]:
        rect(l, t, r, b, "h")
    for l, t, r, b in [
        (166, 101, 171, 113),
    ]:
        rect(l, t, r, b, "u")
    rect(83, 143, 147, 149, "a")
    rect(97, 150, 133, 151, "a")
    # The northern ward joins the dome framing. Clear ends for the two
    # side connection tunnels. Keep all non-architectural corners stepped.
    rect(72, 45, 110, 47, "#")
    rect(120, 45, 158, 47, "#")
    rect(90, 35, 110, 44, "#")
    rect(120, 35, 140, 44, "#")
    rect(78, 43, 89, 47, "#")
    rect(141, 43, 152, 47, "#")
    # Main deck. Give each approach its own length and avoid paved
    # rectangles round the buildings. The court can breathe at the ends.
    for t, b, l, r in [
        (61, 68, 88, 139),
        (69, 75, 82, 143),
        (76, 83, 79, 143),
        (84, 91, 81, 148),
        (92, 102, 85, 154),
        (103, 108, 87, 149),
        (109, 116, 86, 142),
        (117, 124, 89, 138),
        (125, 126, 94, 132),
    ]:
        rect(l, t, r, b, "i")

    def way(l, t, r, b):
        rect(l, t, r, b, ".")

    # Galleries and street intersections. Most paving terminates in
    # a forecourt rather than continuing as a grid across the station.
    way(96, 52, 134, 54)
    way(87, 55, 98, 57)
    way(94, 53, 98, 55)
    way(79, 70, 140, 72)
    way(79, 66, 81, 83)
    way(77, 79, 81, 83)
    way(78, 83, 80, 94)
    # The galley shares one straight service walk with the textile hall.
    # Its east end connects to the family landing through the cargo yard.
    way(138, 59, 140, 72)
    way(138, 59, 154, 61)
    way(154, 60, 156, 85)
    way(154, 84, 164, 86)
    way(163, 86, 165, 94)
    # A door-to-door route from Security through the lower workshops.
    way(75, 96, 77, 112)
    way(65, 111, 77, 113)
    way(75, 113, 77, 119)
    way(75, 118, 91, 120)
    way(65, 111, 67, 140)
    way(65, 138, 76, 140)
    way(88, 119, 89, 145)
    # The east aisle bends outward to leave space for lounge seating.
    way(162, 98, 164, 103)
    way(163, 103, 165, 116)
    way(162, 115, 164, 139)
    way(154, 138, 164, 140)
    way(141, 120, 142, 145)
    way(66, 82, 68, 92)
    way(89, 73, 90, 117)
    way(137, 70, 139, 84)
    way(136, 82, 137, 93)
    way(137, 98, 138, 119)
    way(137, 116, 139, 120)
    way(148, 117, 150, 120)
    rect(145, 118, 162, 120, "p")
    way(133, 120, 151, 120)
    way(133, 120, 145, 121)
    way(132, 121, 134, 125)
    way(88, 124, 134, 126)
    way(89, 116, 90, 125)
    way(85, 143, 115, 145)
    way(126, 144, 144, 146)
    way(121, 143, 128, 146)
    way(118, 143, 123, 145)
    way(126, 143, 134, 145)
    rect(135, 122, 140, 124, "a")
    # The lane below the Armoury keeps its width to the corner, and the two
    # forecourts reach the lanes beside them.
    way(140, 119, 144, 120)
    way(87, 136, 87, 142)
    way(143, 136, 143, 143)
    # The hull meets the family roof here. A single floor row between
    # two caps leaves visible ground with no room to step onto it.
    rect(169, 69, 170, 69, "#")
    for boxes in PLANS.values():
        for l, t, r, b in boxes:
            rect(l, t, r, b, "#")


def lookout(rect):
    # The top run carries the twelve-tile panorama. Keep the paving
    # inset by two plates so the return wall has a visible inside edge.
    for left, top, right, bottom in (
        (25, 68, 38, 70),
        (23, 70, 40, 73),
        (22, 73, 41, 85),
        (24, 86, 39, 87),
        (27, 88, 36, 89),
        (41, 76, 56, 83),
        (42, 84, 45, 84),
    ):
        rect(left, top, right, bottom, "#")
    for left, top, right, bottom in (
        (26, 73, 37, 85),
        (24, 75, 39, 83),
        (28, 86, 35, 86),
    ):
        rect(left, top, right, bottom, "u")
    rect(38, 79, 79, 81, ".")
    # Allow one row below the walkway for the projecting roof cap.
    rect(40, 82, 56, 82, ".")
