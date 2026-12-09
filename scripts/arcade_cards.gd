extends RefCounted
# The Gloaming Table (9 Dec 2026), the right arcade cabinet in the community centre: blackjack as a roguelite in a
# Fae casino. Zachary: "a rouglite version of blackjack, you could unlock speels to change cards or give upgrades
# to the deck, make cards negative", then: "i want the black jack to be its own thing ... Fae casino ... you earn
# coins, you play 4 games a round at the end of a round you fight a 'boss dealer' with a special deck effect of card
# effcts for the house cards, end of each game you get a choice of rewards, and after each boss you go to a shop to
# spend coinds, we also need a liek balatro joker system", and: "most of the cards should be pure upside but add some
# special Fae cards that have an up and a down so you could build into it ... somthing like the taro card packs for
# the shop". Names, numbers and every text are Claude's placeholders.
#
# - A ROUND is four games against Fae dealers, then a boss. A GAME is one dealer: she has a stack of fairy gold, and
#   every hand you win takes your stake out of it. Empty it and the game is won. Run out of gold yourself and the
#   run is over. Stakes rise each round.
# - After each ordinary game you take one of three rewards (a spell, a charm, or gold). After the boss you get a
#   purse and visit the Moonlit Market: patrons and packs for sale, a reroll, and you can sell a patron back.
# - PATRONS are the jokers: small Fae who sit on your rail (five seats) and bend the rules while they're there. Most
#   are pure upside; the BARGAINS (red-edged) give more and take something back.
# - PACKS are the tarot packs: open one and keep one of three. Charm packs change a card in your deck (shadow, wild,
#   gilded, a court dye, a copy, or cut it); patron packs and spell packs give those.
# - Your cards come from YOUR deck. The four suits are the four courts: Spring, Summer, Autumn, Winter. A shadow
#   card counts minus its value; a wild card counts whatever gets you closest; a gilded card pays 2 gold in a win.
# - SPELLS, a few uses a game, during your turn: Flip, Redraw, Peek, Echo, Nudge, Ward.
# - BOSS dealers change how the house's cards work (BOSSES below).
# - Keys: H hit, S stand, D double, 1-4 spells (1-5 picks on the choice screens). Your best run is games won.
# Everything is drawn in straight lines. The scene behind the cards is art/arcade/gloaming_table.png (a stand-in
# from tools/dev/gloaming_table_art.py); without it the cards sit on the plain dark screen.
const RANKS := ["", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
const COURTS := ["Spring", "Summer", "Autumn", "Winter"]
const COURT_INK := ["#3f8a4a", "#c7742a", "#a4472f", "#3f6fa8"]
const START_GOLD := 12
const SEATS := 5
const SELL := 3
const SCENE := "res://art/arcade/gloaming_table.png"
const SPELLS := {
	"flip": ["Flip", "Turn your last card over: plus becomes minus, minus becomes plus."],
	"redraw": ["Redraw", "Put your last card back and draw another."],
	"peek": ["Peek", "See the next card in your deck."],
	"echo": ["Echo", "Take a copy of your last card."],
	"nudge": ["Nudge", "When the dealer stops, she takes one more card."],
	"ward": ["Ward", "If you lose this hand, it costs nothing."],
}
# id: [name, what it does, price, is it a bargain]
const PATRONS := {
	"magpie": ["Magpie", "+1 gold for each shadow card in a winning hand.", 6, false],
	"hare": ["Spring Hare", "+1 gold for each Spring card in a winning hand.", 5, false],
	"bee": ["Summer Bee", "A twenty-one on the deal pays double.", 5, false],
	"fox": ["Autumn Fox", "Ties count as wins.", 7, false],
	"owl": ["Winter Owl", "Your first lost hand each game costs nothing.", 6, false],
	"moth": ["Moth", "You bust over 22, not 21.", 8, false],
	"firefly": ["Firefly", "The dealer's hidden card is face up.", 8, false],
	"squirrel": ["Squirrel", "After each game, +1 gold for every 5 you hold (up to 5).", 6, false],
	"toad": ["Toad", "Five cards without busting wins the hand.", 6, false],
	"spider": ["Spider", "Every spell has one more use each game.", 7, false],
	"wren": ["Wren", "You can double on any number of cards.", 5, false],
	"mouse": ["Mouse", "Lost hands cost 1 gold less.", 5, false],
	"dragonfly": ["Dragonfly", "Winning on exactly 21 pays 3 gold more.", 6, false],
	"thorn": ["Thorn Sprite", "Wins pay double. Busts cost double.", 6, true],
	"wisp": ["Will-o'-Wisp", "Wins pay 2 gold more. All the dealer's cards are face down.", 5, true],
	"banshee": ["Banshee", "Shadow cards count double their minus.", 4, true],
	"kelpie": ["Kelpie", "You bust over 23. The dealer draws to 18.", 6, true],
	"pixie": ["Pixie Thief", "+3 gold at the start of each game. Lost hands cost 1 more.", 5, true],
	"redcap": ["Redcap", "Doubled wins pay triple. Doubling costs 1 gold.", 5, true],
}
# id: [the boss's name, what the house's cards do]
const BOSSES := {
	"thorn_queen": ["The Thorn Queen", "Each face card she draws costs you 1 gold."],
	"winter_king": ["The Winter King", "Your spells have one less use this game."],
	"glamourer": ["The Glamourer", "Both her cards are dealt face down."],
	"puck": ["Puck", "Once a hand, if he busts, he swaps his last card."],
	"moth_queen": ["The Moth Queen", "She only busts over 22."],
	"piper": ["The Piper", "The stakes are doubled."],
}
const DEALERS := ["Bramble", "Sorrel", "Nettle", "Fennel", "Tansy", "Yarrow", "Clover", "Juniper"]
const CHARMS := {
	"shadow": ["Shadow Ink", "Make a card a shadow: it counts minus its value."],
	"wild": ["Wild Bloom", "Make a card wild: it counts whatever gets you closest."],
	"gilt": ["Gilding", "Gild a card: it pays 2 gold in a winning hand."],
	"mirror": ["Mirror Dew", "Add a copy of a card to your deck."],
	"banish": ["Banishing Salt", "Cut a card out of your deck."],
	"dye0": ["Spring Dye", "Turn a card to the Spring court."],
	"dye1": ["Summer Dye", "Turn a card to the Summer court."],
	"dye2": ["Autumn Dye", "Turn a card to the Autumn court."],
	"dye3": ["Winter Dye", "Turn a card to the Winter court."],
}
const PACKS := {
	"charm": ["Charm pack", "Keep one of three charms and use it on a card in your deck.", 4],
	"patron": ["Patron pack", "Keep one of three patrons.", 6],
	"spell": ["Spell pack", "Keep one of three spells, or one more use of one you know.", 4],
}

var host
var rng := RandomNumberGenerator.new()
var scene: Texture2D = null
var deck: Array = []            # your deck: {"id", "rank", "suit", "neg", "star", "gilt"}
var spells := {}                # id -> uses a game
var charges := {}               # id -> uses left this game
var patrons: Array = []         # ids, in their seats
var gold := START_GOLD
var round_no := 1
var game_no := 1                # 1 to 4, then 5: the boss
var games_won := 0
var dealer_name := ""
var dealer_stack := 0
var boss := ""                  # this game's boss id, or ""
var bosses_met: Array = []
var phase := "deal"             # deal, turn, dealer, result, reward, pick, shop, pack, over
var pile: Array = []            # this hand's draw pile from your deck
var house: Array = []           # the dealer's plain deck for this hand
var mine: Array = []
var theirs: Array = []
var hidden := true              # the dealer's cards haven't been turned up yet
var stake := 0
var doubled := false
var warded := false
var nudged := false
var peeked := false
var owl_used := false
var puck_used := false
var message := ""
var queue: Array = []           # [seconds, action]: dealing and the dealer's turn play out one card at a time
var offers: Array = []          # the rewards after a game: "spell/<id>", "charm/<id>" or "gold"
var pick_kind := ""             # the charm being used
var pick_cards: Array = []      # the cards from your deck it may be used on
var after_pick := "game"        # where to go when the charm is used: the next "game" or back to the "shop"
var shop_items: Array = []      # {"kind": "patron" or "pack", "id", "price", "sold"}
var reroll_cost := 2
var sell_seat := -1             # the seat picked to sell from, in the shop
var pack_kind := ""
var pack_choices: Array = []
var new_best := false
var tip := ""                   # what the thing under the pointer does (shown in the side panel)
var clock := 0.0
var _uid := 0


func _init(h) -> void:
	host = h
	rng.randomize()
	if ResourceLoader.exists(SCENE):
		scene = load(SCENE)
	_fresh_run()


func hint() -> String:
	return "H HIT   S STAND   D DOUBLE   1-4 SPELLS   ESC LEAVE"


func _fresh_run() -> void:
	deck.clear()
	for suit in 4:
		for rank in range(1, 14):
			deck.append(_card(rank, suit))
	spells = {"flip": 1}
	patrons.clear()
	bosses_met.clear()
	gold = START_GOLD
	round_no = 1
	game_no = 1
	games_won = 0
	new_best = false
	_begin_game()


func _card(rank: int, suit: int, neg: bool = false, star: bool = false, gilt: bool = false) -> Dictionary:
	_uid += 1
	return {"id": _uid, "rank": rank, "suit": suit, "neg": neg, "star": star, "gilt": gilt}


func has(p: String) -> bool:
	return patrons.has(p)


func _rand(n: int) -> int:
	return rng.randi_range(0, n - 1)


# n different things from a list, in a random order.
func _some(from: Array, n: int) -> Array:
	var pool: Array = from.duplicate()
	var out: Array = []
	while out.size() < n and not pool.is_empty():
		var i := _rand(pool.size())
		out.append(pool[i])
		pool.remove_at(i)
	return out


# ---------------------------------------------------------------- counting
func _limit() -> int:               # the highest total you can hold without busting
	return 21 + (1 if has("moth") else 0) + (2 if has("kelpie") else 0)


func _dealer_limit() -> int:
	return 22 if boss == "moth_queen" else 21


func _dealer_stand() -> int:
	return 18 if has("kelpie") else 17


func _value(c: Dictionary) -> int:
	var r: int = int(c["rank"])
	var v: int = 1 if r == 1 else mini(r, 10)
	if bool(c["neg"]):
		return -v * (2 if has("banshee") else 1)
	return v


# A hand's total: aces count 11 if that doesn't go over lim, wild cards whatever gets closest to it.
func total(hand: Array, lim: int = 21) -> int:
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
		sum += clampi(lim - sum - (stars - 1 - i), 1, 11)
	if aces > 0 and sum + 10 <= lim:
		sum += 10
	return sum


func _my_total() -> int:
	return total(mine, _limit())


# ---------------------------------------------------------------- games and hands
func _begin_game() -> void:
	boss = ""
	if game_no >= 5:
		var left: Array = []
		for b in BOSSES:
			if not bosses_met.has(b):
				left.append(b)
		if left.is_empty():
			bosses_met.clear()
			left = BOSSES.keys()
		boss = str(left[_rand(left.size())])
		bosses_met.append(boss)
		dealer_name = str(BOSSES[boss][0])
		dealer_stack = 8 + 3 * round_no
	else:
		dealer_name = str(DEALERS[_rand(DEALERS.size())])
		dealer_stack = 4 + 2 * round_no
	charges = {}
	for id in spells:
		var uses: int = int(spells[id]) + (1 if has("spider") else 0) - (1 if boss == "winter_king" else 0)
		charges[id] = maxi(0, uses)
	owl_used = false
	if has("pixie"):
		gold += 3
	_deal()


func _stake() -> int:
	var s: int = 1 + round_no + (1 if game_no >= 5 else 0)
	return s * (2 if boss == "piper" else 1)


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
	stake = mini(_stake(), gold)
	doubled = false
	warded = false
	nudged = false
	peeked = false
	puck_used = false
	message = ""
	phase = "deal"
	queue = [[0.25, "p"], [0.25, "d"], [0.25, "p"], [0.25, "d"], [0.2, "check"]]


func _draw_mine() -> void:
	if pile.is_empty():
		pile = deck.duplicate(true)
		pile.shuffle()
	mine.append(pile.pop_back())
	host.sfx("page_turn", rng.randf_range(1.0, 1.15), -6.0)


func _draw_theirs() -> void:
	var c: Dictionary = house.pop_back()
	theirs.append(c)
	host.sfx("page_turn", rng.randf_range(0.85, 1.0), -6.0)
	if boss == "thorn_queen" and int(c["rank"]) >= 11 and gold > 0:
		gold -= 1
		message = "A thorn: -1 gold."
		host.sfx("hurt", 1.3, -10.0)


# Is the dealer's card i face down?
func _face_down(i: int) -> bool:
	if not hidden:
		return false
	if i == 1:
		return not has("firefly")
	return i == 0 and (boss == "glamourer" or has("wisp"))


func _run(action: String) -> void:
	match action:
		"p":
			_draw_mine()
		"d":
			_draw_theirs()
		"check":
			var me21: bool = _my_total() == 21
			var they21: bool = total(theirs, _dealer_limit()) == 21
			if me21 or they21:
				hidden = false
				if me21 and they21:
					_settle("win" if has("fox") else "push", "Both of you have twenty-one.")
				elif me21:
					_settle("win", "Twenty-one on the deal!", true)
				else:
					_settle("lose", "%s turns over twenty-one." % dealer_name)
			else:
				phase = "turn"
		"reveal":
			hidden = false
			host.sfx("page_turn", 0.8, -6.0)
			queue.append([0.45, "step"])
		"step":
			var dl := _dealer_limit()
			var t := total(theirs, dl)
			if t > dl:
				if boss == "puck" and not puck_used:
					puck_used = true
					theirs.pop_back()
					_draw_theirs()
					message = "Puck swaps his last card."
					queue.append([0.6, "step"])
				else:
					queue.append([0.35, "end"])
			elif t < _dealer_stand():
				_draw_theirs()
				queue.append([0.5, "step"])
			elif nudged:
				nudged = false
				_draw_theirs()
				message = "Nudge: one more card for the house."
				queue.append([0.5, "step"])
			else:
				queue.append([0.35, "end"])
		"end":
			_finish()


func _finish() -> void:
	var dl := _dealer_limit()
	var me := _my_total()
	var them := total(theirs, dl)
	if has("toad") and mine.size() >= 5:
		_settle("win", "Five cards: the Toad calls it.")
	elif them > dl:
		_settle("win", "%s busts with %d." % [dealer_name, them])
	elif me > them:
		_settle("win", "%d beats %d." % [me, them])
	elif me < them:
		_settle("lose", "%d loses to %d." % [me, them])
	elif has("fox"):
		_settle("win", "%d all. The Fox takes ties." % me)
	else:
		_settle("push", "%d all: a push." % me)


# how: "win", "push" or "lose". natural: a twenty-one on the deal. bust: you went over.
func _settle(how: String, why: String, natural: bool = false, bust: bool = false) -> void:
	phase = "result"
	hidden = false
	if how == "win":
		var base: int = stake
		if natural:
			base = stake * 2 if has("bee") else ceili(stake * 1.5)
		if doubled and has("redcap"):
			base = ceili(base * 1.5)
		if has("thorn"):
			base *= 2
		var bonus := 0
		for c in mine:
			if bool(c["gilt"]):
				bonus += 2
			if has("magpie") and bool(c["neg"]) and not bool(c["star"]):
				bonus += 1
			if has("hare") and int(c["suit"]) == 0 and not bool(c["star"]):
				bonus += 1
		if has("dragonfly") and _my_total() == 21:
			bonus += 3
		if has("wisp"):
			bonus += 2
		gold += base + bonus
		dealer_stack -= base
		message = "%s  +%d gold" % [why, base + bonus]
		host.sfx("coin")
	elif how == "lose":
		var cost: int = stake
		if bust and has("thorn"):
			cost *= 2
		if has("mouse"):
			cost = maxi(1, cost - 1)
		if has("pixie"):
			cost += 1
		if warded:
			message = "%s  The ward holds: it costs nothing." % why
			host.sfx("sh_shield", 1.1, -6.0)
		elif has("owl") and not owl_used:
			owl_used = true
			message = "%s  The Owl covers it." % why
			host.sfx("sh_shield", 1.1, -6.0)
		else:
			cost = mini(cost, gold)
			gold -= cost
			message = "%s  -%d gold" % [why, cost]
			host.sfx("deny")
	else:
		message = why
	if dealer_stack <= 0:
		dealer_stack = 0
		_game_won()
	elif gold <= 0:
		gold = 0
		phase = "over"
		new_best = host.record(games_won)
		host.sfx("lose_sting")


func _game_won() -> void:
	games_won += 1
	if has("squirrel"):
		gold += mini(5, int(gold / 5.0))
	host.sfx("level_up", 1.0, -4.0)
	if game_no >= 5:
		gold += 4 + 2 * round_no          # the boss's purse
		_enter_shop()
	else:
		_offer_rewards()


func _next_hand() -> void:
	if phase == "result":
		_deal()


# ---------------------------------------------------------------- your turn
func _bust_check() -> void:
	if _my_total() > _limit():
		_settle("lose", "Bust at %d." % _my_total(), false, true)


func _hit() -> void:
	if phase != "turn":
		return
	_draw_mine()
	peeked = false
	if _my_total() > _limit():
		_bust_check()
	elif has("toad") and mine.size() >= 5:
		_settle("win", "Five cards: the Toad calls it.")


func _stand() -> void:
	if phase != "turn":
		return
	phase = "dealer"
	queue.append([0.3, "reveal"])


func _can_double() -> bool:
	return phase == "turn" and (mine.size() == 2 or has("wren")) and not doubled \
		and gold >= stake * 2 + (1 if has("redcap") else 0)


func _double() -> void:
	if not _can_double():
		return
	if has("redcap"):
		gold -= 1
	stake *= 2
	doubled = true
	_draw_mine()
	if _my_total() > _limit():
		_bust_check()
	else:
		_stand()


func _cast(id: String) -> void:
	if phase != "turn" or int(charges.get(id, 0)) <= 0 or mine.is_empty():
		return
	match id:
		"flip":
			var c: Dictionary = mine[mine.size() - 1]
			c["neg"] = not bool(c["neg"])
		"redraw":
			mine.pop_back()
			_draw_mine()
		"peek":
			if pile.is_empty() or peeked:
				return
			peeked = true
		"echo":
			var last: Dictionary = mine[mine.size() - 1]
			mine.append(_card(int(last["rank"]), int(last["suit"]), bool(last["neg"]), bool(last["star"]), bool(last["gilt"])))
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
	_bust_check()


# ---------------------------------------------------------------- rewards, charms and packs
func _spell_pool() -> Array:
	var pool: Array = []
	for id in SPELLS:
		if spells.has(id) or spells.size() < 4:
			pool.append(id)
	return pool


func _offer_rewards() -> void:
	phase = "reward"
	offers.clear()
	var pool: Array = _spell_pool()
	offers.append("spell/" + str(pool[_rand(pool.size())]))
	offers.append("charm/" + str(CHARMS.keys()[_rand(CHARMS.size())]))
	offers.append("gold")


func _reward_gold() -> int:
	return 3 + round_no


# [what kind, its name, what it does] for a reward, a pack's choice or a shop item.
func _describe(o: String) -> Array:
	if o.begins_with("spell/"):
		var id := o.substr(6)
		return ["SPELL", str(SPELLS[id][0]), str(SPELLS[id][1]) + (" One more use a game." if spells.has(id) else "")]
	if o.begins_with("charm/"):
		var id := o.substr(6)
		return ["CHARM", str(CHARMS[id][0]), str(CHARMS[id][1])]
	if o.begins_with("patron/"):
		var id := o.substr(7)
		return ["BARGAIN" if bool(PATRONS[id][3]) else "PATRON", str(PATRONS[id][0]), str(PATRONS[id][1])]
	if o.begins_with("pack/"):
		var id := o.substr(5)
		return ["PACK", str(PACKS[id][0]), str(PACKS[id][1])]
	return ["FAIRY GOLD", "A purse", "Take %d gold." % _reward_gold()]


func _take_reward(i: int) -> void:
	if phase != "reward" or i < 0 or i >= offers.size():
		return
	var o: String = offers[i]
	host.sfx("perk_pick")
	if o.begins_with("spell/"):
		_learn(o.substr(6))
		_next_game()
	elif o.begins_with("charm/"):
		_use_charm(o.substr(6), "game")
	else:
		gold += _reward_gold()
		_next_game()


func _learn(id: String) -> void:
	spells[id] = int(spells.get(id, 0)) + 1


# A charm is used at once: five cards from your deck it can work on are laid out, and you pick one.
func _use_charm(id: String, then: String) -> void:
	after_pick = then
	pick_kind = id
	var pool: Array = []
	for c in deck:
		var ok := true
		match id:
			"shadow": ok = not bool(c["neg"]) and not bool(c["star"])
			"wild": ok = not bool(c["star"])
			"gilt": ok = not bool(c["gilt"])
			"banish": ok = deck.size() > 20
			"dye0", "dye1", "dye2", "dye3": ok = int(c["suit"]) != id.substr(3).to_int() and not bool(c["star"])
		if ok:
			pool.append(c)
	pick_cards = _some(pool, 5)
	if pick_cards.is_empty():
		_after_pick()
	else:
		phase = "pick"


func _pick(i: int) -> void:
	if phase != "pick" or i < 0 or i >= pick_cards.size():
		return
	var c: Dictionary = pick_cards[i]          # (the deck's own card, not a copy)
	match pick_kind:
		"shadow": c["neg"] = true
		"wild": c["star"] = true
		"gilt": c["gilt"] = true
		"mirror": deck.append(_card(int(c["rank"]), int(c["suit"]), bool(c["neg"]), bool(c["star"]), bool(c["gilt"])))
		"banish":
			for k in deck.size():
				if int(deck[k]["id"]) == int(c["id"]):
					deck.remove_at(k)
					break
		_: c["suit"] = pick_kind.substr(3).to_int()
	host.sfx("relic_place", 1.0, -4.0)
	_after_pick()


func _after_pick() -> void:
	if after_pick == "shop":
		phase = "shop"
	else:
		_next_game()


func _next_game() -> void:
	game_no += 1
	_begin_game()


# ---------------------------------------------------------------- the Moonlit Market
func _enter_shop() -> void:
	reroll_cost = 2
	sell_seat = -1
	_stock()
	phase = "shop"


func _unowned() -> Array:
	var out: Array = []
	for id in PATRONS:
		if not patrons.has(id):
			out.append(id)
	return out


func _stock() -> void:
	shop_items.clear()
	for id in _some(_unowned(), 2):
		shop_items.append({"kind": "patron", "id": id, "price": int(PATRONS[id][2]), "sold": false})
	for k in 2:
		var id: String = str(PACKS.keys()[_rand(PACKS.size())])
		shop_items.append({"kind": "pack", "id": id, "price": int(PACKS[id][2]), "sold": false})


func _can_buy(item: Dictionary) -> bool:
	if bool(item["sold"]) or gold < int(item["price"]):
		return false
	return str(item["kind"]) != "patron" or patrons.size() < SEATS


func _buy(i: int) -> void:
	if phase != "shop" or i < 0 or i >= shop_items.size() or not _can_buy(shop_items[i]):
		return
	var item: Dictionary = shop_items[i]
	gold -= int(item["price"])
	item["sold"] = true
	host.sfx("coin")
	if str(item["kind"]) == "patron":
		patrons.append(str(item["id"]))
	else:
		_open_pack(str(item["id"]))


func _open_pack(id: String) -> void:
	pack_kind = id
	pack_choices.clear()
	match id:
		"charm":
			for c in _some(CHARMS.keys(), 3):
				pack_choices.append("charm/" + str(c))
		"patron":
			for p in _some(_unowned(), 3):
				pack_choices.append("patron/" + str(p))
		_:
			for s in _some(_spell_pool(), 3):
				pack_choices.append("spell/" + str(s))
	phase = "pack"
	host.sfx("letter_open")


func _pack_pick(i: int) -> void:
	if phase != "pack" or i < 0 or i >= pack_choices.size():
		return
	var o: String = pack_choices[i]
	if o.begins_with("patron/"):
		if patrons.size() >= SEATS:
			return
		patrons.append(o.substr(7))
		phase = "shop"
	elif o.begins_with("spell/"):
		_learn(o.substr(6))
		phase = "shop"
	else:
		_use_charm(o.substr(6), "shop")
	host.sfx("perk_pick")


func _reroll() -> void:
	if phase != "shop" or gold < reroll_cost:
		return
	gold -= reroll_cost
	reroll_cost += 1
	_stock()


func _sell() -> void:
	if phase != "shop" or sell_seat < 0 or sell_seat >= patrons.size():
		return
	patrons.remove_at(sell_seat)
	sell_seat = -1
	gold += SELL
	host.sfx("coin")


func _leave_shop() -> void:
	if phase != "shop":
		return
	round_no += 1
	game_no = 1
	_begin_game()


# ---------------------------------------------------------------- each frame and input
func update(delta: float) -> void:
	clock += delta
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
	elif id == "next": _next_hand()
	elif id.begins_with("cast/"): _cast(id.substr(5))
	elif id.begins_with("offer/"): _take_reward(id.substr(6).to_int())
	elif id.begins_with("pick/"): _pick(id.substr(5).to_int())
	elif id.begins_with("buy/"): _buy(id.substr(4).to_int())
	elif id.begins_with("pack/"): _pack_pick(id.substr(5).to_int())
	elif id == "skip": phase = "shop"
	elif id == "reroll": _reroll()
	elif id == "sell": _sell()
	elif id == "leave_shop": _leave_shop()
	elif id.begins_with("seat/"):
		if phase == "shop":
			var k := id.substr(5).to_int()
			sell_seat = -1 if sell_seat == k else k
	elif id == "again": _fresh_run()
	elif id == "leave": host.hide_game()


func click() -> void:
	if phase == "result":
		_next_hand()


func cancel() -> void:
	host.hide_game()


func key(code: int) -> void:
	match code:
		KEY_H: _hit()
		KEY_S: _stand()
		KEY_D: _double()
		KEY_SPACE, KEY_ENTER:
			if phase == "result": _next_hand()
			elif phase == "over": _fresh_run()
	if code >= KEY_1 and code <= KEY_5:
		var i := code - KEY_1
		if phase == "turn" and i < spells.size():
			_cast(str(spells.keys()[i]))
		elif phase == "reward":
			_take_reward(i)
		elif phase == "pick":
			_pick(i)
		elif phase == "pack":
			_pack_pick(i)
		elif phase == "shop":
			_buy(i)


# ---------------------------------------------------------------- drawing
func draw(area: Rect2) -> void:
	var cv: CanvasItem = host.canvas
	tip = ""
	var side := 150.0
	var felt := Rect2(area.position.x + 2, area.position.y + 2, area.size.x - side - 14, area.size.y - 4)
	if scene != null:
		cv.draw_rect(felt.grow(2), Color("#0d0a18"))
		cv.draw_rect(felt.grow(1), host.EDGE)
		cv.draw_texture_rect(scene, felt, false)
		_fireflies(felt)
	else:
		host.scope(felt)
	var mid := felt.get_center().x
	# who you're playing, along the top
	cv.draw_rect(Rect2(felt.position, Vector2(felt.size.x, 27 if boss != "" else 15)), Color(0.04, 0.03, 0.09, 0.72))
	var who := "ROUND %d   GAME %d OF 5   %s" % [round_no, game_no, dealer_name.to_upper()]
	host.txt(Vector2(felt.position.x + 8, felt.position.y + 1), who, "micro", host.GOLD if boss != "" else host.SCREEN_TEXT)
	var stack := "HER GOLD %d" % dealer_stack
	host.txt(Vector2(felt.end.x - 8 - host.width(stack, "micro"), felt.position.y + 1), stack, "micro", host.GOLD)
	if boss != "":
		host.txt(Vector2(felt.position.x + 8, felt.position.y + 12), "House rule: " + str(BOSSES[boss][1]), "label", host.COPPER_LIT)
	# the dealer's cards, on the felt in front of her
	var dy := felt.position.y + 138
	var dx := mid - (theirs.size() * 34 - 4) / 2.0
	for i in theirs.size():
		_draw_card(theirs[i], Vector2(dx + i * 34, dy), _face_down(i))
	if not theirs.is_empty():
		var shown := "?" if hidden else str(total(theirs, _dealer_limit()))
		_tag(Vector2(dx + theirs.size() * 34 + 4, dy + 14), shown, host.SCREEN_TEXT)
	if message != "":
		var mw: float = host.width(message, "label") + 16
		cv.draw_rect(Rect2(mid - mw / 2.0, felt.position.y + 187, mw, 17), Color(0.04, 0.03, 0.09, 0.8))
		host.txt_c(mid, felt.position.y + 188, message, "label", host.IVORY)
	# your cards
	var py := felt.end.y - 108
	var px := mid - (mine.size() * 34 - 4) / 2.0
	for i in mine.size():
		_draw_card(mine[i], Vector2(px + i * 34, py), false)
	if not mine.is_empty():
		var t := _my_total()
		_tag(Vector2(px + mine.size() * 34 + 4, py + 14), str(t), host.RED if t > _limit() else host.GOLD)
		var bet := "STAKE %d%s" % [stake, "   WARDED" if warded else ""]
		_tag(Vector2(px - 12 - host.width(bet, "micro"), py + 14), bet, host.SCREEN_TEXT)
	var by := felt.end.y - 30
	var bx := felt.position.x + 10
	if phase == "turn":
		host.button("hit", Rect2(bx, by, 62, 20), "Hit  H", true)
		host.button("stand", Rect2(bx + 66, by, 66, 20), "Stand  S")
		host.button("double", Rect2(bx + 136, by, 74, 20), "Double  D", false, _can_double())
	elif phase == "result":
		host.button("next", Rect2(bx, by, 100, 20), "Next hand", true)
	var panel := Rect2(felt.end.x + 12, area.position.y, side, area.size.y)
	_draw_side(panel)
	match phase:
		"reward": _draw_choices(felt, "%s IS OUT OF GOLD" % dealer_name.to_upper(), "TAKE ONE BEFORE THE NEXT GAME", offers, "offer", "Take it", false)
		"pack": _draw_choices(felt, str(PACKS[pack_kind][0]).to_upper(), "KEEP ONE", pack_choices, "pack", "Keep it", true)
		"pick": _draw_pick(felt)
		"shop": _draw_shop(felt)
		"over": _draw_over(felt)
	_draw_seats(felt)
	if tip != "":
		host.wrap(Vector2(panel.position.x + 9, panel.end.y - 84), side - 18, tip, "label", host.INK, 12.0)


# A small dark plate with a number or a word on it, so it reads over the felt.
func _tag(at: Vector2, s: String, col: Color) -> void:
	var w: float = host.width(s, "micro") + 8
	host.canvas.draw_rect(Rect2(at.x, at.y, w, 13), Color(0.04, 0.03, 0.09, 0.78))
	host.txt(Vector2(at.x + 4, at.y), s, "micro", col)


func _fireflies(felt: Rect2) -> void:
	for k in 9:
		var t := clock * (0.25 + 0.04 * k) + k * 1.7
		var p := Vector2(felt.position.x + 30 + fposmod(k * 53.0 + sin(t) * 26.0, felt.size.x - 60), felt.position.y + 34 + fposmod(k * 23.0 + cos(t * 1.3) * 14.0, 84.0))
		var a := 0.35 + 0.65 * absf(sin(t * 2.1))
		host.dot(p, 1.5, Color(0.75, 1.0, 0.72, a))


func _draw_card(c: Dictionary, at: Vector2, face_down: bool = false) -> void:
	var cv: CanvasItem = host.canvas
	var r := Rect2(at, Vector2(30, 42))
	cv.draw_colored_polygon(host.cut_rect(Rect2(at + Vector2(1, 2), r.size), 3), Color(0, 0, 0, 0.35))      # its shadow on the felt
	cv.draw_colored_polygon(host.cut_rect(r.grow(1), 3), Color("#150f24"))
	if face_down:
		cv.draw_colored_polygon(host.cut_rect(r, 3), Color("#4a2f7a"))
		cv.draw_rect(Rect2(at + Vector2(4, 4), Vector2(22, 34)), Color("#8f6fd0"), false, 1.0)
		_suit(1, r.get_center(), 8.0, Color("#f0cc60"))
		return
	var neg: bool = bool(c["neg"])
	var star: bool = bool(c["star"])
	var face := Color("#f2efe7")
	if star:
		face = Color("#f7ecc9")
	elif neg:
		face = Color("#2a2238")
	cv.draw_colored_polygon(host.cut_rect(r, 3), face)
	if bool(c["gilt"]) or star:
		var edge: PackedVector2Array = host.cut_rect(r.grow(-1), 3)
		edge.append(edge[0])
		cv.draw_polyline(edge, Color("#d8aa3f"), 1.0)
	if star:
		_suit(1, r.get_center() + Vector2(0, 4), 9.0, Color("#d8aa3f"))
		host.txt(at + Vector2(4, 2), "WILD", "micro", Color("#a45736"))
		return
	var col := Color(str(COURT_INK[int(c["suit"])]))
	if neg:
		col = col.lightened(0.45)
	var label: String = ("-" if neg else "") + str(RANKS[int(c["rank"])])
	host.txt(at + Vector2(3, 1), label, "strong", col)
	_suit(int(c["suit"]), r.get_center() + Vector2(2, 7), 6.0, col)


# The four courts, all straight lines: a Spring leaf, a Summer sun, an Autumn leaf, a Winter crystal.
func _suit(s: int, c: Vector2, k: float, col: Color) -> void:
	var cv: CanvasItem = host.canvas
	match s:
		0: cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k * 0.75, 0), c + Vector2(0, k), c + Vector2(-k * 0.75, 0)]), col)
		1:
			var q := k * 0.3
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(q, -q), c + Vector2(k, 0), c + Vector2(q, q),
				c + Vector2(0, k), c + Vector2(-q, q), c + Vector2(-k, 0), c + Vector2(-q, -q)]), col)
		2: cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k, k * 0.8), c + Vector2(-k, k * 0.8)]), col)
		_:
			var h := k * 0.5
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-h, -k), c + Vector2(h, -k), c + Vector2(k, 0), c + Vector2(h, k),
				c + Vector2(-h, k), c + Vector2(-k, 0)]), col)


# Your patrons on the rail: five seats, bottom right. A bargain has a red edge. In the market, click one to sell it.
func _draw_seats(felt: Rect2) -> void:
	var cv: CanvasItem = host.canvas
	var x0 := felt.end.x - 10 - SEATS * 27 + 3
	var y := felt.end.y - 32
	for i in SEATS:
		var r := Rect2(x0 + i * 27, y, 24, 24)
		if i >= patrons.size():
			cv.draw_colored_polygon(host.cut_rect(r, 4), Color(0.04, 0.03, 0.09, 0.55))
			continue
		var id: String = patrons[i]
		var bargain: bool = bool(PATRONS[id][3])
		var seat_id := "seat/%d" % i
		host.hits.append([seat_id, r, true])
		cv.draw_colored_polygon(host.cut_rect(r, 4), host.RED if bargain else host.GOLD)
		cv.draw_colored_polygon(host.cut_rect(r.grow(-1), 3), host.PANEL_HOVER if (host.hover == seat_id or sell_seat == i) else host.PANEL)
		host.txt_c(r.get_center().x, r.position.y + 5, str(PATRONS[id][0]).substr(0, 3).to_upper(), "micro", host.RED if bargain else host.GOLD)
		if host.hover == seat_id:
			tip = "%s: %s" % [PATRONS[id][0], PATRONS[id][1]]


func _draw_side(p: Rect2) -> void:
	host.panel(p)
	var x := p.position.x + 9
	var y := p.position.y + 8
	host.txt(Vector2(x, y), "FAIRY GOLD", "micro", host.MUTED)
	host.txt(Vector2(x, y + 9), str(gold), "strong", host.GOLD)
	host.txt(Vector2(x + 74, y), "GAMES WON", "micro", host.MUTED)
	host.txt(Vector2(x + 74, y + 9), str(games_won), "strong", host.INK)
	y += 34
	var negs := 0
	var stars := 0
	var gilts := 0
	for c in deck:
		if bool(c["neg"]): negs += 1
		if bool(c["star"]): stars += 1
		if bool(c["gilt"]): gilts += 1
	host.txt(Vector2(x, y), "DECK %d CARDS" % deck.size(), "micro", host.MUTED)
	host.txt(Vector2(x, y + 10), "SHADOW %d  WILD %d  GILT %d" % [negs, stars, gilts], "micro", host.MUTED)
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
		var cast_id := "cast/" + str(id)
		host.button(cast_id, Rect2(x, y, p.size.x - 18, 18), "%d  %s  %d" % [i + 1, SPELLS[id][0], left], false, phase == "turn" and left > 0)
		if host.hover == cast_id:
			tip = str(SPELLS[id][1])
		y += 22
		i += 1
	host.txt(Vector2(x, p.end.y - 18), "BEST  %d GAMES" % int(host.best.get("cards", 0)), "micro", host.TEAL)


# One of the choice tiles: what kind of thing, its name, what it does, and a button.
func _tile(r: Rect2, n: int, o: String, btn_id: String, btn: String, can: bool) -> void:
	var d: Array = _describe(o)
	var lit: bool = host.hover == btn_id and can
	host.panel(r, lit)
	host.txt(Vector2(r.position.x + 7, r.position.y + 6), "%d  %s" % [n, d[0]], "micro", host.RED if str(d[0]) == "BARGAIN" else host.OCHRE)
	var y: float = host.wrap(Vector2(r.position.x + 7, r.position.y + 18), r.size.x - 14, str(d[1]), "strong", host.INK, 15.0)
	host.wrap(Vector2(r.position.x + 7, y + 4), r.size.x - 14, str(d[2]), "label", host.MUTED, 12.0)
	host.button(btn_id, Rect2(r.position.x + 7, r.end.y - 27, r.size.x - 14, 20), btn, lit, can)


func _dim(felt: Rect2, title: String, sub: String) -> void:
	host.canvas.draw_rect(felt, Color(0.04, 0.03, 0.09, 0.78))
	host.txt_c(felt.get_center().x, felt.position.y + 12, title, "strong", host.GOLD)
	host.txt_c(felt.get_center().x, felt.position.y + 31, sub, "micro", host.SCREEN_TEXT)


func _draw_choices(felt: Rect2, title: String, sub: String, list: Array, prefix: String, btn: String, skip: bool) -> void:
	_dim(felt, title, sub)
	var w := 132.0
	var x0 := felt.get_center().x - (w * list.size() + 8 * (list.size() - 1)) / 2.0
	for i in list.size():
		var o: String = list[i]
		var can: bool = not (o.begins_with("patron/") and patrons.size() >= SEATS)
		_tile(Rect2(x0 + i * (w + 8), felt.position.y + 50, w, 160), i + 1, o, "%s/%d" % [prefix, i], btn, can)
	if list.is_empty():
		host.txt_c(felt.get_center().x, felt.position.y + 110, "Nothing left to offer.", "label", host.SCREEN_TEXT)
	if skip:
		host.button("skip", Rect2(felt.get_center().x - 40, felt.position.y + 222, 80, 20), "Skip")


func _draw_pick(felt: Rect2) -> void:
	_dim(felt, str(CHARMS[pick_kind][0]).to_upper(), str(CHARMS[pick_kind][1]).to_upper())
	var x0 := felt.get_center().x - (pick_cards.size() * 56 - 26) / 2.0
	for i in pick_cards.size():
		var at := Vector2(x0 + i * 56, felt.position.y + 90)
		_draw_card(pick_cards[i], at)
		var c: Dictionary = pick_cards[i]
		if not bool(c["star"]):
			host.txt_c(at.x + 15, at.y + 46, str(COURTS[int(c["suit"])]).to_upper(), "micro", host.SCREEN_TEXT)
		host.button("pick/%d" % i, Rect2(at.x - 5, at.y + 62, 40, 18), "%d" % (i + 1), host.hover == "pick/%d" % i)


func _draw_shop(felt: Rect2) -> void:
	_dim(felt, "THE MOONLIT MARKET", "ROUND %d IS WON. SPEND YOUR FAIRY GOLD." % round_no)
	var w := 108.0
	var x0 := felt.get_center().x - (w * shop_items.size() + 6 * (shop_items.size() - 1)) / 2.0
	for i in shop_items.size():
		var item: Dictionary = shop_items[i]
		var r := Rect2(x0 + i * (w + 6), felt.position.y + 46, w, 164)
		if bool(item["sold"]):
			host.canvas.draw_colored_polygon(host.cut_rect(r, 4), Color(0.04, 0.03, 0.09, 0.6))
			host.txt_c(r.get_center().x, r.get_center().y - 6, "SOLD", "micro", host.MUTED)
			continue
		_tile(r, i + 1, "%s/%s" % [item["kind"], item["id"]], "buy/%d" % i, "Buy  %d" % int(item["price"]), _can_buy(item))
	var y := felt.position.y + 220
	var x := felt.position.x + 14
	host.button("reroll", Rect2(x, y, 86, 20), "Reroll  %d" % reroll_cost, false, gold >= reroll_cost)
	if sell_seat >= 0 and sell_seat < patrons.size():
		host.button("sell", Rect2(x + 92, y, 170, 20), "Sell %s  +%d" % [PATRONS[patrons[sell_seat]][0], SELL])
	else:
		host.txt(Vector2(x + 96, y + 4), "CLICK A PATRON ON YOUR RAIL TO SELL IT" if not patrons.is_empty() else "%d OF %d SEATS TAKEN" % [patrons.size(), SEATS], "micro", host.SCREEN_TEXT)
	host.button("leave_shop", Rect2(felt.end.x - 14 - 96, y, 96, 20), "Next round", true)


func _draw_over(felt: Rect2) -> void:
	host.canvas.draw_rect(felt, Color(0.04, 0.03, 0.09, 0.78))
	var r := Rect2(felt.get_center().x - 120, felt.get_center().y - 72, 240, 144)
	host.panel(r)
	host.txt_c(r.get_center().x, r.position.y + 10, "OUT OF FAIRY GOLD", "micro", host.MUTED)
	host.txt_c(r.get_center().x, r.position.y + 24, "%d games won" % games_won, "strong", host.GOLD)
	host.txt_c(r.get_center().x, r.position.y + 48, "You reached round %d, game %d." % [round_no, game_no], "label", host.INK)
	host.txt_c(r.get_center().x, r.position.y + 63, "A new best!" if new_best else "Best: %d" % int(host.best.get("cards", 0)), "label", host.TEAL)
	host.button("again", Rect2(r.position.x + 14, r.end.y - 32, 100, 20), "Play again", true)
	host.button("leave", Rect2(r.end.x - 114, r.end.y - 32, 100, 20), "Leave")
