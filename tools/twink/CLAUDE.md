# Twink Helper data (tools/twink)

Builds `MyForeverSuite_TwinkHelper/Data.lua` + `Guide.lua`:
`luajit tools/gen_twink.lua "D:/World of Warcraft/_forever_/Interface/AddOns"` (runs `build.lua`, then the
`src/*.lua` files; `out/` is gitignored scratch). Test: `luajit tools/test_newmodules.lua .`.

## src/ (Lua data files; each sets fields on `ns.Data`)

| File | What | Made by |
|---|---|---|
| `Core.lua` | brackets (19/29/39/49/59), rank points, XP items/buffs | hand |
| `Static.lua` | XP rules, legacy talents, races, WSG vendors, consumables per bracket, prep, ranks, macros, hotfixes | hand |
| `Builds19.lua`, `Mocha19.lua` | level 19 class guides (forevertwinking.com, Mocha's guide) | generated, then hand-edited |
| `GearFB.lua`, `FBExtra.lua` | foreverbattlegrounds.com BiS + race/WSG notes | `fbscrape.py` |
| `Hand.lua` | forevertwinking hand-picked BiS (29/39) | hand |
| `FU.lua` | foreverupgrade.com outfits 29/39 | `fufetch.py` + `fuparse.py` |
| `Specs.lua` | damagemeters.com PvP talent specs 29/39 + class notes | `dmparse.py` |
| `Picks.lua` | extra trinket/item picks per bracket | hand |
| `Stacking.lua` | consumable stacking kinds | `stacking.py <ForeverDB dir> <datamine dump>` |
| `Pets.lua` | hunter pets per spec/bracket, training plans, best tames | `pets.py` |

- Builds are `{ name, spec, faction, slots = { [slot] = { id, alt... } }, enchants, talents, notes }`; item ids
  resolve to names/levels/sources through ForeverDB in `build.lua` (sources: quest, dungeon drop, AH = not bind
  on pickup per atlas1000's `build/db2/ItemSparse.csv` `Bonding`, or seen in ForeverDB `ahprice`).
- forevertwinking.com pages: `https://forevertwinking.com/guides/<class>-<bracket>-gear`; the
  `update19.py`-style scraper lived in the scratchpad: parse the page's JSON build blocks (random-enchant items
  appear as "id:suffix").
- Talent names/ranks must match **Forever's** trees (Classic guide builds often don't fit; Warcraft Tavern's guides
  are Classic: skip them).
- forevertwinking.com re-simulates pages (e.g. Dec 11, Dec 24): when a page changed, rebuild that build's whole gear
  list from the page instead of patching slots. Its builds come from an API selected by cookies `ft-bracket`,
  `ft-class`, `ft-race`, `ft-spec`.
- Forever renamed some consumables (9206 "Elixir of Greater Strength", "Elixir of Ogre Strength", "Elixir of Fire
  Power"); match by id, not Classic names. Items above a bracket's level don't belong in its consumables.
- Scoring gear for a bracket: drop 0% "drops" and quest rewards whose quest min level is above the bracket.
- Generators must write LF (open output with "wb").

## Pets (pets.py)

Inputs: `pet_abilities.json` (Petopia abilities page), `pet_beasts.json` (745 beasts by npc id from Petopia's
family + look pages, parsed by `petopia_looks.py <download dir> pet_beasts.json`). Outputs Pets.lua plus the
Data.lua of PetTooltip and PetEncyclopedia. `NEW` = abilities new in Forever (training cost unknown → -1).
Faction zone sets `ALLIANCE_ONLY` / `HORDE_ONLY`; everything else (Zephras Isle too) counts for both.
