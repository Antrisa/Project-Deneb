extends SceneTree
# Growing your health and energy (11 Dec, Z): health is 100 points (was 10 hearts), Lexicon shards (+25 max energy
# each, seven sources), +5 max energy a finished Custodian bundle, +10 max health a finished Custodian, and the HUD
# bars growing with the max.
#   godot --headless --script res://tests/health_energy_test.gd

const ItemData = preload("res://scripts/item_data.gd")
const CustodianData = preload("res://scripts/custodian_data.gd")

var failures: Array[String] = []
var file := ""


func _initialize() -> void:
	test.call_deferred()


func check(ok: bool, detail: String) -> void:
	if not ok and not failures.has(detail):
		failures.append(detail)
		push_error(detail)


func test() -> void:
	file = "user://health_energy_%d.cfg" % Time.get_ticks_usec()
	var s = preload("res://main.tscn").instantiate()
	s.save_path = file
	root.add_child(s)
	await process_frame
	s.title.open = false
	s.creator.open = false
	s.creator.visible = false
	s.welcomed = true
	s.me.sleeping = false

	check(s.MAX_HP == 100 and s._max_hp() >= 100, "Health starts at 100 points (%d)" % s._max_hp())
	check(int(ItemData.ITEMS["medpack"]["heal"]) == 100, "The medpack mends 100")
	var base_e: int = s._max_energy()

	# Lexicon shards
	check(ItemData.ITEMS.has("lexicon_shard"), "The Lexicon shard is an item")
	check(s.lexicon_grant("derby") and not s.lexicon_grant("derby"), "A source gives its shard once")
	check(s._own("lexicon_shard") == 1, "The shard is in the bag")
	s._eat("lexicon_shard")
	check(s._own("lexicon_shard") == 0 and s.lexicon_count() == 1, "Using the shard takes it and counts it")
	check(s._max_energy() == base_e + s.LEXICON_ENERGY and s.energy == s._max_energy(), "A shard adds 25 max energy and fills the bar")
	check(s.is_own_flag("lexicon_used_1") and s.is_own_flag("lexicon_src_derby"), "Shards are each player's own")
	s.dialogue.cancel()
	for src in s.LEXICON_SOURCES:
		s.lexicon_grant(str(src))
	for i in 10:
		s._eat("lexicon_shard")
		s.dialogue.cancel()
	check(s.lexicon_count() == 7, "Seven shards in all (%d)" % s.lexicon_count())
	check(s._max_energy() == base_e + 7 * s.LEXICON_ENERGY, "Seven shards: +175 max energy")

	# Custodian bundles
	var e_before: int = s._max_energy()
	var hp_before: int = s._max_hp()
	var cid: String = "sovereign"
	for b in CustodianData.CUSTODIANS[cid]["bundles"]:
		s.bundles_due.append("%s/%s" % [cid, str(b["id"])])
	var mended: Array = s._custodian_rewards()
	check(mended.size() == 3, "Three bundles mended overnight")
	check(s._max_energy() == e_before + 3 * s.BUNDLE_ENERGY, "Each bundle: +5 max energy (%d -> %d)" % [e_before, s._max_energy()])
	check(s.custodian_complete(cid) and s._max_hp() == hp_before + s.CUSTODIAN_HP, "A finished Custodian: +10 max health (%d -> %d)" % [hp_before, s._max_hp()])
	check(str(mended[0].get("_cid", "")) == cid, "Mended bundles know their Custodian")

	# Letters that bring shards
	s.story_flags.erase("lexicon_src_museum")
	s._lexicon_mail("museum", "lexicon_museum")
	check(s.mail_due.has("lexicon_museum"), "Tar'Besh's letter with the shard is on its way")

	# The space derelict comes up until its shard is taken
	check(s._flag("lexicon_src_space"), "The space source is used up after its grant")

	# The HUD: bars grow with the max, energy shows its number
	var pad = s.datapad.pad if s.datapad != null else null
	if pad != null:
		check(pad._vital_width(100, 100) == pad.VITAL_W and pad._vital_width(150, 100) == roundi(pad.VITAL_W * 1.5) \
				and pad._vital_width(400, 100) == pad.VITAL_W * 2, "Bars grow with the max, up to double")
		check(pad.base_energy == 270 and pad.base_health == 100, "The datapad knows the starting maxes")

	s.process_mode = Node.PROCESS_MODE_DISABLED
	s.queue_free()
	for i in 6:
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("HEALTH & ENERGY QA: ", failures.size(), " failures")
	for f in failures:
		print("  FAIL: ", f)
	quit(0 if failures.is_empty() else 1)
