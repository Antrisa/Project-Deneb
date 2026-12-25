# What residents say

Added 25 December. About 1,300 lines for all 35 residents, and 114 short conversations you can overhear.

## How a line is picked

`scripts/resident_talk.gd` picks what someone says when you chat with them (two chats a day, as before).

1. **Something is going on.** News, a strange night, a holiday close by, a birthday, a gift you gave, a wound, a week away. At most one of these a day, the most pressing first, and news is only told once.
2. **The day's line** from `NpcData.DAY_LINES`, on the days they have one.
3. **Everything else:** their old lines, plus lines for 2, 4, 6 and 8 hearts, the season, things you've been through together, and dating. Lines you haven't heard come first, then the ones you heard longest ago.

News stays news for 12 days (a collapse for three). In a save from before this, what had already happened counts as old. In co-op each player has their own memory of what they've heard, and the news is shared.

## Where the lines are

| File | What's in it |
| --- | --- |
| `scripts/talk_station_a.gd`, `_b.gd`, `_c.gd` | The station's residents |
| `scripts/talk_everlight.gd` | The seven villagers. Everlight has no seasons, so a season there means the station's |
| `scripts/talk_anytime.gd` | Lines from day one, before any hearts |
| `scripts/talk_events.gd` | Overnight events, the turn of the crop seasons, gifts that got eaten, shop greetings |
| `scripts/overheard_data.gd` | Conversations between two residents |

Each line has a "when", listed at the top of `talk_station_a.gd`. To add one, copy a line and change it. Keep it under 150 characters, or 80 for an overheard one.

To add a news topic, put its name in `TOPICS` and when it's true in `_happened` (both in `resident_talk.gd`), then write `news:<topic>` lines.

## Overheard conversations

`scripts/overheard.gd` shows them in small bubbles when two people who have one are settled near each other, near you and on your screen. The first starts about five seconds after you arrive, then every 22 to 40 seconds. Nothing pauses for them, and they stop if you talk to someone.

## Checks

```
python3 tests/check_talk_lines.py
godot --headless --script res://tests/resident_talk_test.gd
```
