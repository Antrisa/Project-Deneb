extends "res://tests/coop/departures.gd"


func run():
	await connect_both(true)
	show_menu("System" if host else "Pause")
	# Leave both games open if the host can't save. Neither should need a restart.
	if host:
		world.save_path = "user://unavailable/station.cfg"
	await barrier("BadPath")
	if host:
		click_button("title")
		click_button("modal/title")
		check(world.link.ending, "requested last backpack")
		await until(func(): return not world.link.ending, "save failed", 3.)
		world.save_path = world.SAVE_PATH
	await barrier("Recovery")
	await until(func(): return not world.link.ending, "controls available", 2.)
	check(world.link.together(), "retry without disconnect")
	show_menu("System" if host else "Pause")
	await barrier("Exit")
	click_button("quit")
	click_button("modal/quit")
	check(world.link.ending and world.link._desktop, "both chose desktop")
	print("Total failures ", bad)
	create_timer(5.).timeout.connect(desktop_timeout)
