# The notice boards

Two boards carry a week of side quests: the bulletin board on the Concourse fountain and the notice board in Elder Ilvessa's house on Everlight (once you've landed there). New notes go up on Monday and unfinished ones come down on Sunday night. There's no penalty for leaving one.

- The station gets six little notes and one big order. Everlight gets four and one.
- Little notes are requests (bring things), errands (go and talk to somebody) or hunts (beat some creatures).
- A big order takes its goods a few at a time and adds a gift to the pay.
- Take as many as you like. In co-op either player can take a note, and both can add to it.

## Files

- `scripts/board_data.gd`: every note. Add a quest here and it joins the draw.
- `scripts/bulletin_board.gd`: the weekly draw, what can be asked for, hand-overs, pay, the Journal lines.
- `scripts/board_view.gd`: the screen. `scripts/board_flag.gd`: the paper that bobs over a board with unread notes.
- `tools/dev/bulletin_board.py`: draws `art/board/`.

## What can be asked for

`can_get` only allows what a player could have by Sunday. Crops use the optional `seasons` list on each entry of `CROPS` in `main.gd` and need time to ripen; an open Wellspring Farm lets short crops through all year. Fish follow `fishing.gd` by season, dishes need a known recipe with ingredients you can get, and ores need the cavern floor they come from. Last week's notes are held back while there are others.

## Pay

Requests pay 1.7 times what the goods sell for and big orders twice, but never more than a shop charges for the same goods.

## Check

`godot --headless --script res://tests/bulletin_board_test.gd`
