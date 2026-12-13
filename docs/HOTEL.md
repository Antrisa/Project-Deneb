# A weekend at Echo Landing

S.A.R.A. gets her first call on the Monday after Ivan falls. A transport arrives each Friday after that. Guests stay three nights and leave after Sunday's payment.

## Before Thursday night

1. In the hotel office, open **Rooms**. Use **Plan** to mark out walls and doors, then **Build** to furnish. The builder can use supplies from both the desk and the pack. It spends plain materials before silver and gold.
2. Enclose at least six interior tiles in a guest wing. Leave a walkable route from the lobby through a door to a spot next to the bed. Rugs can go underfoot. Each accessible room takes one guest. Close a room to hold it back from the next transport.
3. On **Lunch**, choose a recipe you know. Jasper and Moro teach several. The number beside a dish shows portions available and portions still needed for the whole stay, including prepared meals. The ingredients under it cover the portions that still need cooking.
4. **Add** moves enough supplies from your pack for complete missing portions. Use the pantry shelves to add fish or starred ingredients yourself. Once on the shelves, those ingredients are available to the bot. The bot uses prepared meals first, cooks at dawn and hands out free rations when supplies run short.
5. On **Income**, compare the weekend at its current settings with shipping the same food. The comparison includes shipping perks and the actual grades used. It excludes building costs and what you spent buying the supplies. Change a room, the menu or pantry contents and check again.

## While guests are here

The transport takes the best open rooms first. A one-star hotel can attract two guests, two stars four, three stars eight, four stars fourteen and five stars twenty. Demand scales between these marks. Up to fifteen people are visible walking around. All bookings contribute to the bill.

**Guests** shows today's room assignments, mood, lodging and lunch charges. **Income** includes tonight and the remaining nights through Sunday. Each morning fixes that day's meal and score. Changing the menu after breakfast affects future days. Closing a room reserves it for renovation after checkout. If the room or route to its bed is gone the next morning, that guest gets no service, leaves a poor rating and pays nothing for that day.

The Sunday lunch planner looks ahead to next Friday. Sunday evening's bill still covers Sunday. Check **Hotel** in the day summary for separate room and food totals and the change in rating. The desk keeps the last three payments until the next check-in. Older saves retain their bookings. If a meal was served before the save recorded costs, the shipping comparison says *Unknown* that day.

## How the bill works

* Room quality contributes up to 2.5 points. Size reaches 0.5 at 30 floor tiles. Comfort and decoration can each add one point.
* Lunch adds up to 1.5 points, with an extra half for the starlight soufflé. Lounge furnishings and station attractions together contribute up to one. The daily score is capped at five.
* The base nightly rate is 50 scrip per hotel star with a 1.75-star floor, before partner and accreditation bonuses. Room quality earns 60% to 100% of this rate. Mood then adjusts that guest's share.
* Each served meal earns 75% of the dish's plain shipping value plus 28 scrip per lunch point, rounded to whole scrip. Using a rare catch can make shipping it a better choice.
* The hotel rating moves by the average guest change each night, within one to five stars. The wallet posts one entry for lodging plus meals. Feeding guests never counts as shipping crops.

| Mood | Minimum score | Room multiplier | Rating change |
| --- | ---: | ---: | ---: |
| Angry | 0 | 0.30 | −0.16 |
| Neutral | 2 | 0.80 | 0 |
| Happy | 3 | 1.00 | +0.10 |
| Ecstatic | 4.25 | 1.20 | +0.22 |

## Regression checks

Run these scripts with Godot 4.6.1 from the imported project root. They use separate test saves.

```
godot --headless --script res://tests/hotel_trade_test.gd
godot --headless --script res://tests/hotel_capacity_test.gd
```

The trade test builds with the office controls, learns recipes, tests denied rooms and pantry choices, reloads the weekend and reconciles the forecast with the recap and wallet. The capacity test uses furnished wings and stocked meals. It runs the guest schedules at game speed in simulated time for three days and fast-forwards the hotel calendar to check accreditation.
