extends RefCounted
# Twenty-One Stars (9 Dec 2026), the right arcade cabinet in the community centre: blackjack as a roguelite.
# Zachary: "a rouglite version of blackjack, you could unlock speels to change cards or give upgrades to the deck,
# make cards negative." Name, spells and numbers are Claude's placeholders.
#
# - You play blackjack against a run of dealers. Each table's dealer has a stack of chips; win hands to take it.
#   Empty their stack and you move to the next table and pick a reward. Run out of chips yourself and the run ends.
#   The stake goes up a chip each table; every third table is a boss dealer with a house rule.
# - Your cards come from YOUR deck, which you build up as you go: etch a card negative (it counts minus its value),
#   cut cards out, or add star cards (they count whatever gets you closest to 21). The dealer plays a plain deck.
# - Spells, used during your turn, a few times a table: Flip your last card's sign, Redraw it, Peek at your next
#   card, Echo your last card, Nudge the dealer into one more card, or Ward a hand so losing it costs nothing.
# - Keys: H hit, S stand, D double, 1-4 the spells. Your best run (tables cleared) is kept.
# Everything is drawn in straight lines: the suits are a diamond, a square, a triangle and a four-point star.
const RANKS := ["", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
const START_CHIPS := 12
const SPELLS := {
	"flip": ["Flip", "Turn your last card over: plus becomes minus, minus becomes plus.", 1],
	"redraw": ["Redraw", "Put your last card back and draw another.", 1],
	"peek": ["Peek", "See the next card in your deck.", 2],
	"echo": ["Echo", "Take a copy of your last card.", 1],
	"nudge": ["Nudge", "When the dealer stops, they take one more card.", 1],
	"ward": ["Ward", "If you lose this hand, it costs nothing.", 1],
}
const QUIRKS := {
	"soft17": "Hits on a soft 17.",
	"ties": "Ties go to the house.",
	"bust22": "Only busts over 22.",
	"double": "Stakes are doubled.",
}

var host
var rng := RandomNumberGenerator.new()
var deck: Array = []            # your deck: {"id", "rank", "suit", "neg", "star"}
var spells := {}                # id -> level (charges a table)
var charges := {}               # id -> charges left this table
var chips := START_CHIPS
var table := 1
var dealer_stack := 0
var quirk := ""
var phase := "deal"             # deal, turn, dealer, result, reward, pick, over
var pile: Array = []            # this hand's draw pile from your deck
var house: Array = []           # the dealer's plain deck for this hand
var mine: Array = []            # your hand
var theirs: Array = []          # the dealer's hand
var hidden := true              # the dealer's second card is face down
var stake := 0
var doubled := false
var warded := false
var nudged := false
var peeked := false
var message := ""
var queue: Array = []           # [seconds, action]: dealing and the dealer's turn play out one card at a time
var offers: Array = []          # the rewards on offer after a table
var pick_kind := ""             # "etch" or "cut": choosing a card from three
var pick_cards: Array = []
var new_best := false
var _uid := 0


func _init(h) -> void:
	host = h
	rng.randomize()
	for suit in 4:
		for rank in range(1, 14):
			deck.append(_card(rank, suit))
	spells = {"flip": 1}
	_begin_table()


func hint() -> String:
	return "H HIT   S STAND   D DOUBLE   1-4 SPELLS   ESC LEAVE"


func _card(rank: int, suit: int, neg: bool = false, star: bool = false) -> Dictionary:
	_uid += 1
	return {"id": _uid, "rank": rank, "suit": suit, "neg": neg, "star": star}


# ---------------------------------------------------------------- counting
func _value(c: Dictionary) -> int:
	var r: int = int(c["rank"])
	var v: int = 1 if r == 1 else mini(r, 10)
	return -v if bool(c["neg"]) else v


# The hand's total: aces count 11 if that doesn't go over, star cards whatever gets closest to 21.
func total(hand: Array) -> int:
	var sum := 0
	var aces := 0
	var stars := 0
	for c in hand:
		if bool(c["star"]):
			stars += 1
			continue
		sum += _value(c)
		if int(c["rank"]) == 1 and not bool(c["neg"]):
			aces += 1
	for i in stars:
		sum += clampi(21 - sum - (stars - 1 - i), 1, 11)
	if aces > 0 and sum + 10 <= 21:
		sum += 10
	return sum


func _soft(hand: Array) -> bool:
	var hard := 0
	var aces := false
	for c in hand:
		if bool(c["star"]):
			return false
		hard += _value(c)
		if int(c["rank"]) == 1 and not bool(c["neg"]):
			aces = true
	return aces and hard + 10 <= 21


func _bust_at() -> int:
	return 22 if quirk == "bust22" else 21


# ---------------------------------------------------------------- tables and hands
func _begin_table() -> void:
	var boss := table % 3 == 0
	dealer_stack = 6 + 4 * (table - 1)
	quirk = ""
	if boss:
		dealer_stack = roundi(dealer_stack * 1.5)
		var keys: Array = QUIRKS.keys()
		quirk = str(keys[rng.randi_range(0, keys.size() - 1)])
	charges = spells.duplicate()
	_deal()


func _stake() -> int:
	return (1 + table) * (2 if quirk == "double" else 1)


func _deal() -> void:
	pile = deck.duplicate(true)
	pile.shuffle()
	house.clear()
	for suit in 4:
		for rank in range(1, 14):
			house.append(_card(rank, suit))
	house.shuffle()
	mine.clear()
	theirs.clear()
	hidden = true
	stake = _stake()
	doubled = false
	warded = false
	nudged = false
	peeked = false
	message = ""
	phase = "deal"
	queue = [[0.25, "p"], [0.25, "d"], [0.25, "p"], [0.25, "dh"], [0.2, "check"]]


func _draw_mine() -> void:
	if pile.is_empty():
		pile = deck.duplicate(true)
		pile.shuffle()
	mine.append(pile.pop_back())
	host.sfx("page_turn", rng.randf_range(1.0, 1.15), -6.0)


func _draw_theirs() -> void:
	theirs.append(house.pop_back())
	host.sfx("page_turn", rng.randf_range(0.85, 1.0), -6.0)


func _run(action: String) -> void:
	match action:
		"p": _draw_mine()
		"d", "dh": _draw_theirs()
		"check":
			var me21 := total(mine) == 21
			var they21 := total(theirs) == 21
			if me21 or they21:
				hidden = false
				if me21 and they21:
					_settle(0, "Both of you have twenty-one.")
				elif me21:
					_settle(ceili(stake * 1.5), "Twenty-one on the deal!")
				else:
					_settle(-1, "The dealer turns over twenty-one.")
			else:
				phase = "turn"
		"reveal":
			hidden = false
			host.sfx("page_turn", 0.8, -6.0)
			queue.append([0.45, "step"])
		"step":
			var t := total(theirs)
			var wants := t < 17 or (t == 17 and quirk == "soft17" and _soft(theirs))
			if wants and t <= _bust_at():
				_draw_theirs()
				queue.append([0.5, "step"])
			elif nudged and t <= _bust_at():
				nudged = false
				_draw_theirs()
				message = "Nudge: the dealer takes one more."
				queue.append([0.5, "step"])
			else:
				queue.append([0.35, "end"])
		"end":
			_finish()


func _finish() -> void:
	var me := total(mine)
	var them := total(theirs)
	if them > _bust_at():
		_settle(stake, "The dealer busts with %d." % them)
	elif me > them:
		_settle(stake, "%d beats %d." % [me, them])
	elif me < them:
		_settle(-1, "%d loses to %d." % [me, them])
	elif quirk == "ties":
		_settle(-1, "%d all. Ties go to the house." % me)
	else:
		_settle(0, "%d all: a push." % me)


# won > 0: chips won from the dealer; 0: a push; -1: you lose the stake (unless warded).
func _settle(won: int, why: String) -> void:
	phase = "result"
	hidden = false
	if won > 0:
		chips += won
		dealer_stack -= won
		message = "%s  +%d" % [why, won]
		host.sfx("coin")
	elif won < 0:
		if warded:
			message = "%s  Ward: it costs nothing." % why
			host.sfx("sh_shield", 1.1, -6.0)
		else:
			chips -= stake
			message = "%s  -%d" % [why, stake]
			host.sfx("deny")
	else:
		message = why
	if chips <= 0:
		chips = 0
		phase = "over"
		new_best = host.record(table - 1)
		host.sfx("lose_sting")
	elif dealer_stack <= 0:
		dealer_stack = 0
		_offer_rewards()


func _next() -> void:
	if phase == "result":
		_deal()


# ---------------------------------------------------------------- your turn
func _hit() -> void:
	if phase != "turn":
		return
	_draw_mine()
	peeked = false
	if total(mine) > 21:
		_settle(-1, "Bust at %d." % total(mine))


func _stand() -> void:
	if phase != "turn":
		return
	phase = "dealer"
	queue.append([0.3, "reveal"])


func _double() -> void:
	if phase != "turn" or mine.size() != 2 or chips < stake * 2:
		return
	stake *= 2
	doubled = true
	_draw_mine()
	if total(mine) > 21:
		_settle(-1, "Doubled, and bust at %d." % total(mine))
	else:
		_stand()


func _cast(id: String) -> void:
	if phase != "turn" or int(charges.get(id, 0)) <= 0:
		return
	match id:
		"flip":
			var c: Dictionary = mine[mine.size() - 1]
			c["neg"] = not bool(c["neg"])
		"redraw":
			mine.pop_back()
			_draw_mine()
		"peek":
			if pile.is_empty():
				return
			peeked = true
		"echo":
			var last: Dictionary = mine[mine.size() - 1]
			mine.append(_card(int(last["rank"]), int(last["suit"]), bool(last["neg"]), bool(last["star"])))
		"nudge":
			if nudged:
				return
			nudged = true
		"ward":
			if warded:
				return
			warded = true
	charges[id] = int(charges[id]) - 1
	host.sfx("relic_place", 1.2, -4.0)
	if total(mine) > 21:
		_settle(-1, "Bust at %d." % total(mine))


# ---------------------------------------------------------------- between tables
func _offer_rewards() -> void:
	phase = "reward"
	host.sfx("level_up", 1.0, -4.0)
	offers.clear()
	var spell_pool: Array = []
	for id in SPELLS:
		if spells.has(id) or spells.size() < 4:
			spell_pool.append(id)
	if not spell_pool.is_empty():
		offers.append("spell/" + str(spell_pool[rng.randi_range(0, spell_pool.size() - 1)]))
	var deck_pool: Array = ["etch", "cut", "star"]
	offers.append(str(deck_pool[rng.randi_range(0, 2)]))
	var other: Array = ["chips"]
	for d in deck_pool:
		if not offers.has(d):
			other.append(d)
	offers.append(str(other[rng.randi_range(0, other.size() - 1)]))


func _offer_text(o: String) -> Array:
	if o.begins_with("spell/"):
		var id := o.substr(6)
		var lv: int = int(spells.get(id, 0))
		return ["Spell: " + str(SPELLS[id][0]), str(SPELLS[id][1]) + (" (+1 use a table)" if lv > 0 else "")]
	match o:
		"etch": return ["Etch a minus", "Pick one of three cards from your deck. It counts negative from now on."]
		"cut": return ["Cut a card", "Pick one of three cards from your deck and take it out."]
		"star": return ["Star card", "Add a star to your deck: it counts whatever gets you closest to 21."]
		"chips": return ["Winnings", "Take six chips."]
	return [o, ""]


func _take(o: String) -> void:
	if o.begins_with("spell/"):
		var id := o.substr(6)
		spells[id] = int(spells.get(id, 0)) + 1
		_next_table()
	elif o == "star":
		deck.append(_card(0, 0, false, true))
		_next_table()
	elif o == "chips":
		chips += 6
		_next_table()
	else:
		pick_kind = o
		pick_cards.clear()
		var pool: Array = []
		for c in deck:
			if o == "cut" or (not bool(c["neg"]) and not bool(c["star"])):
				pool.append(c)
		pool.shuffle()
		for i in mini(3, pool.size()):
			pick_cards.append(pool[i])
		if pick_cards.is_empty():
			_next_table()
		else:
			phase = "pick"
	host.sfx("perk_pick")


func _pick(i: int) -> void:
	if i < 0 or i >= pick_cards.size():
		return
	var chosen: Dictionary = pick_cards[i]
	for c in deck:
		if int(c["id"]) == int(chosen["id"]):
			if pick_kind == "etch":
				c["neg"] = true
			else:
				deck.erase(c)
			break
	_next_table()


func _next_table() -> void:
	table += 1
	_begin_table()


func _restart() -> void:
	deck.clear()
	for suit in 4:
		for rank in range(1, 14):
			deck.append(_card(rank, suit))
	spells = {"flip": 1}
	chips = START_CHIPS
	table = 1
	new_best = false
	_begin_table()


# ---------------------------------------------------------------- each frame and input
func update(delta: float) -> void:
	if queue.is_empty():
		return
	queue[0][0] = float(queue[0][0]) - delta
	if float(queue[0][0]) <= 0.0:
		var action: String = queue.pop_front()[1]
		_run(action)


func press(id: String) -> void:
	if id == "hit": _hit()
	elif id == "stand": _stand()
	elif id == "double": _double()
	elif id == "next": _next()
	elif id.begins_with("cast/"): _cast(id.substr(5))
	elif id.begins_with("offer/"): _take(str(offers[id.substr(6).to_int()]))
	elif id.begins_with("pick/"): _pick(id.substr(5).to_int())
	elif id == "again": _restart()
	elif id == "leave": host.hide_game()


func click() -> void:
	if phase == "result":
		_next()


func cancel() -> void:
	host.hide_game()


func key(code: int) -> void:
	match code:
		KEY_H: _hit()
		KEY_S: _stand()
		KEY_D: _double()
		KEY_SPACE, KEY_ENTER:
			if phase == "result": _next()
			elif phase == "over": _restart()
	if code >= KEY_1 and code <= KEY_4:
		var i := code - KEY_1
		if phase == "turn" and i < spells.size():
			_cast(str(spells.keys()[i]))
		elif phase == "reward" and i < offers.size():
			_take(str(offers[i]))
		elif phase == "pick" and i < pick_cards.size():
			_pick(i)


# ---------------------------------------------------------------- drawing
func draw(area: Rect2) -> void:
	var side := 150.0
	var felt := Rect2(area.position.x + 2, area.position.y + 2, area.size.x - side - 14, area.size.y - 4)
	host.scope(felt)
	var x := felt.position.x + 12
	host.txt(Vector2(x, felt.position.y + 8), "DEALER   TABLE %d%s" % [table, "   BOSS" if quirk != "" else ""], "micro", host.SCREEN_TEXT)
	host.txt(Vector2(felt.end.x - 12 - host.width("STACK %d" % dealer_stack, "micro"), felt.position.y + 8), "STACK %d" % dealer_stack, "micro", host.GOLD)
	if quirk != "":
		host.txt(Vector2(x, felt.position.y + 20), "House rule: " + str(QUIRKS[quirk]), "label", host.COPPER_LIT)
	_draw_hand(theirs, Vector2(x, felt.position.y + 38), true)
	if not theirs.is_empty():
		var shown := "?" if hidden else str(total(theirs))
		host.txt(Vector2(x, felt.position.y + 86), "DEALER " + shown, "micro", host.SCREEN_TEXT)
	if message != "":
		host.txt_c(felt.get_center().x, felt.get_center().y - 14, message, "strong", host.IVORY)
	var py := felt.end.y - 104
	_draw_hand(mine, Vector2(x, py), false)
	if not mine.is_empty():
		var t := total(mine)
		host.txt(Vector2(x, py - 12), "YOU %d%s%s" % [t, "   STAKE %d" % stake, "   WARDED" if warded else ""], "micro", host.RED if t > 21 else host.GOLD)
	var by := felt.end.y - 30
	if phase == "turn":
		host.button("hit", Rect2(x, by, 70, 20), "Hit  H", true)
		host.button("stand", Rect2(x + 76, by, 70, 20), "Stand  S")
		host.button("double", Rect2(x + 152, by, 80, 20), "Double  D", false, mine.size() == 2 and chips >= stake * 2)
	elif phase == "result":
		host.button("next", Rect2(x, by, 100, 20), "Next hand", true)
	_draw_side(Rect2(felt.end.x + 12, area.position.y, side, area.size.y))
	if phase == "reward":
		_draw_rewards(felt)
	elif phase == "pick":
		_draw_pick(felt)
	elif phase == "over":
		_draw_over(felt)


func _draw_hand(hand: Array, at: Vector2, dealer: bool) -> void:
	for i in hand.size():
		_draw_card(hand[i], at + Vector2(i * 34, 0), dealer and hidden and i == 1)


func _draw_card(c: Dictionary, at: Vector2, face_down: bool = false) -> void:
	var cv: CanvasItem = host.canvas
	var r := Rect2(at, Vector2(30, 42))
	cv.draw_colored_polygon(host.cut_rect(r.grow(1), 3), Color("#1a201c"))
	if face_down:
		cv.draw_colored_polygon(host.cut_rect(r, 3), host.TEAL)
		for k in range(6, 40, 4):
			cv.draw_rect(Rect2(at.x + 4, at.y + k, 22, 1), Color("#7f9c91"))
		cv.draw_rect(Rect2(at + Vector2(4, 4), Vector2(22, 34)), Color("#557066"), false, 1.0)
		return
	var neg: bool = bool(c["neg"])
	var star: bool = bool(c["star"])
	cv.draw_colored_polygon(host.cut_rect(r, 3), Color("#f3d6cf") if neg else (Color("#f7ecc9") if star else host.CREAM))
	if star:
		var edge: PackedVector2Array = host.cut_rect(r, 3)
		edge.append(edge[0])
		cv.draw_polyline(edge, host.GOLD, 1.0)
		_suit(3, r.get_center() + Vector2(0, 3), 8.0, host.GOLD)
		host.txt(at + Vector2(4, 2), "STAR", "micro", host.OCHRE)
		return
	var col: Color = host.RED if neg else (host.OCHRE if int(c["suit"]) % 2 == 0 else host.INK)
	var label: String = ("-" if neg else "") + str(RANKS[int(c["rank"])])
	host.txt(at + Vector2(3, 1), label, "strong", col)
	_suit(int(c["suit"]), r.get_center() + Vector2(2, 6), 6.0, col)
	if neg:
		cv.draw_rect(Rect2(at.x + 3, at.y + 37, 24, 2), host.RED)


# The four suits, all straight lines: a diamond, a square, a triangle, a four-point star.
func _suit(s: int, c: Vector2, k: float, col: Color) -> void:
	var cv: CanvasItem = host.canvas
	match s:
		0: cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k * 0.75, 0), c + Vector2(0, k), c + Vector2(-k * 0.75, 0)]), col)
		1: cv.draw_rect(Rect2(c - Vector2(k * 0.7, k * 0.7), Vector2(k * 1.4, k * 1.4)), col)
		2: cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k, k * 0.8), c + Vector2(-k, k * 0.8)]), col)
		_:
			var q := k * 0.3
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(q, -q), c + Vector2(k, 0), c + Vector2(q, q),
				c + Vector2(0, k), c + Vector2(-q, q), c + Vector2(-k, 0), c + Vector2(-q, -q)]), col)


func _draw_side(p: Rect2) -> void:
	host.panel(p)
	var x := p.position.x + 9
	var y := p.position.y + 8
	host.txt(Vector2(x, y), "CHIPS", "micro", host.MUTED)
	host.txt(Vector2(x, y + 9), str(chips), "strong", host.OCHRE)
	host.txt(Vector2(x + 66, y), "TABLE", "micro", host.MUTED)
	host.txt(Vector2(x + 66, y + 9), str(table), "strong", host.INK)
	y += 34
	var negs := 0
	var stars := 0
	for c in deck:
		if bool(c["neg"]): negs += 1
		if bool(c["star"]): stars += 1
	host.txt(Vector2(x, y), "DECK %d CARDS" % deck.size(), "micro", host.MUTED)
	host.txt(Vector2(x, y + 10), "MINUS %d   STARS %d" % [negs, stars], "micro", host.MUTED)
	y += 24
	if peeked and not pile.is_empty():
		host.txt(Vector2(x, y + 14), "NEXT CARD", "micro", host.TEAL)
		_draw_card(pile[pile.size() - 1], Vector2(x + 64, y))
		y += 48
	host.canvas.draw_rect(Rect2(x, y, p.size.x - 18, 1), host.RULE)
	y += 6
	host.txt(Vector2(x, y), "SPELLS", "micro", host.MUTED)
	y += 11
	var i := 0
	for id in spells:
		var left: int = int(charges.get(id, 0))
		var can := phase == "turn" and left > 0
		host.button("cast/" + str(id), Rect2(x, y, p.size.x - 18, 18), "%d  %s  %d/%d" % [i + 1, SPELLS[id][0], left, int(spells[id])], false, can)
		if host.hover == "cast/" + str(id):
			host.wrap(Vector2(x, p.end.y - 60), p.size.x - 18, str(SPELLS[id][1]), "label", host.INK, 12.0)
		y += 22
		i += 1
	host.txt(Vector2(x, p.end.y - 18), "BEST  %d TABLES" % int(host.best.get("cards", 0)), "micro", host.TEAL)


func _draw_rewards(felt: Rect2) -> void:
	host.canvas.draw_rect(felt, Color(0, 0, 0, 0.5))
	host.txt_c(felt.get_center().x, felt.position.y + 22, "TABLE %d CLEARED" % table, "strong", host.SCREEN_TEXT)
	host.txt_c(felt.get_center().x, felt.position.y + 42, "TAKE ONE BEFORE THE NEXT DEALER", "micro", host.SCREEN_TEXT)
	var w := 128.0
	var x0 := felt.get_center().x - (w * offers.size() + 8 * (offers.size() - 1)) / 2.0
	for i in offers.size():
		var r := Rect2(x0 + i * (w + 8), felt.position.y + 62, w, 150)
		var t: Array = _offer_text(str(offers[i]))
		var lit: bool = host.hover == "offer/%d" % i
		host.panel(r, Color("#f7e6d6") if lit else host.PANEL)
		host.txt(Vector2(r.position.x + 8, r.position.y + 8), "%d" % (i + 1), "micro", host.OCHRE)
		host.wrap(Vector2(r.position.x + 8, r.position.y + 20), w - 16, str(t[0]), "strong", host.INK, 15.0)
		host.wrap(Vector2(r.position.x + 8, r.position.y + 54), w - 16, str(t[1]), "label", host.MUTED, 12.0)
		host.button("offer/%d" % i, Rect2(r.position.x + 8, r.end.y - 28, w - 16, 20), "Take it", lit)


func _draw_pick(felt: Rect2) -> void:
	host.canvas.draw_rect(felt, Color(0, 0, 0, 0.5))
	var what := "ETCH WHICH CARD NEGATIVE?" if pick_kind == "etch" else "CUT WHICH CARD FROM YOUR DECK?"
	host.txt_c(felt.get_center().x, felt.position.y + 40, what, "strong", host.SCREEN_TEXT)
	var x0 := felt.get_center().x - (pick_cards.size() * 60 - 20) / 2.0
	for i in pick_cards.size():
		var at := Vector2(x0 + i * 60, felt.position.y + 80)
		_draw_card(pick_cards[i], at)
		host.button("pick/%d" % i, Rect2(at.x - 5, at.y + 50, 40, 18), "%d" % (i + 1), host.hover == "pick/%d" % i)


func _draw_over(felt: Rect2) -> void:
	host.canvas.draw_rect(felt, Color(0, 0, 0, 0.5))
	var r := Rect2(felt.get_center().x - 115, felt.get_center().y - 70, 230, 140)
	host.panel(r)
	host.txt_c(r.get_center().x, r.position.y + 10, "OUT OF CHIPS", "micro", host.MUTED)
	host.txt_c(r.get_center().x, r.position.y + 24, "%d tables cleared" % (table - 1), "strong", host.OCHRE)
	host.txt_c(r.get_center().x, r.position.y + 48, "Your deck: %d cards." % deck.size(), "label", host.INK)
	host.txt_c(r.get_center().x, r.position.y + 63, "A new best!" if new_best else "Best: %d" % int(host.best.get("cards", 0)), "label", host.TEAL)
	host.button("again", Rect2(r.position.x + 14, r.end.y - 32, 96, 20), "Play again", true)
	host.button("leave", Rect2(r.end.x - 110, r.end.y - 32, 96, 20), "Leave")
