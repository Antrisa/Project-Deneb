extends SceneTree
const CustodianData = preload("res://scripts/custodian_data.gd")
# Screenshot of the HUD's grown health and energy bars (11 Dec). Not a test: run under xvfb, writes /tmp/shots.

func _initialize() -> void:
	go.call_deferred()


func go() -> void:
	var s = preload("res://main.tscn").instantiate()
	s.save_path = "user://hud_shot.cfg"
	root.add_child(s)
	await process_frame
	s.title.open = false
	s.title.visible = false
	s.creator.open = false
	s.creator.visible = false
	s.welcomed = true
	s.me.sleeping = false
	var i := 0
	for setup in [[0, []], [4, ["sovereign", "chancellor"]]]:
		for n in int(setup[0]):
			s.story_flags["lexicon_used_%d" % (n + 1)] = true
		for cid in setup[1]:
			for b in CustodianData.CUSTODIANS[cid]["bundles"]:
				s.bundles_done.append("%s/%s" % [cid, str(b["id"])])
		s.max_energy = s._max_energy()
		s.hp = s._max_hp() - 35
		s.energy = s.max_energy - 60
		for f in 30:
			await process_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		img.save_png("/tmp/shots/hud_%d.png" % i)
		i += 1
	quit(0)
