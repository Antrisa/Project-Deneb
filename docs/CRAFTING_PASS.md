# Echo Landing: crafting and obtainability pass (10 Dec 2026)

Zachary: "the biggest hurdle we found was crafting - recipes not in game - non obtainable furnature - gems usage in musem and in ring crafting". Built and checked headless in Godot 4.6.1 (parse check, `tests/crafting_gaps_test.gd`, the route, mail and heart-event checks); not played.

## What was wrong
- **98 decorations** could only be got from the Shift+F2 debug kit.
- **21 gems and minerals** were only good for selling: the museum took relics only, and there were just two rings in the game (both from caches).
- **Leftovers with no use:** the motor, helium-3, cinder hide, ember dust and the Leviathan scale.

## Decorations: where each comes from
- **Crafted anywhere** (the cheap basics, as `echo-landing-decorations.md` section 4 planned): the 13 floors (several per craft), the fences and gates, glow-lantern, wall lamp, glow-moss sconce, quartz crystal lamp, stool, crate seat, 13 potted plants and planters, glow-moss terrarium, chime mobile.
- **At a Manufacturing Hub:** glow-strip path (ember dust), string lights, lumen post, neon sign (helium-3), work table, deck lounger (cinder hide), hydro tower, fountain kit and water wall (a motor each), floor aquarium (2 glow tetras), kelp column (a ghost koi), holo-projector, arcade cabinet, ship model, relic case, trophy plinth (the Leviathan scale).
- **Shops:** Tobbin (patio, bistro and picnic sets, park bench, coffee table, floor and desk lamps; the duskwood bench once timber comes), Sesska (floor cushion, banner, rug), Bram (crates, barrel, bin, notice board, poster, hazard barrier and beacon, Moogli paper lantern; the Landing Day banner after you've been to Landing Day, the Refugee Night lantern after Refugee Night), Ix'ali (spear rack, armour stand), Tikka (tool rack), Rusk (jukebox, 1500), Okko (grown duskwood tree, 1200), Corvin (Everlight firefly jar; lumen fungus after the Warden's Hunt).
- **Rewards:** each Custodian's crystal statue the morning after its three bundles are done (old saves get theirs the next morning); the geode cluster, crystal spire and meteorite chunk from Tar'Besh's mineral letters.
- The Crafting page has two new filters, **Decor** and **Rings**, as there are now about 150 recipes.

## Rings (Manufacturing Hub, worn in the two Ring slots)
A gem on a bar. Effects are `ShopData.RING_EFFECTS` (read by `main.gd ring_bonus`), defence is `ShopData.WEAR`. Two rings with the same effect add up.

| Ring | Needs | Does |
|---|---|---|
| Agate | 2 lunar agate, copper bar | +1 defence |
| Olivine | 2 moon olivine, copper bar | crops +10% extra-harvest chance |
| Jasper | 2 regolith jasper, copper bar | foraging +10% extra-piece chance |
| Anorthosite | 2 anorthosite, iron bar | cutting rock costs 10% less energy |
| Ilmenite | 2 ilmenite, iron bar | geodes 50% more often |
| Bead | 3 orange glass beads, copper bar | fishing treasure twice as often |
| Basalt | 2 basalt glass, steel bar | +2 defence |
| Selenite | selenite rose, gold bar | skills learn 10% faster |
| Moon opal | moon opal, gold bar | fishing dial zones 10% wider |
| Spinel | 2 spinel, gold bar | walk 8% faster |
| Garnet | crater garnet, gold bar | +1 heart |
| Fire opal | fire opal, gold bar | blade +1 damage |
| Tranquillity | tranquillityite, gold bar | +30 energy |
| Void sapphire | void sapphire, titanium bar | mining +15% extra-piece chance |
| Armalcolite | armalcolite, titanium bar | gems and minerals ship for 20% more |
| Gloam pearl | gloam pearl, gold bar | gifts give 20% more friendship |
| Sunstone | sunstone, Precursor alloy | cutting rock costs 25% less energy |
| Sun garnet | sun garnet, Precursor alloy | +2 hearts |
| Dawn | dawn opal, Precursor alloy, 2 sun-crystal | +1 heart, +1 defence, 8% faster, skills 10% faster |

## Gems in the museum
- **Mineralogy:** eight more cases down the middle of the hall, four north and four south of the atrium (`tools/survey.py`, mirrored by hand in `map_data.gd`: the map wasn't rebuilt). 32 free cases now hold the 11 relics and the 21 gems and minerals (`ItemData.MINERALS`), one of each.
- The donation view takes gems too, and its tray pages when you carry more than fit.
- Tar'Besh stops you to ask about a gem only in his museum; outside, only relics, so carrying quartz doesn't hijack every chat.
- **Thanks:** relic thanks count relics only, as before. Minerals: letters at 5 (geode cluster), 10 (crystal spire) and 15 (meteorite chunk), and 2500 scrip with all 21.

## Art still needed (placeholders now)
- **19 ring icons** (`art/items.png` slots 376-394): recoloured from the Leech and Sunfire rings by `tools/dev/ring_icons.py`.
- **21 mineral case pictures** (`art/museum/mineral_<id>.png`): the item icons, cut by `tools/dev/mineral_exhibits.py`.

## Not done here
- Most fish still only sell (two are used by the aquarium and kelp column). Fish ponds, more fish dishes or an aquarium collection would fix that.
- The ~175 drawn but unused icons (machines, crops, dishes, mining gear, armour sets).
- Prices and ring strengths are first guesses.
