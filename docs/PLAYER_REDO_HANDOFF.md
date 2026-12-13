# Echo Landing: redo the player character and animations (handoff, 13 Dec 2026)

For a new Codex chat working on `antrisa/project-deneb`. Push straight to the `art24` branch: no pull requests and no new branches. Before every push, fetch `art24` and merge it in.

The reference pack is `Echo_Landing_Player_Redo_Refs.zip`. It holds the current sheets enlarged on magenta with the cell grid drawn in cyan, the colour masks, two held tools and a resident walk sheet as a style reference. Every file in it is also in the repo. You can read the native files directly.

## Goal

Zachary wants the player redrawn so the character matches the redrawn world: the round-2 art and the residents' sheets. The animations should feel better too. Keep the game working the whole time. The character screen, recolouring, every action pose and the held tools must all still line up.

## How the player is built now (read the code first)

- `scripts/player_maker.gd` builds the player's sheets at runtime from layers in `art/player/`. Layers draw in this order: `bottoms`, `faces`, `tops`, `hair`.
  - Each layer is **96 × 2400**: 4 directions across and 50 rows of 24 × 48 cells.
  - The columns are south, north, west and east.
  - The rows are 10 choices. Each choice is 5 rows: stand, contact A, contact B, passing A, passing B. Walking plays rows 1, 3, 2, 4.
- Every layer has a `_mask.png` that decides which pixels the character screen recolours:
  - red is the layer's main colour (hair, top, bottoms or skin);
  - green is skin;
  - blue is the eyes.

  How strongly a channel is lit sets the shade (`DIVISOR` in player_maker.gd). Draw the art in a neutral mid-tone ramp so the tint reads well in every `PALETTES` colour.
- Names of the 10 hairstyles, tops and bottoms are in `player_maker.gd` `NAMES`. All 10 face slots hold the same face, and the game offers no face choice. There is one body. Gender only sets pronouns.
- `art/player/action_tops.png` is **960 × 960**: 10 tops across (96 each) and 20 rows of poses (`scripts/player_poses.gd`):
  - Carry rows: CARRY plus the four carry walk rows. These follow the walking legs.
  - Then GRIP, LIFT, STRIKE, POUR, WINDUP, SWEEP, FOLLOW, REACH, SHOW_ITEM, BRACE, RECOIL and RECOVER.
  - Then WATER_GATHER, WATER_RAISE and WATER_READY.

  Only the top layer changes in action poses. Bottoms stay on the standing frame. Head and hair shift by `HEAD` offsets per pose.
- `player_poses.gd` `PALM` is the pixel each pose's hand holds the tool at, for south, north and east (west is mirrored). Held tools are 96 × 96 images in `art/tools/<tool>/<direction>.png`, centred on that grip. **If you move a hand, update `PALM` (and `HEAD`) to match**, or every tool floats.
- `art/player/watering_arm_mask.png` (960 × 384) cuts the camera-side sleeve for the watering rows so it draws in front of the can.
- `art/player.png` (96 × 240), `art/player_actions.png` (96 × 960) and `art/player_watering_arms.png` are the default look baked into flat sheets. They're the fallback, used before a save loads. Rebuild them from the maker after the layers change.
- Clothes worn from the shop show on the player through `ShopData.OUTFIT_LOOK` (scripts/shop_data.gd): an outfit picks a top or bottoms choice and a colour.
- Cell rules: native 24 × 48, foot pivot (12, 45), drawn in-game at 2/3 scale on the 24-pixel grid. Feet sit at the same spot in every frame, or the character jitters.

## What to make

1. A new base look: head, face, body proportions, and a walk cycle in four directions. The size is the same 24 × 48 cell. Match the residents' current style (see `refs/style_resident_ana_walk_x6.png` and `art/<resident>/`): Stardew-like charm, 1-pixel coloured outline and light from the top left. **Never copy or trace Stardew Valley art.**
2. All 10 hairstyles, 10 tops and 10 bottoms in the 5 walk rows and 4 directions, with masks.
3. All 20 action rows for each of the 10 tops, plus the watering arm mask. Keep the poses readable at 1x: a clear windup, strike and follow-through for tools, and a lift for showing an item.
4. Optional, if Zachary agrees: a smoother walk (more frames). That needs code changes in `scripts/walk_cycle.gd`, `scripts/player.gd` and the maker's 5-row layout. Ask before you change the format.

Image models can't draw an exact small sprite. Ask for a big picture where each art pixel is an 8 × 8 block, on flat #FF00FF. Then reduce it by 8 with nearest-neighbour and snap every pixel to the master palette (`tools/dev/art_handoff/all_art.py` `PALETTE`). `tools/dev/art_handoff/all_import.py` does exactly this for the art redo. Use it, or follow the same method.

## Checks before you push

- Run the tests with a timeout. A failed `assert()` hangs Godot.
  - `tests/player_art_test.gd`, `tests/player_model_test.gd` and `tests/walk_cycle_test.gd` must pass.
  - So must anything else that loads the player (social, anniversary_table, zaas_animation and paper_lanterns have needed updates after player art changes before).
  - Godot 4.6.1 headless can run them.
  - Run `godot --headless --import` first, or the tests see the old textures.
- Take in-game screenshots: walk in all four directions, hoe, water, mine with the laser, swing a sword, carry, and show an item. Do it with two or three different looks from the character screen. The screenshot method is in the project's dev notes: xvfb-run with `--rendering-driver opengl3`, and hide `scene.title` and `scene.creator`.
- Never commit Godot's generated `.import` and `.uid` files.
- Show Zachary before-and-after sheets and let him pick before you replace the whole set. He judges art by eye and has turned down art that "just isn't the same" before.
