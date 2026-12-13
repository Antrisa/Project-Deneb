# Player layers

Run these commands at the project root with Python, Pillow and Godot 4.6.

```sh
python tools/dev/crew/build_layers.py
python tools/dev/crew/gear.py
godot --headless --import
godot --headless --script res://tools/dev/crew/bake.gd
godot --headless --import
godot --headless --script res://tests/player_art_test.gd
godot --headless --script res://tests/player_model_test.gd
godot --headless --script res://tests/player_motion_test.gd
godot --headless --script res://tests/dead_rewards_test.gd
godot --headless --script res://tests/gear_and_shipping_test.gd
```

The Python keys draw at 24 × 48 with the feet anchored at (12, 45).
`heads.py` holds the face and hair, `boots.py` the legs and shoes,
`uniforms.py` the outfit details and `sleeves.py` the walk poses.
The equipment keys in `gear.py` include the dedicated hat icon in slot 432 of the item atlas.
Columns face down, up, left and right. Each choice has one standing
row and four walking rows, played in order 1, 3, 2, 4. Keep the index
of each choice stable for saves, multiplayer and ShopData.OUTFIT_LOOK.
There are 14 hair keys, 10 tops and 10 bottoms. Keep the order of
`heads.HAIR` in sync with `PlayerMaker.NAMES.hair`. The passing steps
allow one pixel of sway on the tails. Leave room for the head to lean
through the action offsets in `player_poses.gd`.

Run `python tools/dev/crew/resident_steps.py` to apply the four-beat
side steps to the resident and guest sheets. Check these with
`tests/walk_cycle_test.gd`, `tests/roster_with_zaas.gd` and
`tests/zaas_animation_test.gd` after importing the changes.

The hand keys in `gestures.py` pair with the grip points and row names
in `scripts/player_poses.gd`. The action front mask lifts the working
sleeve in front of long hair. The watering stencil lets the arms pass
over the handle. Check both on a dark and a light outfit when changing
a pose.

The moving aim sheet combines the brace pose and the four walking leg rows.
Godot composites the layers and writes the four fallback sheets and
the datapad portrait. The turnaround in `docs/player_turnaround_24x48.png`
is a separate illustration for comparison. Engine import caches and
generated script IDs are local.
