# Character tools

Use the [player art guide](../../pilot_motion/README.md) to edit and export the 16 × 32 wardrobe. After the first Godot import, `bake.gd` refreshes the five fallback sheets and the datapad portrait. The [Aseprite studies](../../../artwork/crew/pilot/) show the two starter looks.

The old Python sketches in this directory document the previous player and its dye layout. Running `build_layers.py` or `gear.py` in place would overwrite the current exports.

The walk atlas is 24 × 48 per cell. Columns face south, north, west and east. Each choice has a standing row and four walking rows, played in order 1, 3, 2, 4. Keep the indices of the 14 hairstyles, 10 tops and 10 bottoms stable for saves, multiplayer and `ShopData.OUTFIT_LOOK`.
