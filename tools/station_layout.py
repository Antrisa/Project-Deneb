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


def spans():
    """Return occupied rectangles in structural order by room."""
    bodies = {}

    def add(name, bands, mirror=False):
        boxes = []
        for top, bottom, left, right in bands:
            if mirror:
                left, right = 2 * CX - right, 2 * CX - left
            boxes.append((left, top, right, bottom))
        bodies[name] = boxes

    # North. Paired crescents have slim ends and a wide centre.
    corner = [
        (39, 40, 88, 93),
        (41, 42, 82, 91),
        (43, 44, 79, 90),
        (45, 46, 76, 89),
        (47, 48, 73, 89),
        (49, 50, 71, 90),
        (51, 52, 69, 89),
        (53, 53, 73, 87),
        (53, 55, 67, 71),
        (56, 58, 65, 68),
    ]
    add("common", corner)
    add("mess", corner, True)
    add(
        "aptB",
        [
            (34, 35, 97, 107),
            (36, 37, 92, 108),
            (38, 41, 89, 110),
            (42, 45, 87, 110),
            (46, 46, 89, 107),
            (47, 47, 90, 104),
        ],
    )
    add(
        "aptA",
        [
            (33, 34, 121, 129),
            (35, 36, 121, 135),
            (37, 39, 120, 140),
            (40, 45, 119, 142),
            (46, 46, 122, 141),
            (47, 47, 126, 140),
        ],
    )

    # Reading room with a stepped stacks wing. The loom bays form a
    # shorter, asymmetric trapezoid on the other side of the main walk.
    add(
        "library",
        [
            (56, 57, 99, 106),
            (58, 58, 95, 108),
            (59, 60, 92, 109),
            (61, 64, 89, 109),
            (65, 66, 91, 109),
            (67, 67, 95, 109),
        ],
    )
    add(
        "weaver",
        [
            (56, 57, 121, 126),
            (58, 58, 120, 132),
            (59, 61, 120, 135),
            (62, 65, 119, 136),
            (66, 66, 120, 135),
            (67, 67, 121, 135),
        ],
    )

    # Break the long side walls. Four clear tiles join Security to the
    # west tramway. A shorter east passage opens behind the transfer crane.
    add(
        "bram",
        [
            (68, 69, 149, 152),
            (70, 72, 147, 153),
            (73, 76, 145, 153),
            (77, 81, 144, 153),
            (82, 86, 144, 153),
            (87, 88, 144, 152),
            (89, 89, 145, 151),
        ],
    )
    add(
        "aptDoc",
        [
            (66, 67, 159, 161),
            (68, 69, 158, 165),
            (70, 74, 157, 170),
            (75, 80, 157, 173),
            (81, 81, 157, 172),
            (82, 82, 157, 171),
        ],
    )
    add(
        "aptSec",
        [
            (98, 98, 58, 69),
            (99, 100, 55, 73),
            (101, 104, 54, 73),
            (105, 105, 56, 73),
            (106, 106, 59, 73),
        ],
    )
    add(
        "bar",
        [
            (99, 99, 79, 84),
            (100, 105, 78, 86),
            (106, 111, 78, 86),
            (112, 113, 79, 85),
            (114, 115, 80, 84),
        ],
    )

    # Two low workshops open onto their own yards, offset across the
    # plaza to keep the games tables and their seats exactly in place.
    add(
        "furn",
        [
            (110, 111, 96, 101),
            (112, 112, 95, 106),
            (113, 115, 94, 109),
            (116, 119, 93, 110),
            (120, 120, 94, 109),
            (121, 121, 95, 109),
        ],
    )
    add(
        "armoury",
        [
            (102, 102, 145, 153),
            (103, 105, 143, 156),
            (106, 109, 142, 158),
            (110, 112, 141, 161),
            (113, 114, 141, 158),
            (115, 115, 142, 156),
        ],
    )

    # Lower crescents project around each end of the south housing
    # court. The projecting corner is on the far side of the entrance.
    south = [
        (121, 122, 69, 73),
        (123, 124, 69, 79),
        (125, 126, 69, 84),
        (127, 129, 70, 86),
        (130, 132, 71, 87),
        (133, 134, 72, 87),
        (135, 135, 73, 87),
    ]
    add("fab", south)
    add("medbay", south, True)
    add(
        "aptMoog",
        [
            (130, 130, 94, 98),
            (131, 132, 92, 102),
            (133, 134, 91, 104),
            (135, 138, 90, 107),
            (139, 140, 90, 106),
            (141, 141, 90, 104),
        ],
    )
    add(
        "aptEmpty",
        [
            (129, 130, 127, 133),
            (131, 132, 125, 137),
            (133, 134, 123, 139),
            (135, 138, 121, 140),
            (139, 140, 124, 140),
            (141, 141, 126, 140),
        ],
    )
    return bodies


def cells(name):
    return {(x, y) for l, t, r, b in PLANS[name] for x in range(l, r + 1) for y in range(t, b + 1)}


PLANS = spans()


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
        (164, 101, 169, 102),
        (162, 103, 171, 107),
        (164, 108, 171, 111),
        (166, 112, 170, 113),
    ]:
        rect(l, t, r, b, "u")
    rect(83, 143, 147, 149, "a")
    rect(97, 150, 133, 151, "a")
    # The northern ward joins the dome framing. Clear ends for the two
    # side connection tunnels. Keep all non-architectural corners stepped.
    rect(72, 46, 110, 47, "#")
    rect(120, 46, 158, 47, "#")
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
