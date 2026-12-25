# Station scrip and production

The current prices live in [shop_data.gd](../scripts/shop_data.gd). The [recipe book](../scripts/item_data.gd) lists the inputs, batch sizes and station requirements. For bookings and meals, see [A weekend at Echo Landing](HOTEL.md).

## Getting started

* Bram and Jasper bring two self-watering beds, 15 potato seeds and 10 wheat seeds. A crop advances for each watered day. Planted on the first morning, the wheat can be harvested on day four and potatoes on day five.
* Job lends a mining tool. His first ore request pays 40 scrip and you keep the ore. The two public furnaces in Engineering take four ore per iron or copper bar. Copper finishes in 40 game minutes and iron in 60. For steel, load two iron bars and one carbon.
* For the ship, craft three hull plates and five coils from nine iron bars and ten copper bars. Tikka takes the parts in stages, charging 80, 150 and 110 scrip. Keep 40 scrip aside if ten wheat plots need replanting.
* The crate pays at bedtime and applies shipping perks. A specialist offers the base value immediately. Bram's counter pays 80% for most goods. Only raw crops settled by the crate count toward the straw hat. The first hat is free at 100 units. Milling, cooking, pickling, fulfilling orders and feeding guests earn no hat progress.
* The board offers a bonus over base prices once a day. Raising the delivery quantity above the request has no benefit.

## Growing seasons

The seasons are in `CROPS` in [main.gd](../scripts/main.gd) and follow Z's crop sheet.

| Season | Crops in the dome's open soil | Orchard fruit |
| --- | --- | --- |
| Spring | Crater potato, moon wheat, dust carrot | Moon-peach |
| Summer | Star tomato, sky bean, star aubergine, ion pepper, sun-lily | Star-apple |
| Autumn | Moon wheat, void onion, moon leek, nebula grape, ember aster | Sun-fig |
| Winter | None | None |

* Hydroponic beds and Wellspring Farm grow everything all year.
* When the season turns, crops that don't belong to the new one wither. Right-click them or use the hoe to clear the tile. A message warns you three days ahead and on the last day.
* Trees never wither. They grow from spring to autumn, fruit in their own season and stand bare in winter. Duskwood gives resin in every season but winter.
* Bram sells every seed all year and lists the current season's first.
* In a save from before the seasons, whatever was already planted can finish the season it's in.

`tests/crop_seasons_test.gd` and `tests/coop/seasons.gd` check these rules.

## What to build

After meeting the Sovereign in the Sanctum, the Mineral Soil Base offering takes 15 silica sand, 10 ice and five copper bars. Gather supplies in the caverns or buy sand from Tikka and ice from Rusk for a combined 340 scrip. The recipe arrives overnight. Place a sprinkler on a free soil square with dug tiles north, south, east and west.

The can skips wet tiles, sprinklers and hydro beds. A nearly empty can only spends water on dry plots. Upgraded tools still work their full row or square when there's enough water. A second pass over a finished patch spends no energy.

| Upgrade | Steel | Titanium | Precursor |
| --- | ---: | ---: | ---: |
| Hoe | 300 + 2 bars | 1,200 + 3 bars | 3,500 + 3 alloys |
| Watering can | 380 + 3 bars | 1,450 + 4 bars | 4,200 + 4 alloys |
| Mining tool | 450 + 4 bars | 1,500 + 4 bars and a circuit board | 5,000 + 5 alloys |

Craft a chest from one iron bar and six stone. A manufacturing hub needs three iron bars, two copper bars and two bricks. Stand beside it to make preserve jars with three glass panes, two iron bars and a copper bar. Jars take two days. For hotel construction, each pair of bricks now makes four wall sections.

## Selling or cooking

* On the Crafting page, grind one moon wheat into one sack of flour. Plain grain ships for 15 and flour for 20 before perks. High-grade wheat can be worth more as grain. A crop recipe takes plain stock first.
* A grilled fish ships for 60, or 84 with Artisan. A plain cave trout ships for 30, so grilling a catch doubles its base value. Buying one at Moro's for 96 just to grill and resell loses scrip. An expensive catch can be worth more raw.
* Croissants need flour and two milk powders. Fish meunière takes one fish, a moon leek, flour and milk powder. Existing recipe unlocks remain valid. Recheck the hotel pantry if either is on the menu.
* Compare the hotel's checkout estimate with the value of the actual pantry stock on the **Income** tab. For two rooms and six mess hall stews in the trade test, the hotel earns 1,240 scrip against 550 in shipping value. The 690 difference excludes construction.

## The mine survey

The Harbinger and Shepherd need three fire opals and two void sapphires between them. On 48 generated descents through floors 1–44, the median cavern held 36 geode nodes before skill bonuses. For comparison, 20,000 trials at Job’s geode counter without Thrifty took a median of 87 openings to see both sets of gems. One in ten trials took over 155. Counting nodes assumes the farmer finds and mines every one. Market trades, the Nest and other finds can make up the difference.

Meeting the Harbinger opens **Taking Soundings** at the survey console in the blue room in the southwest of the mine. Ride the lift to 10, 20 and 30 in any order. Use the brass drum beside each Navy cache, swap plates until every number matches the next, then record. The gold suggestion highlights a useful pair. Take all three traces back to Job for the three opals.

After meeting the Shepherd, the fourth pen wakes up. Bring the floor 40 recording to Job for two sapphires. Both payments are once per farmer, including on existing saves. Neither desk visit spends materials or replaces a repair. Save the stones for offerings or use them as you like. Opening the crate, or having looted it long ago, has no effect on the recorder.

Run `tests/soundings_test.gd` with Godot to check all 80 map and floor combinations, all 870 plate arrangements, both warning signs, both paper copies, lift stops and payments across a save and reload.

## Repeatable checks

Run from the imported project root with Godot 4.6.1.

```
godot --headless --script res://tests/economy_test.gd
godot --headless --script res://tests/first_seasons_test.gd
```

The market test walks all vendor tabs and rotating kiosk stock. It repeatedly applies batch recipes, cooking and machine conversions until the cheapest shop-funded cost stops changing. It checks the result against the crate with eight combinations of shipping perks, including two mineral rings. The comparison ignores labor, machine time, recipe fees and unlock costs, so it also catches a loop that would only pay back after many repetitions. Time-limited requests, stays, random rewards and growing plants are separate activities.

The two-season test begins with the welcome scene and uses the real wallet, mine, furnace, gear upgrades, farm actions, shipping crate, Sovereign donations and overnight simulation. It accelerates movement, interaction timing, store access and machine waits. It does not give the player money, crops, materials or completed quests. A scripted route helps compare tuning across changes. It cannot predict how long a person exploring the station will take.

| Checkpoint | Day on this route |
| --- | ---: |
| Repair the ship with enough cash for ten wheat seeds | 6 |
| Upgrade watering can and hoe | 11 and 14 |
| Settle the first hundred raw crop shipments | 17 |
| Offer the mineral bundle and install irrigation | 18 and 19 |
| Install manufacturing hub and preserve jars | 19 |
| Offer the harvest bundle and plant three fruit trees | 35 and 36 |
| Pick the first star-apple | by the end of summer |

Spring lasts 28 days and summer 31. With crop seasons on (25 Dec), this path finishes day 59 with 9,219 scrip and 410 raw crops shipped out of 446 units harvested. Before the harvest bundle, its star tomatoes come from the two starter beds or wait for summer. Different crop choices, skill rolls and reinvestment plans will change the totals.
