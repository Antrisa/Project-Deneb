extends SceneTree
# Job's Reinforced Mining Rig (10 Dec): after Job's 4-heart event Tikka asks for parts, rebuilds the rig overnight,
# Job writes, and the mine's ore hopper holds 6-10 ore every morning.
#   godot --headless --script res://tests/mining_rig_test.gd

var failures: Array[String] = []
var file := ""


func _initialize() -> void:
	test.call_deferred()


func check(ok: bool, detail: String) -> void:
	if not ok and not failures.has(detail):
		failures.append(detail)
		push_error(detail)


func test() -> void:
	file = "user://mining_rig_%d.cfg" % Time.get_ticks_usec()
	var s = preload("res://main.tscn").instantiate()
	s.save_path = file
	root.add_child(s)
	await process_frame
	s.title.open = false
	s.creator.open = false
	s.creator.visible = false
	s.welcomed = true
	s.me.sleeping = false

	check(not s._rig_talk_due(), "Tikka says nothing about the rig before Job's 4")
	var hopper: Dictionary = {}
	for t in s.things:
		if str(t["area"]) == "mine" and str(t["name"]) == "Ore hopper":
			hopper = t
	check(not hopper.is_empty(), "The mine's ore hopper can be looked at")

	s.story_flags["job_rig_quest"] = true
	check(s._rig_talk_due(), "Tikka brings up the rig after Job's 4")
	s._tikka_rig()
	check(s._flag("job_rig_asked") and not s._rig_talk_due(), "She asks once, then waits for the parts")
	for item in s.RIG_PARTS:
		s._give(item, int(s.RIG_PARTS[item]))
	check(s._rig_talk_due(), "With every part in the pack she offers to build it")
	s._rig_order()
	for item in s.RIG_PARTS:
		check(s._count(item) == 0, "The parts are handed over (%s)" % item)
	check(not s._rig_due() and not s._flag("job_rig_built"), "Ordered, not built until morning")

	s.day += 1
	s._perk_unlocks()
	check(s._flag("job_rig_built"), "The rig is built the next morning")
	check(s.mail_due.has("job_rig"), "Job writes about the rig")
	check(s.machines.has(s.RIG_KEY) and s.clock_now() >= float(s.machines[s.RIG_KEY]["ready"]), "The first load is waiting")

	var before := 0
	for ore in ["iron_ore", "copper_ore", "gold_ore"]:
		before += s._count(ore)
	s._rig_hopper()
	var after := 0
	for ore in ["iron_ore", "copper_ore", "gold_ore"]:
		after += s._count(ore)
	check(after - before >= 6 and after - before <= 10, "The hopper holds 6 to 10 ore (got %d)" % (after - before))
	check(s.clock_now() < float(s.machines[s.RIG_KEY]["ready"]), "Emptied, it fills again overnight")
	s._rig_hopper()
	var again := 0
	for ore in ["iron_ore", "copper_ore", "gold_ore"]:
		again += s._count(ore)
	check(again == after, "Nothing more until the next morning")

	s._save_game()
	s.process_mode = Node.PROCESS_MODE_DISABLED
	s.queue_free()
	for i in 6:
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("MINING RIG QA: ", failures.size(), " failures")
	for f in failures:
		print("  FAIL: ", f)
	quit(0 if failures.is_empty() else 1)
