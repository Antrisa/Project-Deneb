extends SceneTree
# Build two furnished rentals and an inaccessible room from raw materials.
# Test Thursday's estimate through the weekend, including a new process
# state, using the real shop buttons, daily settlement and save loader.

const Hotel := preload("res://scripts/hotel.gd")
const Register := preload("res://scripts/hotel_register.gd")
const Shop := preload("res://scripts/shop_data.gd")
const STEW := "mess_hall_stew"

var game
var h
var pad
var builder
var file := "user://hotel_bookings_%d.cfg" % Time.get_ticks_usec()
var failures: Array[String] = []
var checks := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error(label)


func start() -> void:
	game = preload("res://main.tscn").instantiate()
	game.night_events.enabled = false     # no surprises in a count of days
	game.save_path = file
	root.add_child(game)
	await process_frame
	for menu in [game.title,game.creator]:
		menu.open = false
		menu.visible = false
	game.creator.first_time = false
	game.welcomed = true
	game.me.sleeping = false
	h = game.hotel
	pad = game.datapad.pad
	builder = game.hotel_builder
	game._go_to("hotel",Vector2i(48,49),false)


func close() -> void:
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game.queue_free()
	for frame in 6:
		await process_frame


func plan_box(origin: Vector2i, size: Vector2i, door: int) -> void:
	for y in size.y+2:
		for x in size.x+2:
			if x in [0, size.x+1] or y in [0, size.y+1]:
				var what := "hotel_door" if x==door and y==0 else "hotel_wall"
				var tile := origin+Vector2i(x,y)
				check(game.place_blocked(what,tile).is_empty(), what+" "+str(tile))
				h.plan[tile] = what


func fit(id: String, x: int, y: int) -> void:
	builder.piece = id
	var tile := Vector2i(x,y)
	check(game.place_blocked(id,tile).is_empty() and builder._can_make(id), str(tile)+id)
	var count: int = game.placed.size()
	builder._place(tile)
	check(game.placed.size()==count+1,"Place "+id)


func make_rooms() -> void:
	game.chests[Hotel.DESK_STORE] = {"brick":120,"hide":25,"iron_bar":30,"copper_bar":15,
		"glass_pane":12,"steel_bar":8,"chitin":20,"moon_wheat":15,"aluminium_bar":8}
	game.shops.open("Hotel")
	game._give("moon_wheat_gold",1)
	game.chests[Hotel.DESK_STORE]["moon_wheat_silver"] = 1
	pad._activate("shop/build/plan")
	check(builder.open and builder.blueprint, "Build from the desk")
	plan_box(Vector2i(11,66), Vector2i(5,6), 3)
	plan_box(Vector2i(19,66), Vector2i(5,6), 3)
	plan_box(Vector2i(27,66), Vector2i(2,3), 1)
	check(h.rooms(true).size()==3 and h.rooms().is_empty(),"No bookings against blueprints")
	builder._build_plan()
	check(h.plan.is_empty(),"Plans committed")
	builder.blueprint = false
	fit("guest_bed",12,67)
	fit("bedside_lamp",16,67)
	fit("berry_rug",13,70)
	fit("potted_plant",16,71)
	fit("fine_guest_bed",20,70)
	fit("guest_armchair",23,71)
	fit("berry_rug",21,68)
	fit("bedside_lamp",24,67)
	fit("potted_plant",20,67)
	fit("guest_bed",28,67)
	check(game._own("moon_wheat_gold")==1, "Decor uses plain grain in the desk before gold in the pack")
	var wheat: int = game.chests[Hotel.DESK_STORE].get("moon_wheat",0)
	game.chests[Hotel.DESK_STORE].erase("moon_wheat")
	check(builder._material("moon_wheat")==2, "Builder counts starred ingredients in both stores")
	builder._take("moon_wheat",1)
	check(not game.chests[Hotel.DESK_STORE].has("moon_wheat_silver") and game._own("moon_wheat_gold")==1, "Silver before gold")
	game.chests[Hotel.DESK_STORE]["moon_wheat"] = wheat
	builder.close()
	var list: Array = h.rooms()
	check(list.size()==3 and h.bookings(list,h.rating).size()==2, "Only accessible rooms")
	check(not h.grade(list[2]).rentable and list[2].places.is_empty(),"A bed filling the room")
	var block: String = game.place_piece("small_fern",Vector2i(14,65))
	check(h.bookings(h.rooms(),h.rating).size()==1,"Blocked from outside")
	game._pick_up(block)
	check(h.bookings(h.rooms(),h.rating).size()==2,"Clearing the entrance restores access")


func plan_meals() -> Dictionary:
	game.credits = 500
	game.shops.open("Jasper")
	pad._activate("shop/learn/"+STEW)
	check(game.shops.known_recipes.has(STEW), "Learn the menu at the mess hall")
	game.shops.open("Moro")
	pad._activate("shop/learn/grilled_fish")
	game.shops.open("Hotel")
	pad._activate("shop/room/12_67")
	check(h.lunch_plan()[0]==1, "One room closed")
	pad._activate("shop/room/12_67")
	check(h.lunch_plan()[0]==2, "Both rooms open")
	game.chests[Hotel.PANTRY] = {"crater_potato_silver":2,"moon_wheat_gold":4,"star_tomato":4,STEW:2}
	game._give("crater_potato",3)
	game._give("crater_potato_gold",4)
	game._give("cave_trout",3)
	game._give("abyssal_king_crab",1)
	pad._activate("shoptab/2")
	pad._activate("shop/lunch/grilled_fish")
	check(h.pack_order(6).is_empty(), "Never automatically deposit a catch")
	pad._activate("shop/lunch/"+STEW)
	var food: Dictionary = game.chests[Hotel.PANTRY].duplicate()
	var forecast := Register.forecast(h,h.rooms(),food)
	check(forecast.served==4 and forecast.short==2,"Two lunches short")
	check(food == game.chests[Hotel.PANTRY] and h.guests.is_empty() and h.guests_served==0,"No side effects from preview")
	var line: Array = []
	for row in h.kitchen_tabs()[0][1]:
		if row[0]==STEW and row.size()>6:
			line = row
	check(not line.is_empty() and line[6].needs.moon_wheat==4 and line[6].have.moon_wheat==4, "Ready meals and graded ingredients")
	check(h.pack_order(6)=={"crater_potato":2}, "Transfer partial from pack")
	pad._activate("shop/stock/pack")
	pad._activate("shop/stock/pack")
	check(game._own("crater_potato")==1 and game._own("crater_potato_gold")==4, "Transfer once, preserve gold")
	check(game._own("cave_trout")==3 and game._own("abyssal_king_crab")==1,"Fish stayed in the pack")
	var full := Register.forecast(h,h.rooms(),game.chests[Hotel.PANTRY])
	check(full.served==6 and not full.short and full.pay-full.stock > forecast.pay-forecast.stock,"Filling the pantry pays")
	pad._activate("shoptab/1")
	check(pad._shop_rows()[0][3]==str(full.pay)+" scrip", "Visible estimate")
	game.datapad.open_page("HUD")
	return full


func check_walkers() -> void:
	check(h.guests.size()==2 and h.guests_served==2 and h.people.walkers.size()==2, "Both guests checked in exactly once")
	var reserved := {}
	for guest in h.people.walkers:
		var schedule: Array = guest.r.schedule
		var stop: Array = schedule.back()
		var tile := Vector2i(stop[2],stop[3])
		check(stop[1]=="hotel" and not reserved.has(tile),"Distinct places in the guest rooms")
		reserved[tile] = true
		var room := str(h.guests[guest.i].room)
		var found := false
		for r in h.rooms():
			if r.id==room and r.places.has(tile):
				found = true
		check(found,"Guest can go to their own room")
		check(not game.find_path("hotel",tile,[Vector2i(60,58)],1234).is_empty(),"Can leave for the corridor")
		for s in schedule:
			check(game._npc_walkable(s[1],Vector2i(s[2],s[3]),{}),"Guest stop on open floor")


func stay(full: Dictionary) -> void:
	var start_money: int = game.credits
	var stock := 0
	var payments := 0
	game._end_day()
	game.datapad.close_recap()
	for d in range(33,36):
		check(game.day==d,"Wake on the right morning")
		check_walkers()
		var before: Dictionary = game.chests[Hotel.PANTRY].duplicate()
		if d==33:
			check(not before.has(STEW) and before.crater_potato==2,"Prepared meals eaten first")
		if d==34:
			check(before.crater_potato_silver==2 and not before.has("crater_potato"),"Base ingredients before silver")
			await close()
			await start()
			check(h.receipts.size()==1 and h.guests_served==2,"Reload Saturday")
			check(h.lunch_today.served==2 and h.receipts[0].day==33,"Service and receipts persist")
			var old := ConfigFile.new()
			h.save(old)
			old.erase_section_key("hotel","last_service")
			old.set_value("hotel","lunch_today",{"dish":STEW,"served":2,"short":0})
			var today: Dictionary = h.lunch_today.duplicate()
			h.load_from(old)
			h.new_day()
			check(h.desk_tabs()[1][1][4][3]=="Unknown" and before==game.chests[Hotel.PANTRY], "Old saves retain service without invented costs")
			h.lunch_today = today
		h.new_day()
		check(before==game.chests[Hotel.PANTRY] and h.guests_served==2, "No duplicate breakfast on reload")
		var quote := Register.forecast(h,h.rooms(),before)
		check(quote.pay+payments==full.pay, "Remaining income reconciles")
		if d==35:
			check(before.is_empty(),"No double use of food")
			# A change of menu for next weekend cannot rewrite today's bill.
			h.on_action("lunch","none")
			check(Register.forecast(h,h.rooms(),before).pay==quote.pay,"Today's price locked")
		game._end_day()
		var bill: Dictionary = h.last_night
		check(bill.pay==bill.meals+bill.rooms and bill.pay==quote.today and bill.meals>0,"Nightly charge")
		check(pad.recap_hotel==bill and pad.recap_cats[4].total==bill.pay,"Recap reconciles")
		game.datapad.close_recap()
		stock += int(bill.stock)
		payments += int(bill.pay)
		check(game.credits==start_money+payments, "Actual wallet")
	check(h.guests.is_empty() and h.people.walkers.is_empty(),"Monday checkout")
	check(h.receipts.size()==3 and h.guests_served==2,"Three paid nights and two arrivals")
	check(payments==full.pay and stock==full.stock and is_equal_approx(h.rating,full.to),"Forecast matches final bill and stock")
	check(game.crops_shipped()==0 and game.shipping.is_empty(), "No hotel lunches counted as crop shipments")
	print("Weekend ",payments," scrip, pantry worth ",stock,", after shipping comparison ",payments-stock)
	game.day = 40
	h.new_day()
	h.night_pay()
	var settled: int = game.credits
	h.night_pay()
	check(game.credits==settled and h.receipts.size()==1, "No duplicate nightly income")
	check(h.last_night.meals==0 and h.last_night.rooms>0 and h.last_night.short==2, "No charges for rations")


func run() -> void:
	await start()
	seed(7641)
	game.day = 29
	game.artie_found_day = 28
	h.new_day()
	check(h.stage==1 and h.first_guests_day==33,"Monday booking call")
	h._call_due = false
	game.day = 32
	make_rooms()
	var weekend := plan_meals()
	await stay(weekend)
	await close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Hotel trade, ",checks," checks, ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)
