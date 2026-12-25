# Wellspring Farm

Take the northwest trail out of Everlight Falls. Repair the gate with three Duskwood and one Dusk resin from Timber Reach. Either farmer can do it. The path stays open on later visits.

The two earth fields have 450 planting spots between them. Two grassy clearings west of the house and south of the shed add 243 more. Everlight has no seasons, so every crop grows here all year, including in the station's winter. Use the hoe on either kind of ground, or set down sprinklers, hydroponic beds and equipment. Fill a can at the pump or face the water and use the can. Fish from the west bank or the short jetty.

The farmhouse has a bed, a stove and a dressing mirror. Sleeping there sets that farmer's next wake-up point. Sleeping in the station bed switches it back. The shed has a workbench, its own storage and space for machines. The outdoor shipping crate goes to Bram with the rest of the day's shipment.

## Keeping the maps in sync

The two farms have independent plot dictionaries. Agri keeps its existing save key. Wellspring uses `farm/spring_tiles` and starts empty on old saves. Overnight growth and automatic watering run on both maps regardless of location. The repair belongs to the shared world and the bed choice belongs to each player.

The outdoor layout starts in `tools/dev/everlight/sec_spring.py`. It defines the fields, crossings, fishing water, standing props and the two interiors. The step onto each porch, interior exits, workbench, storage and interaction anchors live in `tools/spring_farm.py`. Keep the 44 original tree slots in order when updating the maps.

Follow the sector build sequence in `tools/dev/everlight/install.py`, then run `python tools/build.py` from the project directory. The game uses the installed PNGs and generated map data directly. The terrain painter works at 24 pixels per tile. Gameplay uses 16 world units per tile.

`loam.py` generates four variations of each of 16 adjacent soil tiles. The exposed edges let the underlying surface show through, while internal seams join at full coverage. `agri_terrain.gd` connects tilled neighbours first and paints the watered portion in a second pass.

## Regression checks

Run `tests/check_terrain_tiles.py` and `tests/check_everlight_paths.py` with Python. After importing the project with Godot, run `tests/spring_farm_test.gd` and `tests/everlight_walk_test.gd` using `--headless --script` from the project directory. The farm check uses its own temporary save.
