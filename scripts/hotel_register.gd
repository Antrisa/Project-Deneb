extends RefCounted
## A quote and a real stay use the same nightly charges and rating changes.
## The forecast touches copies of the rooms and pantry only. Morning meals
## and their prices are fixed before the player can change tomorrow's menu.

const Shop = preload("res://scripts/shop_data.gd")


static func room_pay(hotel, guest: Dictionary, rate: int) -> int:
	if not guest.get("usable", true):
		return 0
	var finish := clampf(float(guest.get("room_stars", 0.0)) / hotel.ROOM_MAX, 0.0, 1.0)
	var mood: String = guest.get("mood", "Neutral")
	return roundi(rate * lerpf(0.60, 1.0, finish) * float(hotel.MOOD_PAY[mood]))


static func menu_price(hotel, dish: String) -> int:
	# A served plate has a value even if it didn't change a mood tier.
	# The ticket follows the menu, not the price of the fish in the pot.
	var stars: float = hotel.lunch_score(dish)
	return roundi(0.75 * Shop.value(dish) + 28.0 * stars) if stars > 0.0 else 0


static func bill(hotel, party: Array, lunch: Dictionary, stars: float) -> Dictionary:
	var moods := {"Angry": 0, "Neutral": 0, "Happy": 0, "Ecstatic": 0}
	var rent := 0
	var change := 0.0
	var rate: int = hotel.base_pay(stars)
	for guest in party:
		var mood: String = guest.mood
		moods[mood] += 1
		rent += room_pay(hotel, guest, rate)
		change += float(hotel.MOOD_RATING[mood])
	var served := int(lunch.get("served", 0))
	var plate := int(lunch.get("price", menu_price(hotel, str(lunch.get("dish", "")))))
	var meals := served * plate
	var after := clampf(stars + change / maxi(1,party.size()), 1.0, 5.0)
	return {"pay": rent + meals, "rooms": rent, "meals": meals, "stock": int(lunch.get("stock", 0)),
		"served": served, "short": int(lunch.get("short", 0)), "moods": moods,
		"from": stars, "to": after, "count": party.size()}


static func add(totals: Dictionary, invoice: Dictionary) -> void:
	for key in ["pay","rooms","meals","stock","served","short"]:
		totals[key] = int(totals.get(key,0)) + int(invoice[key])
	totals["to"] = invoice.to


# Forecast from the current evening through checkout. Today's lunch has
# already happened. Never deduct its ingredients from the pantry twice.
static func forecast(hotel, list: Array, pantry: Dictionary) -> Dictionary:
	var stars: float = hotel.rating
	var active: bool = not hotel.guests.is_empty()
	var weekday := (int(hotel.world.day)-1) % 7
	var dates := 7 - weekday if active else 3
	var party: Array = hotel.guests.duplicate(true) if active else hotel.bookings(list, stars)
	if hotel.stage == 0:
		party.clear()
	var remaining := pantry.duplicate()
	var grade_book: Dictionary = hotel.room_scores(list)
	var fun: float = hotel.activity_stars()
	var total := {"guests":party.size(), "nights":dates, "active":active, "today":0, "to":stars}
	for i in dates:
		var service: Dictionary
		if i == 0 and active:
			service = hotel.lunch_today
		else:
			service = hotel.serve(party, grade_book, remaining, fun)
		var invoice := bill(hotel, party, service, stars)
		if i == 0:
			total.today = invoice.pay
		add(total,invoice)
		stars = invoice.to
	return total


# Keep the same seven rows as a single page of the standard datapad.
static func income(hotel, list: Array, ready: int) -> Array:
	var pantry: Dictionary = hotel.world.chest_items(hotel.PANTRY)
	var estimate := forecast(hotel, list, pantry)
	var pay := int(estimate.pay)
	var next: bool = not estimate.active
	var count := int(estimate.guests)
	var nights := int(estimate.nights)
	var selling := int(estimate.stock)
	var served := int(estimate.served)
	var missing := int(estimate.short)
	var demand: int = hotel.guests_for(hotel.rating)
	var title := "Weekend estimate" if next else "Through checkout"
	var when := "Friday through Sunday with the current rooms and menu" if next else "Tonight through Sunday with the current rooms and menu"
	if not next and nights == 1:
		when = "Tonight only. Guests leave after settling their bill."
	var arrival := "Demand for %d rooms, %d open" % [demand, ready]
	if not next:
		arrival = "Changes to open rooms apply next Friday"
	elif not hotel.stage:
		arrival = "S.A.R.A. will call when the line opens"
	elif not ready:
		arrival = "Build a room and leave a clear route to the bed"
	elif demand > ready:
		arrival = "%d waiting for rooms. Open more by Thursday" % (demand-ready)
	var food := "Enough in the pantry for every lunch"
	if not (served + missing):
		food = "Set the menu on the Lunch tab"
	elif missing > 0:
		food = "%d served or stocked, %d on rations" % [served, missing]
	var paid := 0
	for night in hotel.receipts:
		paid += int(night.pay)
	var history := "No nights settled yet"
	if not hotel.receipts.is_empty():
		var receipt: Dictionary = hotel.receipts.back()
		history = "Latest payment included %d for rooms and %d for lunch" % [int(receipt.rooms), int(receipt.meals)]
	var rate := "First night" if next else "Tonight"
	var comparison := "Food would ship for %d. This is the difference." % selling
	var margin := "%+d scrip" % (pay-selling)
	if estimate.active and int(hotel.lunch_today.get("served",0)) > 0 and not hotel.lunch_today.has("stock"):
		comparison = "This save has no ingredient record for today"
		margin = "Unknown"
	return [
		["guest_bed",title, when, "%d scrip" % pay, []],
		["hotel_door","%d booked   /   %d night%s" % [count, nights, "" if nights == 1 else "s"], arrival,
			"%s  %d" % [rate, int(estimate.today)], []],
		["fine_guest_bed","Room charges","Better furnishings and happier guests raise the rate", "%d" % int(estimate.rooms), []],
		["ration" if hotel.lunch_dish == "" else hotel.lunch_dish, "Meal charges",food,"%d" % int(estimate.meals),[]],
		["moon_wheat","Compared with shipping",comparison,margin,[]],
		["potted_plant","Rating at checkout", "Now %.2f stars. Base room rate %d" % [hotel.rating, hotel.base_pay()],
			"%.2f stars" % float(estimate.to),[], [estimate.to,5]],
		["guest_armchair", "Weekend paid so far" if not next else "Last weekend paid",history,"%d scrip" % paid,[]],
	]
