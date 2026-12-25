# Overnight events

Now and then something happens while everyone sleeps. A few seconds of night play over the day summary (any key skips them), S.A.R.A. says what it left once the summary closes, and the morning is different. It averages about one a week, never within three days of the last one, never on a holiday, a wedding morning or a morning with season news, and never before day 6. The same kind waits 14 days before it can come round again.

| id | What it does | Can happen once |
|---|---|---|
| `meteors` | 3 to 5 meteorites in the field: ore by how deep you've been, a geode in each, a chunk to keep in the last one cut. They stay up to 10 days. | Job's quest has begun |
| `night_bloom` | The fullest 5 x 5 patch of crops ripens | 4 unripe crops stand together |
| `lost_cargo` | Salvage in the Spaceport terminal, that day only | always |
| `power_surge` | Every working machine is finished | a machine is busy |
| `tremor` | Ore veins hold twice as many cuts, that day only | Job's quest has begun |
| `night_visitor` | A gift at your door, that day only; a crystal spire the first time | always |
| `field_pests` | 2 or 3 crops back to sprouts, shells left behind. Hydroponic beds are safe. | 8 crops growing in open soil |
| `wild_aurora` | Everlight forage doubled, that day only | you've been to Everlight |
| `windfall` | Timber on the ground in Timber Reach, that day only | you've been to Everlight |

The rules are in `scripts/night_events.gd`, the night scene in `scripts/night_scene.gd`. The odds are the constants at the top.

## Reacting to one

`main.gd night_events.last_night()` is the id of last night's event, or `""`. `nights_since(id)` is 0 that morning, 1 the next day, and -1 if it has never happened. `where()` is the area it touched.

## Trying them

In a debug build, Ctrl+Shift+F2 sleeps and makes the next possible event happen. Press it again the next morning for the one after.

## Co-op

The host's game decides, before the morning's save, so the guest wakes to the same event. Meteorites are ore nodes like the mine's (five places kept for them after the mine's veins), so cuts are shared the same way. Loose goods use `spilled_goods.gd`, one pickup per stack.

Checks: `tests/night_events_test.gd` and `python3 tests/coop/run_pair.py night_events`.
