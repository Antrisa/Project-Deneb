extends SceneTree
const PilotArt = preload("res://scripts/pilot_art.gd")
# After importing the layers in Godot, write the default in-game composites.
# A final --import refreshes these textures in the editor cache.


func _initialize() -> void:
	var maker := preload("res://scripts/player_maker.gd").new()
	if not maker.load_layers():
		push_error("Import the layer textures before baking the player.")
		quit(1)
		return
	var look := maker.defaults()
	var actions := maker.action_sheet(look)
	if actions == null or actions.watering_arms == null or actions.aim_walk == null:
		push_error("Missing player poses or watering arm stencil.")
		quit(1)
		return
	var sheets := {
		"player": maker.sheet(look), "player_actions": actions,
		"player_watering_arms": actions.watering_arms, "player_aim_walk": actions.aim_walk,
	}
	if sheets.player is PilotArt.WalkSheet:
		sheets.player_motion = sheets.player.motion
	for key in sheets:
		var image: Image = sheets[key].get_image()
		var path := "res://art/%s.png" % key
		if image.save_png(path) != OK:
			push_error("Could not save " + path)
			quit(1)
			return
		print("Baked ", path, " ", image.get_size())
	var front: Image = sheets.player.get_image().get_region(Rect2i(0, 0, 24, 48))
	if front.save_png("res://datapad/art/player_front.png") != OK:
		push_error("Could not save the datapad fallback.")
		quit(1)
		return
	quit()
