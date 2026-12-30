extends CanvasLayer
# The title screen: the animated opening from Echo_Landing_Title_Screen.zip (20 Nov) with the Play / Co-op /
# Settings / Quit buttons from the UI pack (title/menu_buttons.tscn, Echo_Landing_Complete_UI.zip).
# The opening (26 s) plays once, then the station loop (120 s) repeats; the theme starts on the first frame
# and loops on its own. The ECHO LANDING title fades in from 20.5 to 24.7 s with its three echo bars pulsing,
# as in the pack's index.html. The buttons fade in with it. Any key or click during the opening skips to the
# loop; M mutes the theme. The picture is drawn live from the pack's lossless art by scripts/title_scene.gd (a
# port of the pack's renderer), so the pixels stay sharp and nothing switches between clips. If that script or
# its art (title/scene/) is missing, the pack's two clips play instead, converted to Ogg Theora because Godot plays
# no other video (tools/dev/encode_intro.sh). The buttons lay themselves out in screen
# pixels like the datapad (2x at 1080p, 3x at 1440p), five percent in from the left (ui/pixel_grid.gd).
#
# The title and datapad share master volume. Fullscreen stays in user://title_settings.cfg.
# Quit asks first. Co-op hosts your save or joins a friend's (scripts/net.gd).
# main.gd keeps the game paused while `open` is true and starts play when `play_requested` fires.

const NetLink = preload("res://scripts/net.gd")
signal play_requested

const PixelGrid = preload("res://ui/pixel_grid.gd")
const PREFS_PATH := "user://title_settings.cfg"

var open := true
var world                      # main.gd: its fullscreen switch keeps the window a whole multiple of 640x360
var _root: Control
var _menu                      # title/menu_buttons.gd
var _dialog: PanelContainer
const WRAP_W := 176.0            # the dialog's inner width (200 less its margins): see _wrapped
var _refit := 0                  # frames left to fit the dialog to its page again
var _fields: VBoxContainer
var _page := ""
var _parent_page := Callable()
var _prefs := ConfigFile.new()

const INTRO := "res://title/intro/"
const LIVE_SCRIPT := "res://scripts/title_scene.gd"
# Z's v3 title pack (Echo_Landing_Interactive_Assets_v3.zip, 12 Dec), copied unchanged into title/v3/ (only the
# script path in Title.tscn changed). Its own scene plays the clips, draws the station, ship, wing snap, logo and
# echo bars, and plays the theme; this screen only puts the menu over it. Without it, the older title below runs.
const PACK_SCENE := "res://title/v3/Title.tscn"
# The ZAUBERFEST Studios splash plays first, over everything, and the opening starts when it ends.
const SPLASH_SCRIPT := "res://scripts/studio_splash.gd"
const DESIGN := Vector2(960, 540)          # the clips' canvas; the title sits at (557, 41) on it
const TITLE_AT := Vector2(557, 41)
const OPENING_SECONDS := 26.0
# The scene (or clips) and title art are 960x540: 2x on a 1080p screen but 2.67x on 1440p, where nearest-neighbour
# makes uneven pixels that shimmer as the picture moves. They are drawn through shaders/sharp_scale.gdshader instead.
var _sharp: ShaderMaterial
var _scene: Control
var _live                                  # scripts/title_scene.gd (a SubViewport); null when the clips play instead
var _pack_scene: PackedScene               # keep the resource ready during the splash, with no orphan nodes
var _pack                                  # title/v3/title.gd, in its own 960x540 SubViewport; null if the pack is missing
var _pack_view: SubViewport                # where _pack goes once the opening starts
var _pack_shown: TextureRect               # shows _pack_view; hidden until the pack's clip has drawn its first frame
var _splash                                # scripts/studio_splash.gd while it plays, then null
var _holding := false                      # clips: the opening's last frame stays up until the loop has drawn
var _opening: VideoStreamPlayer
var _loop: VideoStreamPlayer
var _theme: AudioStreamPlayer
var _title_layers: Array[TextureRect] = []
var _time := 0.0                           # seconds since the opening started (the loop counts on from 26)
var _skipped := false
var start_at_menu := false
var _starting := true


func _ready() -> void:
	layer = 90
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = load("res://title/menu_panel_theme.tres")
	_root.gui_input.connect(_on_click)
	add_child(_root)

	_build_intro()

	_menu = load("res://title/menu_buttons.tscn").instantiate()
	_root.add_child(_menu)
	_menu.play_requested.connect(_play)
	_menu.coop_requested.connect(_open_coop)
	_menu.settings_requested.connect(_open_settings)
	_menu.quit_requested.connect(_open_quit)

	_dialog = PanelContainer.new()
	_dialog.visible = false
	_dialog.custom_minimum_size = Vector2(200, 0)
	_root.add_child(_dialog)
	_fields = VBoxContainer.new()
	_fields.add_theme_constant_override("separation", 7)
	_dialog.add_child(_fields)
	_root.resized.connect(_place_dialog)
	get_viewport().size_changed.connect(_place_dialog)
	_dialog.resized.connect(_place_dialog)

	if _prefs.load(PREFS_PATH) == OK:
		if world == null:
			_set_volume(float(_prefs.get_value("audio", "master", 1.0)))
		if _prefs.has_section_key("display", "fullscreen"):
			_set_fullscreen(bool(_prefs.get_value("display", "fullscreen")))


func _build_intro() -> void:
	var black := ColorRect.new()
	black.color = Color("070717")
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(black)
	_scene = Control.new()
	_scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sharp = ShaderMaterial.new()
	_sharp.shader = load("res://shaders/sharp_scale.gdshader")
	_root.add_child(_scene)
	_theme = AudioStreamPlayer.new()
	_theme.bus = &"Music"
	add_child(_theme)
	if _build_pack():
		_scene.resized.connect(_place_intro)
		_start_splash.call_deferred()
		return
	if not _build_live():
		_opening = _video("opening.ogv", false)
		_loop = _video("station_loop.ogv", true)
		if _loop != null:
			_loop.visible = false
	for layer_name in ["title", "echo_bar_1", "echo_bar_2", "echo_bar_3"]:
		var path: String = INTRO + layer_name + ".png"
		if not ResourceLoader.exists(path):
			continue
		var layer := TextureRect.new()
		layer.texture = load(path)
		layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		layer.stretch_mode = TextureRect.STRETCH_SCALE
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.material = _sharp
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		layer.modulate.a = 0.0
		_scene.add_child(layer)
		_title_layers.append(layer)
	_scene.resized.connect(_place_intro)
	_place_intro.call_deferred()
	if ResourceLoader.exists(INTRO + "theme.mp3"):
		var song: AudioStream = load(INTRO + "theme.mp3")
		if song is AudioStreamMP3:
			song.loop = true
		_theme.stream = song
	if _live != null:
		_live.show_time(0.0)
	_start_splash.call_deferred()


# The studio splash first (if its script is there), then the opening. Called once _ready has built the menu.
func _start_splash() -> void:
	_starting = false
	if start_at_menu:
		_start_opening()
		_skip()
	elif ResourceLoader.exists(SPLASH_SCRIPT):
		_splash = load(SPLASH_SCRIPT).new()
		_root.add_child(_splash)                # last, so it covers the menu too
		_splash.finished.connect(_start_opening)
	else:
		_start_opening()


func _start_opening() -> void:
	_splash = null
	_time = 0.0
	if _pack_scene != null:
		# The pack constructs its sprites and players at instantiation. Give them
		# an owner immediately, even if the game exits during the studio splash.
		_pack = _pack_scene.instantiate()
		_pack.music.bus = &"Music"
		_pack.video.bus = &"Music"
		_pack_scene = null
		_pack_view.add_child(_pack)        # the pack's scene starts its clip and theme as it enters the tree
		return
	if _live != null:
		_live.show_time(0.0)
	elif _opening != null:
		_opening.finished.connect(_to_loop)
		_opening.play()
	else:
		_to_loop()
	_theme.play()


# The v3 pack runs as sent in a 960x540 SubViewport, shown full screen through the sharp-scale shader like the
# older title. It gets no input of its own: this screen passes on skip, mute and clicks on the fighter.
func _build_pack() -> bool:
	if not ResourceLoader.exists(PACK_SCENE):
		return false
	var packed: PackedScene = load(PACK_SCENE)
	if packed == null:
		return false
	var view_port := SubViewport.new()
	view_port.size = Vector2i(DESIGN)
	view_port.disable_3d = true
	view_port.transparent_bg = false
	view_port.gui_disable_input = true
	view_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view_port)
	_pack_view = view_port
	_pack_scene = packed
	var view := TextureRect.new()
	view.texture = view_port.get_texture()
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_SCALE
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Z (12 Dec): the ship's nose gained and lost pixels as it moved. The pack drew on its 960x540 canvas and that
	# was stretched to the window (1.33x at 720p), so the ship was resampled twice. Now the SubViewport is the
	# window's own size and the pack's canvas is scaled inside it (_fit_pack_view), so every sprite is drawn once,
	# straight to screen pixels, by title/v3/pixel_smooth.gdshader. Shown 1:1.
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Hidden until the clip is showing: an empty SubViewport draws Godot's grey for a frame or two, which flashed
	# between the studio splash and the opening (Z, 12 Dec). The dark ColorRect behind shows until then.
	view.visible = false
	_pack_shown = view
	_scene.add_child(view)
	_scene.resized.connect(_fit_pack_view)
	get_viewport().size_changed.connect(_fit_pack_view)
	_fit_pack_view.call_deferred()
	return true


# The pack's SubViewport matches the screen pixels the title covers, with the 960x540 canvas scaled to fill it.
func _fit_pack_view() -> void:
	if _pack_view == null or _scene == null:
		return
	var pixels: Vector2 = (_scene.size * get_viewport().get_final_transform().get_scale()).round()
	pixels = pixels.max(Vector2.ONE)
	_pack_view.size = Vector2i(pixels)
	_pack_view.canvas_transform = Transform2D.IDENTITY.scaled(pixels / DESIGN)


# The scene drawn live at 960x540 and shown full screen like the clips were.
func _build_live() -> bool:
	if not ResourceLoader.exists(LIVE_SCRIPT):
		return false
	for file in ["starfield", "nebula_light", "planet", "moon_base", "fighter"]:
		if not ResourceLoader.exists("res://title/scene/" + file + ".png"):
			return false
	var scene_script: GDScript = load(LIVE_SCRIPT)
	if scene_script == null or not scene_script.can_instantiate():
		return false
	_live = scene_script.new()
	add_child(_live)
	var view := TextureRect.new()
	view.texture = _live.get_texture()
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_SCALE
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.material = _sharp
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR    # the shader keeps it sharp
	_scene.add_child(view)
	return true


func _video(file: String, looping: bool) -> VideoStreamPlayer:
	if not ResourceLoader.exists(INTRO + file):
		return null
	var player := VideoStreamPlayer.new()
	player.bus = &"Music"
	player.stream = load(INTRO + file)
	player.expand = true
	player.loop = looping
	player.material = _sharp
	player.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR    # the shader keeps it sharp
	player.set_anchors_preset(Control.PRESET_FULL_RECT)
	player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.add_child(player)
	return player


# The title and echo bars keep their place on the 960x540 canvas the clips were made on.
func _place_intro() -> void:
	var k: float = _scene.size.x / DESIGN.x
	for layer in _title_layers:
		layer.position = TITLE_AT * k
		layer.size = layer.texture.get_size() * k


# Clips only. The loop takes a frame or two to show its first picture, so it starts underneath the opening,
# which keeps its last frame on top until then (switching straight over flashed black).
func _to_loop() -> void:
	if _time < OPENING_SECONDS:
		_time = OPENING_SECONDS
	if _loop == null:
		if _opening != null:
			_opening.stop()
		return
	if _opening != null:
		_scene.move_child(_loop, _opening.get_index())
		_holding = true
	_loop.visible = true
	_loop.play()


func _process(delta: float) -> void:
	if not open:
		return
	if _splash != null:
		if world != null and world.music != null:
			world.music.stream_paused = true
		if _menu != null:
			_menu.modulate.a = 0.0
		return
	_time += delta
	if _pack != null and _pack.is_inside_tree():
		if not _pack_shown.visible and (_pack.video.stream_position > 0.0 or _pack.looping):
			_pack_shown.visible = true
		_time = maxf(_pack.t, 24.7 if _skipped else 0.0) # The pack clock updates one frame after a skip.
	if _refit > 0 and _dialog != null and _dialog.visible:
		# a page has just changed: fit the panel to it again for a few frames, while its labels settle
		_refit -= 1
		_dialog.reset_size()
		_place_dialog()
	if _live != null:
		_live.show_time(_time)
	elif _holding and _loop.stream_position > 0.05:
		_holding = false
		_opening.stop()
		_opening.visible = false
	# The station's own music waits until play starts.
	if world != null and world.music != null:
		world.music.stream_paused = true
	var k: float = clampf((_time - 20.5) / 4.2, 0.0, 1.0)
	var alpha: float = k * k * k * (10.0 + k * (-15.0 + 6.0 * k))
	var phase: float = fposmod(_time - 20.5, 4.0)
	for i in _title_layers.size():
		if i == 0:
			_title_layers[i].modulate.a = alpha
		else:
			var v: float = clampf((phase - 0.05 - (i - 1) * 0.87) / 1.48, 0.0, 1.0)
			_title_layers[i].modulate.a = alpha * (0.22 + 0.78 * pow(sin(PI * v), 2.0))
	if _menu != null:
		_menu.modulate.a = alpha if _page == "" else 1.0


# Keys that are not the interface's own (arrows, Tab and Enter already move and press): W and S move,
# E presses. main.gd passes them here while the title is open.
func handle_input(event: InputEvent) -> void:
	if _page != "":
		return
	var buttons: Array = _menu.actions
	var at := 0
	for i in buttons.size():
		if buttons[i].has_focus():
			at = i
	if event.is_action_pressed("move_up", true):
		buttons[posmod(at - 1, buttons.size())].grab_focus()
	elif event.is_action_pressed("move_down", true):
		buttons[(at + 1) % buttons.size()].grab_focus()
	elif event.is_action_pressed("interact"):
		buttons[at].pressed.emit()


# Escape (or the controller's east button) closes a Settings, Co-op or Quit panel.
func _input(event: InputEvent) -> void:
	if not open:
		return
	# M turns the title music on or off, but not while you're typing in a box (the Co-op page's address).
	# Consume the skip here, before even an invisible Play button can see it.
	var skip: bool = (event is InputEventKey and event.pressed and not event.echo) \
			or (event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]) \
			or (event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_A, JOY_BUTTON_START])
	if _splash != null or _starting:
		if skip:
			get_viewport().set_input_as_handled()
			_skip()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M \
			and not (get_viewport().gui_get_focus_owner() is LineEdit):
		_theme.stream_paused = not _theme.stream_paused
		if _pack != null:
			_pack.music.stream_paused = not _pack.music.stream_paused
		get_viewport().set_input_as_handled()
		return
	# Until the title has faded in, a key or click skips the opening instead of pressing a button.
	if _time < 24.7 and skip:
		get_viewport().set_input_as_handled()
		_skip()
		return
	if _page != "" and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()


# Easter egg: clicking the fighter once the title is up makes it spark; the third click breaks a wing at its stripe
# (scripts/title_scene.gd poke). Clicks on the buttons never get here.
func _on_click(event: InputEvent) -> void:
	if (_live == null and _pack == null) or _page != "" or _time < 24.7:
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and _root.size.x > 0.0:
		if _pack != null:
			if _pack.try_hit(click.position / _root.size * DESIGN):
				_root.accept_event()
		elif _live.poke(click.position / _root.size * DESIGN):
			_root.accept_event()


func _skip() -> void:
	if _skipped:
		return
	if _starting:
		start_at_menu = true
		return
	if _splash != null:
		_splash.finish()  # finished mounts the title pack synchronously
	_skipped = true
	_menu.modulate.a = 1.0
	_time = maxf(_time, 24.7)
	if _pack != null:
		if _pack.is_inside_tree():
			_pack.begin_loop()
	elif _live != null:
		_time = maxf(_time, OPENING_SECONDS)
	elif _opening != null and _opening.is_playing():
		_to_loop()


func _play() -> void:
	open = false
	visible = false
	_theme.stop()
	if _pack != null and _pack.is_inside_tree():
		_pack.music.stop()
	if world != null and world.music != null:
		world.music.stream_paused = false
	play_requested.emit()
	queue_free()


func _place_dialog() -> void:
	PixelGrid.place_left(_root, _dialog)
	if _dialog.position.y < 6.0:
		_dialog.position.y = 6.0          # never off the top of the screen, however tall the page


func _begin(button_name: String, heading: String, parent_page := Callable()) -> void:
	_page = button_name
	_parent_page = parent_page
	_menu.hide()
	for child in _fields.get_children():
		_fields.remove_child(child)
		child.queue_free()
	_dialog.show()
	_dialog.reset_size.call_deferred()
	_place_dialog.call_deferred()
	_refit = 4
	var title := _label(heading)
	title.theme_type_variation = &"MenuHeading"


func _label(value: String) -> Label:
	var label := Label.new()
	label.text = value
	_fields.add_child(label)
	return label


# A label that wraps, as wide as the dialog's inside from the start. A wrapping label with no width of its own
# is one pixel wide for a moment when its text is set after it's made: it wraps a letter to a line, and the panel
# is left taller than the screen with everything off its top (Zachary, 29 Nov: "Start hosting" failed and showed
# an empty panel instead of saying why).
func _wrapped(value: String) -> Label:
	var label := Label.new()
	label.custom_minimum_size = Vector2(WRAP_W, 0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = value
	_fields.add_child(label)
	_refit = 4
	return label


func _button(caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(action)
	_fields.add_child(button)
	return button


func _back() -> void:
	# Escape, controller Back and the visible button step out one level.
	if _parent_page.is_valid():
		_parent_page.call()
		return
	_dialog.hide()
	_menu.show()
	_menu.restore_focus(_page)
	_page = ""


func _open_settings(from_new_game := false) -> void:
	_begin("Settings", "Settings")
	var display := _button(_window_label(), _toggle_display)
	display.name = "DisplayMode"
	var level := _label("")
	var volume := HSlider.new()
	volume.name = "MasterVolume"
	volume.focus_entered.connect(func(): level.add_theme_color_override("font_color", Color("98472e")))
	volume.focus_exited.connect(func(): level.remove_theme_color_override("font_color"))
	volume.max_value = 1.0
	volume.step = 0.05
	volume.value = float(world.volumes.master) if world != null else float(_prefs.get_value("audio", "master", 1.0))
	var show_level := func(value: float):
		level.text = "Master volume   %d%%" % roundi(value * 100.0)
	show_level.call(volume.value)
	volume.value_changed.connect(show_level)
	volume.value_changed.connect(_volume_changed)
	_fields.add_child(volume)
	_wrapped("Alt+Enter switches display mode. M toggles music.")
	var new_game := _button("New game...", _open_new_game)
	_button("Back", _back)
	if from_new_game:
		new_game.grab_focus()
	else:
		display.grab_focus()


# Settings > New game: erase the save and start over on the character screen (21 Nov, for testing the creator).
func _open_new_game() -> void:
	_begin("Settings", "Start a new game?", _open_settings.bind(true))
	_wrapped("This permanently erases your current save, including your farm, items, credits, friendships and character. You'll start again on day one.")
	_button("Cancel", _back).grab_focus()
	_button("Erase and start over", _erase_and_restart)


func _erase_and_restart() -> void:
	if world != null and world.has_method("_new_game"):
		world._new_game()


# Co-op (29 Nov, scripts/net.gd): Host opens your own save to a friend; Join plays on a friend's station.
func _open_coop(from_join := false) -> void:
	_begin("Coop", "Co-op")
	_wrapped("Play your station with a friend over the internet. With Hamachi, both join the same network first.")
	var host := _button("Host my station", _open_host)
	var join := _button("Join a friend", _open_join)
	_button("Back", _back)
	if from_join:
		join.grab_focus()
	else:
		host.grab_focus()


func _open_host() -> void:
	_begin("Coop", "Host my station", _open_coop)
	var where: Array = NetLink.addresses().slice(0, 4)
	_wrapped("Give your friend this address:")
	_label("\n".join(PackedStringArray(where)) if not where.is_empty() else "(none found: is Hamachi on?)")
	_wrapped("Port %d (UDP). You'll both play your save." % NetLink.PORT)
	_wrapped("").name = "Note"
	_button("Start hosting", _host_now).grab_focus()
	_button("Back", _back)


func _host_now() -> void:
	if world == null or world.link == null:
		return
	var err: String = world.link.start_host()
	if err != "":
		_coop_message(err)
		return
	_play()
	world._toast("Hosting co-op on port %d. Your friend can join now." % NetLink.PORT)


func _open_join() -> void:
	_begin("Coop", "Join a friend", _open_coop.bind(true))
	_wrapped("Enter the host's address.\nHamachi IPs start with 25.")
	var box := LineEdit.new()
	box.name = "Address"
	box.placeholder_text = "25.x.x.x"
	box.text = str(_prefs.get_value("coop", "last_address", ""))
	box.text_submitted.connect(func(_t): _join_now())
	_fields.add_child(box)
	_wrapped("").name = "Note"
	_button("Join", _join_now)
	_button("Back", _back)
	box.grab_focus()
	if world != null and world.link != null and not world.link.status.is_connected(_coop_message):
		world.link.status.connect(_coop_message)


func _join_now() -> void:
	var box := _fields.get_node_or_null("Address") as LineEdit
	if box == null or world == null or world.link == null:
		return
	_prefs.set_value("coop", "last_address", box.text.strip_edges())
	_prefs.save(PREFS_PATH)
	var err: String = world.link.start_join(box.text)
	if err != "":
		_coop_message(err)


# What's happening, or what went wrong, under the page's text.
func _coop_message(text: String) -> void:
	var note := _fields.get_node_or_null("Note") as Label
	if note == null:
		note = _wrapped(text)
		note.name = "Note"
	note.text = text
	_refit = 4


func _open_quit() -> void:
	_begin("Quit", "Quit Echo Landing?")
	_button("Cancel", _back).grab_focus()
	_button("Exit to desktop", get_tree().quit)


func _is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


func _window_label() -> String:
	return "Display: fullscreen" if _is_fullscreen() else "Display: windowed"


func _toggle_display() -> void:
	_set_fullscreen(not _is_fullscreen())
	_prefs.set_value("display", "fullscreen", _is_fullscreen())
	_prefs.save(PREFS_PATH)
	var display := _fields.get_node_or_null("DisplayMode") as Button
	if display != null:
		display.text = _window_label()


func _set_fullscreen(enabled: bool) -> void:
	if enabled == _is_fullscreen():
		return
	if world != null and world.has_method("_toggle_fullscreen"):
		world._toggle_fullscreen()
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED)


func _set_volume(volume: float) -> void:
	var master := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(master, volume <= 0.0)
	AudioServer.set_bus_volume_db(master, linear_to_db(maxf(volume, 0.001)))


func _volume_changed(amount: float) -> void:
	if world != null:
		world.set_volume("master", amount, false)
		return
	_set_volume(amount)
	_prefs.set_value("audio", "master", amount)
	_prefs.save(PREFS_PATH)
