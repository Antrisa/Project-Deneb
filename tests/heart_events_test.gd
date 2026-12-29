extends SceneTree
# Plays your first morning, then every heart event (scripts/heart_events.gd), from start to finish, the way F12 does in a debug build,
# picking the first answer at every choice and clicking through every line. Checks that each one ends, is
# remembered, gives its flags and puts everyone back on their schedule; then that their letters come.
#   godot --headless --script res://tests/heart_events_test.gd

const HeartEvents = preload("res://scripts/heart_events.gd")
const BridgeScript = preload("res://scripts/datapad_bridge.gd")
const MailData = preload("res://scripts/mail_data.gd")


# Sample after the controller and story director. A one-frame sheet swap
# during a walk, fade, pose or reply is just as visible as a permanent one.
class CastCheck extends Node:
	var director
	var samples := 0

	func _process(_delta: float) -> void:
		if not director.running:
			return
		for actor in director._actors.values():
			if not actor.visible:
				continue
			var m = actor.station_motion
			var label: String = director.event_id + " / " + actor.who
			assert(m != null and m.visible and actor.self_modulate.a == 0.0, label + " switched models")
			assert(m.texture.resource_path in ["res://art/station_motion/" + m.outfit + ".png", "res://art/scene_motion/" + m.outfit + ".png"], label + " wrong outfit")
			assert(actor.activity_pose.self_modulate.a == 0.0 and (actor._sit_sprite == null or actor._sit_sprite.self_modulate.a == 0.0), label + " extra body")
			assert(not m._conversation() or actor._conversation_sprite.self_modulate.a == 0.0, label + " extra speaking pose")
			var cue: String = actor.scene_action()
			assert(cue.is_empty() or not m.resolve_cue(cue).is_empty(), label + " missing " + cue)
			samples += 1


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var file := "user://hearts_%d.cfg" % Time.get_ticks_usec()
	var s = load("res://main.tscn").instantiate()
	s.save_path = file
	root.add_child(s)
	var monitor := CastCheck.new()
	monitor.director = s.cutscene
	monitor.process_priority = 100
	s.add_child(monitor)
	await process_frame
	if s.creator != null:
		s.creator.open = false
		s.creator.visible = false
	if s.title != null:
		s.title.open = false
	# Your first morning (HeartEvents.SCENES "welcome"): stepping out of your front door plays it, once.
	s.welcomed = false
	s._go_to("agri", Vector2i(59, 57), false)
	for i in 30:
		if s.cutscene.running:
			break
		await process_frame
	assert(s.cutscene.running, "your first morning starts when you step outside")
	await _click_through(s)
	assert(not s.cutscene.running, "your first morning finished")
	assert(s.welcomed)
	assert(s._count("hoe") >= 1 and s._count("watering_can") >= 1 and s._count("hydro_bed") >= 2, "Bram's tools and beds")
	assert(s._count("crater_potato_seeds") >= 15 and s._count("moon_wheat_seeds") >= 10, "Jasper's seeds")
	assert(s.persons["Bram"]["met"] and s.persons["Jasper"]["met"], "you've met them now")
	for r in s.residents:
		assert(not r.in_scene, "welcome: " + r.who + " is back on their schedule")
	s._go_to("aptPlayer", Vector2i(14, 23), false)
	await process_frame
	s._go_to("agri", Vector2i(59, 57), false)
	await process_frame
	await process_frame
	assert(not s.cutscene.running, "your first morning plays only once")

	s.flights = 1
	s.artie_found_day = 1
	s.ana_found_day = 1
	s.day = 10
	for id in HeartEvents.ORDER:
		s._debug_next_heart_event()
		await process_frame
		assert(s.cutscene.running, id + " started")
		await _click_through(s)
		assert(not s.cutscene.running, id + " finished")
		assert(s.events_seen.has(id), id + " remembered")
		for r in s.residents:
			assert(not r.in_scene, id + ": " + r.who + " is back on their schedule")
		assert(not s.player.scene_walking)
		assert(s.cutscene._fx.is_empty(), id + ": its bees, fireflies, steam, spray and bubbles are gone")
		assert(s.cutscene._holo == null, id + ": S.A.R.A.'s portable projection is gone")
		if id == "evarra_10":
			assert(s.current_area == "east", "Evarra's 10 ends in the little park")
		if id == "ana_8":
			assert(s.sky_override == "", "the lounge's window goes back to the day's own sky after Ana's 8")
		if id == "siblings_10":
			assert(["Autumn", "Winter"].has(str(BridgeScript.season_date(s.day)[0])), "the siblings' banquet is in autumn or winter")
		if id == "zaas_6":
			assert(s.leviathan_slain, "Zaas's 6 is at the lake, so F12 kills the Leviathan first")
		if id == "vzzket_8":
			assert(s._count("vzzket_first_spear") == 1, "Vzz'ket gives you his first spear")
		if id == "rusk_8":
			assert(s._count("nebula_grape_seeds") >= 3, "Rusk gives you seeds of Ilsa's vine")
		if id == "nightwatch_8":
			assert(s.current_area == "bar", "the side arc's 8 ends in the bar, under the new sign")
		if id == "ana_10":
			assert(s.player.visible, "you step back out of your ship after Ana's 10")
			assert(s.wreck_sprite.modulate.a == 1.0, "your ship is back on its pad after Ana's 10")
	assert(s.story_flags.get("freya_plans", false) and s.story_flags.get("freya_crew", false))
	assert(s.story_flags.get("perk_master_mechanic", false) and s.story_flags.get("keepsake_wrench_pendant", false))
	for f in ["jasper_butter_deposit", "perk_parisian_bistro_menu", "perk_sous_chefs_blessing", "keepsake_jasper_apron",
			"evarra_wildflowers", "perk_honey_lavender_brioche", "perk_green_thumb", "keepsake_pressed_flower_frame",
			"job_rig_quest", "perk_bedrock_strength", "keepsake_oar_charm",
			"perk_xeno_salve", "quill_clinic_door", "perk_guardian_medic", "keepsake_stethoscope_compass",
			"ixali_folded_titanium", "perk_star_knight_aegis", "perk_chivalric_guard", "keepsake_pauldron",
			"artie_troop_story", "artie_scouts", "perk_junior_scout_reports", "perk_thrifty", "keepsake_scoutmaster_badge",
			"stu_uniform", "stu_nameplate", "perk_five_star_partner", "keepsake_silver_bell",
			"ana_soup", "ana_seat", "ana_corridors", "ana_compass", "perk_wingmate", "ana_true_north_console",
			"keepsake_flight_jacket",
			"siblings_pod_story", "perk_wildflower_honey", "siblings_bees", "perk_starlight_souffle",
			"perk_family_table", "keepsake_family_photo", "siblings_feast",
			"sara_lost_property", "sara_concierge", "sara_emitter", "sara_rest", "perk_concierge", "sara_night_shift",
			"tarbesh_astrolabe", "tarbesh_assignment", "tarbesh_summons", "tarbesh_plaque", "perk_relic_appraisal",
			"zaas_helmet", "zaas_heartbeat", "merrow_deep", "zaas_captain", "perk_deep_sea_sonar_lure",
			"vzzket_wall", "vzzket_blessing", "vzzket_clutch_brother", "vzzket_sensors", "perk_monster_radar",
			"rusk_lights", "rusk_tail", "rusk_sea_chest", "rusk_first_page",
			"vzzket_tall_tales", "vzzket_shell", "vzzket_open_mic", "vzzket_sentinels", "perk_chitin_piercer_traps",
			"bram_night_pod", "bram_quiet_credit", "bram_long_column", "bram_told", "bram_paid_in_full", "perk_moogli_trade_beacon",
			"tikka_manifold", "tikka_freya_helps", "tikka_day_off", "tikka_sundays_off", "perk_smelter_overclock",
			"sesska_jacket", "sesska_landing_pattern", "sesska_cavern_silk", "sesska_void_silk", "perk_void_silk_linens",
			"forty_workwear", "forty_anniversary",
			"maren_house_calls", "maren_hot_tea", "maren_lets_go", "maren_home", "perk_advanced_med_stims",
			"owen_novel", "owen_kestrel_log", "owen_book", "owen_compendium", "perk_library_lore_compendium",
			"pip_archive", "pip_lost_and_found", "pip_cockpit", "pip_rocket", "family_dinner", "family_lanterns",
			"tobbin_plastic", "tobbin_first_wood", "tobbin_starship", "tobbin_heirloom", "perk_heirloom_chair",
			"merrow_filters", "merrow_tomatoes", "merrow_dry_week", "merrow_weekends", "perk_hydro_boost",
			"nub_drew_you", "nub_jumped", "nub_junior_curator", "nub_framed", "moogli_bath_night", "moogli_first_tree",
			"garrick_signed", "garrick_rounds", "garrick_class", "garrick_resident", "perk_self_defence",
			"saffi_basket", "saffi_signup", "saffi_first_supper", "saffi_potluck", "perk_well_fed",
			"kit_race", "kit_beacon", "kit_security", "kit_deputy", "guard_model_ship", "guard_brave_together"]:
		assert(s.story_flags.get(f, false), f)
	# F12 makes you the partner for each 10, so the last one's resident is your partner at the end (and the 8s
	# after the first 10 play their friendship endings)
	assert(s.partner == "Tav'rin")    # Tav'rin's 10 is the last in HeartEvents.ORDER since Wren and Tav'rin joined
	assert(s._count("toy_rocket") >= 1, "Pip's 8 gave you his toy rocket")
	assert(s._count("heirloom_chair") >= 1, "Tobbin's 8 gave you his first real-wood chair")
	assert(s._count("nub_drawing") >= 1, "Nub's 8 gave you his drawing")
	assert(s._count("deputy_badge") >= 1, "Kit's 8 gave you his deputy badge")
	# Perks now in play (scripts/perk_data.gd "works"): a few of their effects, checked directly
	assert(s._max_hp() == s.MAX_HP + s.GUARDIAN_HP, "Quill's 8: 20 more health")
	assert(s._cooked("mess_hall_stew") and not s._cooked("ration"), "Family Table knows a cooked meal")
	assert(s.concierge_rows().size() == 3, "S.A.R.A.'s 8: all three of her pads to travel to (none in your apartment since 9cd5984c)")
	assert(s.ship_upgrades._discount() < 1.0, "Freya's 8: Master Mechanic")
	var pay: int = s.hotel.base_pay()
	assert(pay == int(round(s.hotel.BASE_PAY_AT_3 * s.hotel.rating / 3.0 * s.hotel.FIVE_STAR_PERK)), "Stu's 8: a fifth more a night")
	var kinds: Array = s._cav_mob_kinds(7, 4242)       # creatures come from the floor's seed (co-op)
	s.cav_next = {"floor": 7, "seed": 4242, "kinds": kinds}
	assert(s._cav_mob_kinds(7, s.cav_next["seed"]) == kinds, "the radar's floor below is the floor you get")
	# The museum's thanks at five relics (main.gd _museum_thanks), with Tar'Besh's Relic Appraisal, and only once
	var cash: int = s.credits
	s.museum_gifts = {"0": "relic_pilgrim_bell", "1": "relic_station_crest", "2": "relic_duellist_bell",
		"3": "relic_convoy_charm", "4": "relic_garden_seeds"}
	s._museum_thanks()
	assert(s.credits == cash + int(round(250 * s.RELIC_APPRAISAL)) and s.mail_due.has("tarbesh_museum_5"), "five relics")
	s._museum_thanks()
	assert(s.credits == cash + int(round(250 * s.RELIC_APPRAISAL)), "the museum thanks you once")
	s.museum_gifts = {}
	# Letters (scripts/mail_data.gd): the events sent theirs (the first choice always sends, even in Job's 4 and
	# Tar'Besh's 4), and they come with the next morning's post. A letter's gift goes in your pack once.
	# Only the letters a heart event sends: the story, the museum, Everlight, the derby and quests send the rest.
	var events_source := FileAccess.get_file_as_string("res://scripts/heart_events.gd")
	for id in MailData.LETTERS:
		if events_source.contains('["mail", "%s"' % id):
			assert(s.mail_due.has(id), id + " was sent by its heart event")
	var morning: int = s.day
	for id in s.mail_due:
		morning = maxi(morning, int(s.mail_due[id]))
	s.day = morning
	s._deliver_mail()
	for id in ["freya_pump", "jasper_wheat", "zaas_hydrophones", "quill_spores", "tarbesh_letter", "rusk_ilsa_vine"]:
		assert(s.mail_waiting.has(id), id + " came with the post")
	var medpacks: int = s._count("medpack")
	s.read_letter("quill_spores")
	assert(s._count("medpack") == medpacks + 2, "Quill's letter has two medpacks in it")
	assert(not s.mail_waiting.has("quill_spores"), "and now it's read")
	s.read_letter("quill_spores")
	assert(s._count("medpack") == medpacks + 2, "a letter's gift only comes the first time you open it")
	# Tav'rin's last scene leaves us beside the Warden. Give the automatic
	# encounter a turn and play through it, including its closing fade.
	for i in 4:
		if s.cutscene.running:
			break
		await process_frame
	assert(s.cutscene.running and s.cutscene.event_id == "warden_found", "The Warden answers after the last event")
	await _click_through(s)
	assert(not s.cutscene.running and s.events_seen.has("warden_found"))
	assert(s.custodians_found.has("warden") and s.story_flags.get("ward_posts", false))
	assert(monitor.samples > 0)
	print("Checked ", monitor.samples, " visible cast frames through the story director.")
	s.process_mode = Node.PROCESS_MODE_DISABLED
	s.queue_free()
	for i in 5:
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("PASS: first morning, ", HeartEvents.ORDER.size(), " heart events and the Warden played to the end, choices picked, flags set, letters sent.")
	quit()


# Check the foreground as drawn, since a prop can extend above its blocked
# tile. The canopy at Bram's stall and the lamp at the gate both did this.
func _check_foreground(s, actor, height: float) -> void:
	var at: Vector2 = actor.position - Vector2(0, height)
	for entry in s.area_sprites:
		if entry[1] != s.current_area:
			continue
		var prop = entry[0]
		if prop is Sprite2D and prop.get_parent() == s.actors and prop.position.y > actor.position.y:
			assert(not s._on_picture(prop, at), "%s obscured by %s" % [s.cutscene.event_id, prop.texture.resource_path])


# Click through a scene: the first answer at every choice, every line typed out and then moved on from.
func _click_through(s) -> void:
	var started := Time.get_ticks_msec()
	var cake_served := false
	while s.cutscene.running and Time.get_ticks_msec() - started < 120000:
		if s.dialogue.active:
			var cast: Dictionary = s.cutscene._actors
			match s.cutscene.event_id:
				"bram_4":
					_check_foreground(s, cast.Bram, 20.0)
				"tikka_4":
					# Keep the queue visible between the repair bench and the machine.
					for who in ["Tikka", "Freya", "Saffi", "Owen", "Pip"]:
						_check_foreground(s, cast[who], 17.0)
					_check_foreground(s, s.player, 20.0)
				"tikka_6", "saffi_6":
					_check_foreground(s, s.player, 20.0)
				"ixali_4", "ixali_6":
					_check_foreground(s, cast["Ix'ali"], 17.0)
				"siblings_10":
					var props: Dictionary = s.cutscene._world_sprites
					var table: Sprite2D = props.supper
					assert(table.hframes == 4 and table.z_index == 0 and table.get_rect().end.y == 0)
					assert(cast.Jasper.position.y < table.position.y and table.position.y < s.player.position.y)
					for who in cast:
						_check_foreground(s, cast[who], 17.0)
						assert(not s._on_picture(table, cast[who].position - Vector2(0, 17)), "The supper table hides " + who)
					if props.has("starflower"):
						var cake: Sprite2D = props.starflower
						assert(cast.Evarra.tile == Vector2i(116, 99) and cake.hframes == 4)
						var foot := cake.to_global(Vector2(cake.get_rect().get_center().x, cake.get_rect().end.y))
						assert(s._on_picture(table, foot), "The cake sits on the table")
						cake_served = true
					else:
						assert(not cake_served and cast.Evarra.tile != Vector2i(116, 99))
				"guard_6":
					# The hunting banner reaches up two tiles beyond its solid base.
					_check_foreground(s, cast.Kit, 17.0)
					_check_foreground(s, cast["Vzz'ket"], 17.0)
					_check_foreground(s, cast.Garrick, 20.0)
					_check_foreground(s, cast.Saffi, 20.0)
				"vzzket_8":
					_check_foreground(s, cast.Tikka, 17.0)
					_check_foreground(s, cast["Vzz'ket"], 17.0)
				"nightwatch_8":
					if cast.has("Rusk") and cast.has("Ix'ali") and cast.Rusk.visible:
						assert(cast.Rusk.tile.x != cast["Ix'ali"].tile.x)
						_check_foreground(s, cast["Ix'ali"], 17.0)
						_check_foreground(s, cast.Rusk, 20.0)
			s.dialogue.advance()      # finish typing the line
			s.dialogue.advance()      # and go on to the next (or take the first answer listed)
		await process_frame
	if s.cutscene.event_id == "siblings_10":
		assert(cake_served and s.cutscene._world_sprites.is_empty())
		assert(s.player._cam.offset == Vector2.ZERO, "The banquet returns the camera to the player")
