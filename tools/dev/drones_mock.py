"""Mock-ups of the drone screens (7 Dec 2026), drawn the way the game draws them (scripts/space_cards.gd,
scripts/ship_store.gd, scripts/ship_upgrades.gd, scripts/ship_battle.gd), with space_ui_mock.py's page.

    python3 tools/dev/drones_mock.py     -> docs/mockups/drones_*_1080p.png

Zachary: "if the ships have empty space you should be able to install breachers ... lets star with 4 drones.
repair drone, laser drone, ion drone, boarding drone".
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import space_ui_mock as M  # noqa: E402
from space_ui_mock import G, INK, MUTED, OCHRE, ORANGE, GREY, SCOPE_TEXT, BAD, PIP_ON  # noqa: E402

DRONES = G.const("scripts/ship_data.gd", "DRONES")
INSTALL_STORE = G.const("scripts/ship_data.gd", "INSTALL_STORE")
KIND_WORDS = {"repair": "WORKS INSIDE", "attack": "LAUNCHES", "board": "BOARDS"}


def drone_icon(p, did, x, y, size, frame=0):
    """As Cards.drone_icon: the sprite's frame if there is one, else the drawn stand-in (no circles)."""
    d = DRONES[did]
    path = os.path.join(M.ROOT, "art/ships/drones/%s.png" % d.get("art", did))
    if os.path.exists(path):
        im = M.art("art/ships/drones/%s.png" % d.get("art", did))
        fw, fh = im.width // 4, im.height // 2
        p.pic(im.crop((frame * fw, 0, frame * fw + fw, fh)), x, y, size, size)
        return
    col = d["color"] if str(d["color"]).startswith("#") else "#" + str(d["color"])
    u = size / 16.0
    cx, cy = x + size / 2, y + size / 2
    p.rect(cx - 5 * u, cy - 2 * u, 1.5 * u, 4 * u, "#6b7472")
    p.rect(cx + 3.5 * u, cy - 2 * u, 1.5 * u, 4 * u, "#6b7472")
    p.rect(cx - 3.5 * u, cy - 3 * u, 7 * u, 6 * u, "#4a5250")
    p.outline(cx - 3.5 * u, cy - 3 * u, 7 * u, 6 * u, "#1d201c", max(1.0, u * 0.5))
    p.rect(cx - u, cy - u, 2 * u, 2 * u, col)
    if d["kind"] == "repair":
        p.rect(cx - 1.5 * u, cy - 5.5 * u, 3 * u, u, col)
        p.rect(cx - 0.5 * u, cy - 6.5 * u, u, 3 * u, col)
    elif d["kind"] == "attack" and d.get("shot") == "ion":
        for k in range(3):
            p.rect(cx + 5 * u, cy - 2 * u + k * 1.5 * u, 2 * u, u, col)
    elif d["kind"] == "attack":
        p.rect(cx + 5 * u, cy - 0.5 * u, 2.5 * u, u, col)
        p.rect(cx + 7 * u, cy - u, 0.8 * u, 2 * u, "#1d201c")
    else:
        p.rect(cx + 5 * u, cy - 1.5 * u, u, 3 * u, col)
        p.rect(cx + 6 * u, cy - u, u, 2 * u, col)
        p.rect(cx + 7 * u, cy - 0.5 * u, u, u, col)


def tag(p, x, y, words):
    p.rect(x, y, p.width(words, "micro") + 6, 12, "#3d4946")
    p.text(x + 3, y + 1, words, "micro", SCOPE_TEXT)


def card(p, x, y, w, h, picked=False, hover=False):
    p.frame(x, y, w, h, "#f8f6ef" if picked else "#f0ede4", ORANGE if picked else "#bdb4a5")
    if picked:
        p.outline(x, y, w, h, ORANGE, 2)
    elif hover:
        p.outline(x, y, w, h, ORANGE)


def drone_card(p, did, x, y, w, h, price=None, label="", picked=False, hover=False):
    d = DRONES[did]
    card(p, x, y, w, h, picked, hover)
    size = min(32, h - 40)
    drone_icon(p, did, x + w - size - 6, y + 5, size)
    if label:
        tag(p, x + 3, y + 3, label)
    if p.width(d["name"], "label") <= w - 10:
        p.text(x + 5, y + h - 30, d["name"], "label", INK)
    else:
        p.text_fit(x + 5, y + h - 28, w - 10, d["name"].upper(), "micro", INK)
    p.text(x + 5, y + h - 13, KIND_WORDS[d["kind"]], "micro", MUTED)
    if price is not None:
        s = str(price)
        p.text_right(x + w - 6, y + h - 13, s, "micro", OCHRE)
        p.icon("scrip", x + w - 18 - p.width(s, "micro"), y + h - 15, 11, 11)


def drone_stats(p, x, y, did):
    d = DRONES[did]
    if d["kind"] == "repair":
        lines = [("tool", "MENDS A BAR EVERY 3 S", INK), ("power", "BOOSTS THE SYSTEM IT SITS IN", INK),
                 ("bolt", "STAYS INSIDE, NO PARTS", MUTED)]
    elif d["kind"] == "attack":
        first = ("JAMS %d S, EVERY %d S" % (round(d["ion"]), round(d["every"]))) if d.get("shot") == "ion" \
            else ("%d DAMAGE EVERY %d S" % (d["damage"], round(d["every"])))
        lines = [("blaster", first, INK), ("bolt", "LAUNCH: 1 DRONE PART", OCHRE)]
    else:
        lines = [("blaster", "FIGHTS AND SABOTAGES", INK), ("bolt", "LAUNCH: 1 DRONE PART", OCHRE),
                 ("power", "ONE WAY: IT STAYS THERE", MUTED)]
    for ic, words, col in lines:
        p.icon(ic, x, y, 10, 10)
        p.text_fit(x + 15, y + 1, 138, words, "micro", col)
        y += 14
    return y


def tabs(p, names, page):
    tw = (336 - (len(names) - 1) * 4) // len(names)
    for i, n in enumerate(names):
        p.button(202 + i * (tw + 4), 54, tw, 24, n, on=page == i)


# ---------------------------------------------------------------- the store: Drones & systems

def mock_store_drones():
    stock = M.STORES["moogli_trader"]
    p = M.Page(stock["name"])
    p.button(56, 54, 68, 24, "Buy", on=True, font="strong")
    p.button(128, 54, 68, 24, "Sell", font="strong")
    tabs(p, ["Guns & augments", "Drones & systems", "Trade goods"], 1)
    M.scrip_box(p, 1240)
    M.store_left(p, stock, 22, 30)
    p.panel(56, 304, 140, 78, "system", "Your ship")
    for i, g in enumerate(["burst_laser", "missile_launcher", ""]):
        bx = 63 + i * 32
        p.frame(bx, 332, 29, 24, "#f8f6ef", "#bdb4a5")
        if g:
            p.gun(g, bx + 2, 332, 24)
        else:
            p.dashed(bx + 2, 334, 25, 20, "#cfc8ba")
        p.text(bx + 1, 333, str(i + 1), "micro", MUTED)
    p.text(64, 362, "HOLD 1  BAY 0/0  AUG 1/3", "micro", MUTED)
    # drones for sale
    p.panel(202, 84, 336, 112, "tool", "Drones", "NO DRONE BAY YET")
    ds = stock["drones"]
    for i in range(3):
        x = 208 + i * 110
        if i < len(ds):
            drone_card(p, ds[i], x, 108, 106, 82, price=round(DRONES[ds[i]]["price"] * stock["markup"]), picked=i == 1)
        else:
            M.empty_card(p, x, 108, 106, 82, "")
    # systems: the installs first
    p.panel(202, 202, 336, 180, "system", "Systems", "SCRIP ONLY, NO PARTS")
    offers = [("drones", 0, INSTALL_STORE["drones"], "CREW DECK"), ("pods", 0, INSTALL_STORE["pods"], "CREW DECK"),
              ("shields", 2, 288, ""), ("engines", 2, 230, ""), ("weapons", 3, 346, ""), ("life", 1, 173, ""),
              ("pilot", 1, 182, "")]
    for i, (key, lv, price, room) in enumerate(offers):
        x, y = 208 + (i % 2) * 165, 226 + (i // 2) * 30
        card(p, x, y, 161, 28, hover=i == 0)
        p.sys_icon(key, x + 5, y + 5, 18, GREY if room else "#6e9a76")
        p.text_fit(x + 28, y + 1, 90, M.SYS_LABEL[key], "label")
        if room:
            p.text_fit(x + 28, y + 16, 161 - 50 - p.width(str(price), "micro"), "INTO " + room, "micro", OCHRE)
        else:
            p.pips(x + 28, y + 17, 8 if key in ("shields", "engines", "weapons") else 3, lv, 5, 7, 2)
        s = str(price)
        p.text_right(x + 155, y + 16, s, "micro", OCHRE)
        p.icon("scrip", x + 143 - p.width(s, "micro"), y + 14, 11, 11)
    # description: the boarding drone
    did = ds[1]
    d = DRONES[did]
    p.panel(544, 84, 171, 298, "tool", "")
    p.text_fit(568, 88, 139, d["name"], "strong")
    p.scope(552, 114, 155, 56)
    drone_icon(p, did, 609, 122, 40)
    y = drone_stats(p, 553, 176, did) + 2
    p.rect(552, y, 155, 1, M.RULE)
    room = (382 - 56) - (y + 6)
    p.wrap(553, y + 6, 153, d["about"], "label", MUTED, 15, max(1, int(room // 15)))
    p.text(553, 382 - 50, "NO BAY YET: INTO THE HOLD", "micro", MUTED)
    p.solid(552, 382 - 34, 155, 26, "Buy for %d" % round(d["price"] * stock["markup"]))
    p.pointer(250, 238)
    p.bottom("A drone bay or boarding pods fit into an empty room. Drones go in the bay, one a level.")
    return p.save("drones_store_1080p.png")


# ---------------------------------------------------------------- Freya's bench: Equipment

def mock_equipment():
    ship = M.player_ship("terran_patrol")
    p = M.Page("Freya's bench")
    M.ship_frame(p, "Equipment", ship["name"])
    M.ship_picture(p, ship, 56, 84, 300, 112, hull_now=12)
    p.text(68, 182, "TAGS: WHERE EACH MOUNT SITS", "micro", SCOPE_TEXT)
    # the bay's slots
    p.panel(362, 84, 176, 112, "tool", "Drones", "2 OF 2")
    bay = ["laser_drone", "boarding_drone"]
    for i, did in enumerate(bay):
        x, y, w, h = 368, 108 + i * 29, 164, 26
        card(p, x, y, w, h, picked=i == 0)
        drone_icon(p, did, x + 3, y + 3, 20)
        p.text_fit(x + 27, y + 7, w - 66, DRONES[did]["name"], "label")
        p.text_right(x + w - 5, y + 9, "SLOT %d" % (i + 1), "micro", MUTED)
    guns = ["burst_laser", "missile_launcher", ""]
    p.panel(56, 202, 482, 96, "blaster", "Weapons", "2 OF 3 MOUNTS FITTED   NEEDS 3 POWER")
    for i, g in enumerate(guns):
        x = 62 + i * 158
        if g:
            M.weapon_card(p, g, x, 226, 154, 66, tag="MOUNT %d" % (i + 1))
        else:
            M.empty_card(p, x, 226, 154, 66, "MOUNT %d: EMPTY" % (i + 1), "CLICK A HOLD GUN")
    hold = [("gun", "rabble_laser"), ("gun", "ion_blast"), ("drone", "ion_drone"), ("drone", "repair_drone")]
    p.panel(56, 304, 482, 78, "inventory", "Hold", "2 GUNS   2 DRONES")
    for i in range(6):
        x = 62 + i * 79
        if i < len(hold):
            kind, wid = hold[i]
            p.frame(x, 328, 75, 48, "#f0ede4", "#bdb4a5")
            if kind == "gun":
                p.gun(wid, x + 1, 330, 28)
                p.wrap(x + 30, 332, 43, M.WEAPONS[wid]["name"].upper(), "micro", INK, 10, 2)
                cost = int(M.WEAPONS[wid]["power"])
                p.icon("bolt", x + 4, 362, 8, 8)
                p.pips(x + 14, 362, cost, cost, 4, 8, 2)
            else:
                drone_icon(p, wid, x + 3, 332, 24)
                p.wrap(x + 30, 332, 43, DRONES[wid]["name"].upper(), "micro", INK, 10, 2)
                p.text(x + 4, 363, KIND_WORDS[DRONES[wid]["kind"]], "micro", MUTED)
        else:
            p.rect(x, 328, 75, 48, "#ebe8df")
            p.dashed(x, 328, 75, 48, "#d0c9bb")
            if i == len(hold):
                p.text_center(x + 37, 347, "INTO THE HOLD", "micro", GREY)
    p.panel(544, 84, 171, 92, "system", "Augments", "1 OF 3")
    for i, a in enumerate(["coil_tune", "", ""]):
        y = 108 + i * 22
        if a:
            p.frame(550, y, 159, 19, "#f8f6ef")
            p.text_fit(556, y + 3, 147, M.AUGMENTS[a]["name"], "label")
        else:
            p.rect(550, y, 159, 19, "#ebe8df")
            p.dashed(550, y, 159, 19, "#d0c9bb")
            p.text(556, y + 6, "EMPTY SLOT", "micro", GREY)
    p.frame(544, 182, 171, 24, "#f8f6ef")
    p.text(552, 189, "FUEL 3   MISSILES 8   PARTS 4", "micro", INK)
    did = bay[0]
    p.panel(544, 212, 171, 170, "tool", "")
    p.text_fit(568, 216, 139, DRONES[did]["name"], "strong")
    y = drone_stats(p, 553, 242, did) + 2
    p.rect(552, y, 155, 1, M.RULE)
    p.wrap(553, y + 6, 153, DRONES[did]["about"], "label", MUTED, 15, max(1, int(((382 - 40) - (y + 6)) // 15)))
    p.solid(552, 348, 155, 26, "Into the hold")
    p.pointer(430, 122)
    p.bottom("Click a drone, then a bay slot or a hold slot: it moves there, or the two swap.")
    return p.save("drones_equipment_1080p.png")


# ---------------------------------------------------------------- the fight: the launch strip

def mock_fight_strip():
    p = M.Page("In combat")
    p.off = (0, 0)
    # your window (a dark scope) with the ship lifted clear of the strip, theirs beside it
    mine = (14, 46, 437, 245)
    theirs = (457, 46, 297, 245)
    for (x, y, w, h) in (mine, theirs):
        p.rect(x, y, w, h, "#0b0f18")
        p.outline(x, y, w, h, "#343b35")
    p.text(25, 53, "YOUR SHIP    HULL 12/12    SHIELDS 1", "micro", SCOPE_TEXT)
    p.text(468, 53, "CHERNOBOG CUTTER    HULL 8/10", "micro", SCOPE_TEXT)
    ship = M.player_ship("terran_patrol")
    hull = M.art(ship["art"].replace("res://", ""))
    k = min((437 - 60) / hull.width, (245 - 24 - 60) / hull.height)
    pw, ph = hull.width * k, hull.height * k
    p.pic(hull, 14 + (437 - pw) / 2, 46 + 20 + (245 - 24 - 20 - ph) / 2, pw, ph)
    foe = M.art("art/ships/rabble_cutter/hull.png") if os.path.exists(os.path.join(M.ROOT, "art/ships/rabble_cutter/hull.png")) else hull
    k2 = min((297 - 70) / foe.width, (245 - 70) / foe.height)
    fw, fh = foe.width * k2, foe.height * k2
    fx, fy = 457 + (297 - fw) / 2, 46 + (245 - fh) / 2 + 6
    p.pic(foe.transpose(0), fx, fy, fw, fh)
    # a laser drone circling theirs, a bolt on its way in
    dx, dy = fx + fw * 0.15, fy - 12
    drone_icon(p, "laser_drone", dx - 9, dy - 9, 18)
    p.d.line([((dx + 10) * M.S, (dy + 8) * M.S), ((dx + 26) * M.S, (dy + 22) * M.S)], fill="#ff6a5a", width=round(3 * M.S))
    p.d.line([((dx + 14) * M.S, (dy + 12) * M.S), ((dx + 26) * M.S, (dy + 22) * M.S)], fill="#fff7e6", width=round(1 * M.S))
    # the strip
    bx, by, bw = 16, 46 + 245 - 30, 433
    p.rect(bx, by, bw, 28, "#0d1016")
    p.text(bx + 7, by + 10, "DRONES", "micro", SCOPE_TEXT)
    p.text_right(bx + bw - 7, by + 10, "PARTS 3", "micro", SCOPE_TEXT)
    cards = [("laser_drone", "OUT", False, False), ("ion_drone", "LAUNCH: 1 PART", True, True),
             ("boarding_drone", "REBUILDING 5S", False, False)]
    for n, (did, words, can, hover) in enumerate(cards):
        x, y, w, h = 14 + 52 + n * 106, by + 2, 102, 24
        p.rect(x, y, w, h, "#2b3533" if can else "#1a1c1f")
        p.outline(x, y, w, h, ORANGE if hover else "#4d5a4e")
        drone_icon(p, did, x + 2, y + 3, 18)
        p.text_fit(x + 23, y + 2, w - 26, DRONES[did]["name"].upper(), "micro", SCOPE_TEXT)
        p.text_fit(x + 23, y + 12, w - 26, words, "micro", "#5adc6e" if can else "#969cb0")
        if words.startswith("REBUILDING"):
            p.rect(x + 1, y + h - 2, (w - 2) * 0.4, 1, "#6f9fb4")
    p.pointer(250, by + 10)
    # the panels' tops, for where it sits
    p.rect(14, 297, 740, 2, "#bdb4a5")
    p.text(20, 304, "(the reactor, weapons and crew panels as they are, below)", "micro", MUTED)
    p.off = (0, -16)
    return p.save("drones_fight_strip_1080p.png")


if __name__ == "__main__":
    for f in (mock_store_drones, mock_equipment, mock_fight_strip):
        print(f())
