extends SceneTree
# Put a full party through both hotel wings, afternoon trips and the
# first Grand Inspection. Use real furniture, walkers, stock and payment.
const H := preload("res://scripts/hotel.gd")
const RATE := 0.20
var game
var hotel
var checks := 0
var errors := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		if errors <= 12:
			push_error(label)


func place(id: String, at: Vector2i) -> void:
	var reason: String = game.place_blocked(id,at)
	check(reason.is_empty(), "%s %s %s" % [id,at,reason])
	if reason.is_empty():
		game.place_piece(id,at)


func furnish(start: Vector2i) -> void:
	for x in 7:
		place("hotel_door" if x == 3 else "hotel_wall", start+Vector2i(x,0))
		place("hotel_wall", start+Vector2i(x,7))
	for y in range(1,7):
		place("hotel_wall",start+Vector2i(0,y))
		place("hotel_wall",start+Vector2i(6,y))
	place("fine_guest_bed",start+Vector2i(1,4))
	place("guest_armchair",start+Vector2i(4,5))
	place("berry_rug",start+Vector2i(2,2))
	for x in [1,5]:
		place("potted_plant",start+Vector2i(x,2))
	for x in [1,2,4,5]:
		place("small_fern",start+Vector2i(x,1))
	place("small_fern",start+Vector2i(5,4))


func follow() -> void:
	game.minutes = 360.0
	hotel.people.refresh()
	var visitors: Array = hotel.people.walkers
	check(visitors.size()==15,"Show the first fifteen guests")
	var stops := {}
	var people := {}
	var places := {}
	var moves := 0
	var hops := 0
	var seen := {}
	for room in hotel.rooms():
		places[room.id] = room.places
	for g in hotel.guests:
		check(not people.has(g.name), "Unique guest "+g.name)
		people[g.name] = true
	for w in visitors:
		check(w.r.schedule.size()==8,"All daily stops for "+w.r.who)
		var record := {}
		for e in w.r.schedule:
			var key := [e[1],e[2],e[3]]
			check(not stops.has(key) or stops[key]==w.i,"Distinct stops "+str(key))
			stops[key] = w.i
		seen[w.i] = record
	while game.minutes < 23*60:
		for w in visitors:
			var r = w.r
			var area: String = r.area
			var tile: Vector2i = r.tile
			var old: Vector2 = r.position
			r.tick(RATE,game.minutes)
			if r.area!=area:
				hops += 1
				check(not game.pads_to(area,r.area).is_empty(), "Transfer via a real exit "+area+" / "+r.area)
			elif r.tile!=tile:
				moves += 1
				check((r.tile-tile).length_squared()==1 and r.position.distance_to(old)<10.0, "Cardinal steps without a jump "+r.who+" "+area+" "+str(tile)+" to "+str(r.tile))
			if r._settled:
				seen[w.i][r._entry] = true
		game.minutes += RATE/game.SECONDS_PER_GAME_MINUTE
	for w in visitors:
		var room: String = hotel.guests[w.i].room
		check(seen[w.i].size()==8,"Arrived at all stops "+w.r.who+" "+str(seen[w.i]))
		check(w.r.area=="hotel" and w.r._settled and places[room].has(w.r.tile),"Return to own room "+room)
	check(hops>0 and moves>0,"Guests visited the station")
	print("Day ",game.day," guest steps ",moves,", transfers ",hops,", stops ",stops.size())


func run() -> void:
	game = preload("res://main.tscn").instantiate()
	game.save_path = "user://guest_capacity_%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_process(false)
	game.story_flags["hotel_wing"] = true
	game._sync_hotel_wing()
	game._go_to("hotel",Vector2i(48,49),false)
	seed(91281)
	hotel = game.hotel
	hotel.stage = 1
	hotel.first_guests_day = 33
	hotel.rating = 5.0
	hotel.lunch_dish = H.TOP_DISH
	for wing in [0,60]:
		for y in [66,76]:
			for x in [8,17,26,35,44]:
				furnish(Vector2i(wing+x,y))
	var rooms: Array = hotel.rooms()
	check(rooms.size()==20 and hotel.bookings(rooms,5.0).size()==20, "Twenty open guest rooms")
	for room in rooms:
		check(hotel.grade(room).total>2.4, "Furnished room "+room.id)
	game.chests[H.PANTRY] = {H.TOP_DISH: 2000}
	game.day = 32
	var weekend := H.Register.forecast(hotel,rooms,game.chests[H.PANTRY])
	var cash: int = game.credits
	for day in range(33,37):
		game.day = day
		hotel.new_day()
		if day == 36:
			break
		check(hotel.guests.size()==20 and hotel.lunch_today.served==20, "Full house on day "+str(day))
		follow()
		hotel.night_pay()
		hotel.people.clear()
	check(game.credits-cash==weekend.pay and weekend.served==60, "Sixty paid guest nights")
	check(hotel.guests.is_empty() and hotel.guests_served==20, "Monday checkout")
	print("Capacity ",weekend)
	var verdict: int = hotel.inspection_day+3
	check(verdict>150,"Inspection scheduled")
	for day in range(37,verdict):
		game.day = day
		hotel.new_day()
		hotel.night_pay()
	check(hotel.inspector_days.size()==3 and not hotel.accredited,"Three days under review")
	var previous: int = hotel.base_pay()
	cash = game.credits
	game.day = verdict
	hotel.new_day()
	hotel.new_day()
	check(game.credits-cash==H.ACCREDITED_PURSE and hotel.accredited and hotel.inspections==1, "Accreditation paid once")
	check(hotel.base_pay()>previous and game._flag("hotel_accredited"), "New rate after accreditation")
	print("Day ",verdict," rating ",hotel.rating,", guests ",hotel.guests_served,", base room ",previous," to ",hotel.base_pay())
	game.queue_free()
	for i in 6:
		await process_frame
	print("Full hotel, ",checks," checks, ",errors," failures")
	quit(1 if errors else 0)
