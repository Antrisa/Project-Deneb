# Checking this build

Run from the project folder:

```
python3 tests/check_routes.py
python3 tests/check_heart_events.py
python3 tests/check_mail.py
godot --headless --editor --import --quit
godot --headless --script res://tests/concourse_test.gd
godot --headless --script res://tests/player_art_test.gd
godot --headless --script res://tests/player_model_test.gd
godot --headless --script res://tests/walk_cycle_test.gd
godot --headless --script res://tests/social_test.gd
godot --headless --script res://tests/paving_test.gd
godot --headless --script res://tests/heart_events_test.gd
```

For a visual review, run the game and press F11 to cycle the promenade landmarks at 14:35. F10 toggles the overview. Close the overview for interaction checks. Test both sides of each entrance, chair direction, board/calendar selection and the elevator return journeys. Normal movement must not trigger the new portals automatically.

The new exterior art is a first integrated implementation of the approved moon-base layout. Other districts and room interiors have not received this art pass.

## Sound and atmosphere

After importing the project, run these checks from the project folder. The pair runner starts two local Godot games with separate temporary profiles. Pass `--godot path/to/godot` to the runner if the executable is outside your PATH.

```
godot --headless --script res://tests/footstep_test.gd
godot --headless --script res://tests/environment_audio_test.gd
godot --headless --script res://tests/music_director_test.gd
godot --headless --script res://tests/holiday_audio_test.gd
python3 tests/coop/run_pair.py footsteps
python3 tests/coop/run_pair.py mixer
python3 tests/coop/run_pair.py soundscapes
```

For a listening check, use stereo and start with music off.

1. Walk past the plaza fountain from west to east. The water should move from right to left and fade as you leave.
2. Have a partner walk across the Wellspring bridge while you stand still. Listen for dirt changing to planks and back. Trade places and repeat in the iron bay to hear the short reflection.
3. Lower **Footsteps** on one client. That client should hear less of both walkers while the other client keeps its own levels. **Ambience** controls the water separately.
4. Turn music on with **M**. While a station song is playing, visit Bram’s for a few seconds and return. The station song should resume. At Wellspring, walk into the farmhouse. The music should continue as the stream fades and the fire comes into earshot.
