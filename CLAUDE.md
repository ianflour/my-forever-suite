# My Forever Suite (MFS)

One addon made of a core (`MyForeverSuite/`) and ~170 load-on-demand module addons
(`MyForeverSuite_<Module>/`). GPL-3.0. CurseForge 1882064. What each module does: `MODULES.md`
(generated; grep it instead of opening modules). Borrowed code/data and licences: `CREDITS.md`.
Tools, tests and generators: `tools/` (see `tools/CLAUDE.md`).

## Layout

- `MyForeverSuite/`: core. `Core.lua` (module system, `ns.NewModule`, events), `Packs.lua` (loads a module's
  folder when it's on; situational `loadWhen`), `Manifest.lua` (**generated**: every module's name, options,
  category, so settings work without loading packs), `API.lua` (`MyForeverSuiteAPI.v1`, used by atlas1000),
  `Commands.lua`, `Settings/` (`Groups.lua` = settings groups + search keywords, `Profiles.lua`),
  `Locales/enUS/<Category>.lua` (module TITLE/DESC strings), `Lib/` (shared helpers), `Lib/Generated/` (generated data).
- `MyForeverSuite_<Module>/`: `<folder>.toc` (Version `@project-version@`, LoadOnDemand, Dependencies
  MyForeverSuite), `Pack.lua` (proxies the core namespace via `MyForeverSuite_Private`; don't change),
  `Strings.lua` (module-only strings, `ns.NewLocale("enUS")`), `<Module>.lua`, optional generated `Data.lua`.
- `MyForeverSuite_Lib*` folders are shared library packs (LibStatusBars, LibItemStats, LibBagClicks, ...).

## Module anatomy

```lua
local _, ns = ...
local L = ns.L
local module = ns.NewModule("Name", L.NAME_DESC, { enabled = false, someOption = true, layout = {} })
module.title = L.NAME_TITLE
module.category = "character"      -- settings category (units, items, quests, map, chat, interface, ...)
module.added = "1.36.0"            -- the version about to be tagged
module.options = { { key = "someOption", name = L.X, description = L.X_DESC } }
module.actions = { { name =, button =, description =, fn = } }   -- buttons in its settings page
module.internal = {}               -- what tests reach into
function module:OnEnable() self:On("EVENT", fn) ns.Slash.Add("KEY", "/cmd", fn, L.HELP) end
function module:OnDisable() ns.Slash.Remove("KEY", "/cmd") end
```
- `module.db` = its saved settings; `module.enabled`; `module.locked` when a rival addon runs (`Lib/Rivals.lua`).
- Optional `module.loadWhen` ("merchant", "auction", "battleground", "groupfinder") + `module.loadSlash`.
- Text sizing: `ns.Text.Width(fontString)` (unbounded width; size boxes to their text), long single-line labels
  get `SetWidth` + `SetWordWrap(false)` so they end in "..." instead of spilling.
- Helpers: `ns.Frames` (PortraitWindow, Inset, Button, Coalesce, Timer, Watcher), `ns.Menus.SetupDropdown`,
  `ns.Slash` (Add/Remove/MacroAction), `ns.Colors`, `ns.Money`, `ns.Prices`, `ns.QuestieDB`, `ns.WorldMap`,
  `ns.Confirm`, `ns.Talents`, `ns.Spellbook`, `ns.Professions`, `ns.CombatLogRestricted()`.
- Good window model to copy: `MyForeverSuite_RecipeSources/Finder.lua` or `MyForeverSuite_PetEncyclopedia`
  (PortraitWindow + dropdowns + SearchBoxTemplate + WowScrollBoxList).

## Code style

- **Lua files have no indentation** (every line starts at column 0). Keep it that way. Tests in `tools/` use 2 spaces.
- Locals at the top (`local format, pairs = string.format, pairs`), comments explain why.
- Player-facing text only through `L.*` strings; plain, short English.
- WoW Forever returns **secret values** in combat/restricted contexts: guard API results with
  `ns.IsText`, `ns.IsTrue`, `ns.IsNumber` (Lib/Secret.lua) before comparing or concatenating.
- Never write fields on Blizzard frames (taint); use SetPoint/SetScale/hooksecurefunc. Never open Blizzard
  Settings directly: use `ns.OpenSettingsCategory`. Combat log may be restricted: check
  `ns.CombatLogRestricted()` before registering COMBAT_LOG_EVENT_UNFILTERED.
- Quest data only from `ns.QuestieDB` (never ForeverDB quest tables); Questie itself is off.

## Adding a module (all steps, or tests fail)

1. `python -I tools/new_pack.py <Name>` (creates folder, TOC, Pack.lua, Strings.lua, <Name>.lua). Fix the TOC
   `## Title` suffix to a readable name and add `Data.lua` to the TOC if any.
2. `L.<NAME>_TITLE` / `L.<NAME>_DESC` in `MyForeverSuite/Locales/enUS/<Category>.lua`.
3. Add to a group list and a keywords line in `MyForeverSuite/Settings/Groups.lua`.
4. Add to `tools/packs.txt` and to the module list in `tools/sim.lua` (~line 64).
5. `luajit tools/build_manifest.lua .`, `luajit tools/gen_pkgmeta.lua .`, `luajit tools/gen_modules_md.lua .`
6. A `tools/test_<name>.lua`.
7. Junction into AddOns (see the workspace CLAUDE.md); the user must restart the game, then turn it on.

## Release (no asking; the user wants every finished change released)

1. New section at the top of `CHANGELOG.md` (`## X.Y.Z` + bullets: **Module:** what changed, for players).
2. All tests (PowerShell; sim in a job because it can hang):
   ```powershell
   Set-Location C:\Users\0\code\my-forever-suite; $f=0; foreach($t in Get-ChildItem tools\test_*.lua){ $o = luajit $t.FullName . 2>&1; if($LASTEXITCODE -ne 0){$f++; "FAIL $($t.Name)"; $o | Select-Object -Last 4} }; "failed files: $f"; $j = Start-Job { Set-Location C:\Users\0\code\my-forever-suite; luajit tools/sim.lua . 2>&1 | Select-Object -Last 1 }; if (Wait-Job $j -Timeout 240) { Receive-Job $j } else { "sim timeout"; Stop-Job $j }
   ```
   Need `failed files: 0` and `missing: 0`.
3. As separate commands (a combined one gets denied): `git add -A`, `git commit -m "..."`, `git push`,
   `git tag vX.Y.Z`, `git push origin vX.Y.Z`; later `gh run list -L 1` (no `sleep && gh`: blocked).
   TOCs never change (`@project-version@`); a repo copy reports "dev".

## Generated files (edit the generator, not the output)

| Output | Generator | Source |
|---|---|---|
| `MyForeverSuite/Manifest.lua` | `tools/build_manifest.lua .` | module files |
| `.pkgmeta`, `MODULES.md`, `CURSEFORGE.md` | `tools/gen_pkgmeta.lua`, `tools/gen_modules_md.lua` | modules |
| `MyForeverSuite_TwinkHelper/Data.lua`, `Guide.lua` | `luajit tools/gen_twink.lua "D:/World of Warcraft/_forever_/Interface/AddOns"` | `tools/twink/` |
| `MyForeverSuite_PetTooltip/Data.lua`, `MyForeverSuite_PetEncyclopedia/Data.lua`, `tools/twink/src/Pets.lua` | `python -I tools/twink/pets.py` | `tools/twink/pet_*.json` (Petopia) |
| `MyForeverSuite_RecipeSources/Data.lua` | `tools/gen_recipes.lua <AddOns>` | ForeverDB |
| `MyForeverSuite_Attunements/Data.lua` | `tools/gen_attunements.lua <AddOns>` | ForeverDB |
| `MyForeverSuite_ItemUses`, ProfessionLeveling data | `tools/gen_itemuses.py`, `dump_skilling.lua` + `gen_skilling.py` | ForeverDB + datamine dump |
| `MyForeverSuite_WhatsTraining/Trainer*.lua` | `tools/convert_whatstraining.lua <AddOns>` | What's Training addon (MIT) |
| `MyForeverSuite_WaylaidCrates` data | `tools/gen_writs.lua`, `tools/gen_waylaid.lua` | Crate-O-Matic, CommerceAuthority (MIT) |
| `MyForeverSuite_MapReveal/Overlays.lua` | `python -I tools/gen_overlays.py <dump> MyForeverSuite_MapReveal/Overlays.lua` | datamine dump (WorldMapOverlay, WorldMapOverlayTile) |
| `MyForeverSuite_MuteSounds/SoundData.lua` | `python -I tools/gen_sounddata.py <dump>` | datamine dump (Mount, MountXDisplay, CreatureDisplayInfo, CreatureModelData, CreatureSoundData, SoundKitEntry) |
| `MyForeverSuite_Enchants/Data.lua` | `python -I tools/gen_enchants.py <AddOns> <dump>` | datamine dump (SpellEffect, SpellItemEnchantment, SpellEquippedItems, SpellName) + ForeverDB |
| `MyForeverSuite/Lib/Generated/QuestHidden.lua` | `tools/gen_questhidden.lua` | Questie's correction lists |

After a **ForeverDB update** rerun gen_twink, gen_recipes, gen_attunements, gen_itemuses + skilling, gen_enchants.

Big data tables are stored compact (`tools/compact_rows.lua`, run by those generators): each row is a string,
turned into a table on first lookup (weak cache). Read rows with `internal.X[id]`, walk them with `internal.XEach()`;
rows are read-only. Professions' `recipes` has no generator: its rows are hand-edited tab-separated strings.
`Lib/Generated/QuestHidden.lua` is text unpacked on first read. Login work belongs at first use (window open,
first tooltip), not in OnEnable.

## Things that went wrong before

- A module folder without an AddOns junction can't be turned on in game.
- Tests that pin ForeverDB values (drop chances, positions) break on ForeverDB updates: use made-up ids.
- Test fixtures need a non-empty char DB (`MyForeverSuiteCharDB = { known = true }`), or the first-login
  profile turns every module off.
- The test harness frames are placeholders: no ScrollBox, dropdown or template behaviour; test logic via
  `module.internal`, not windows.
- Errors that only show the suite's `Core.lua` dispatch or `BugTracker` in the stack are often another
  addon's blocked action recorded by BugTracker (e.g. RXPGuides' level-up emote).
- Rival addons lock modules (`Lib/Rivals.lua`): ForeverTwink → TwinkHelper, What's Training → WhatsTraining,
  Leatrix Plus, ForeverRecipes → RecipeSources, etc. `/mfs blocked` lists them in game.
- Helpers that **don't exist** (sessions invented them): `ns.IsSecret` (use `ns.IsReadable`),
  `ns.EditMode.Active` (it's `IsActive`), option key `values` (it's `choices`). Grep `MyForeverSuite/` before using one.
- Hooking a Blizzard mixin on every update (RecipeSources on the recipe view) stacked hooks until a C stack
  overflow: hook once, guarded by a flag.
- Suite windows on a strata above the game's windows covered bags/character sheet: use normal strata.
- Players share first names on Forever: identify characters by the full `Name-Suffix` (mail, alts).

## Module notes not obvious from the code

- CompactMinimap drawer: LibDBIcon buttons use SetFixedFrameStrata/Level, so the drawer unlocks, sets, re-locks them;
  it's anchored at creation because WIM reads GetLeft() of collected buttons.
- QuestTracker's own list hides Blizzard's tracker Questie-style (alpha 0 + Hide out of combat).
- UndercutScan: one SendSearchQuery per item key, first page only; your own rows aren't competitors.
- Waylaid Crates: Crate-O-Matic's and ForeverDB's writ rep (75/125/200) is pre-hotfix; don't use it.

## User decisions (don't undo)

New modules start off; a new character starts with every module off. Profession Cooldowns: only cooldowns ≥ 3 h.
Auto Gossip never picks or remembers "set hearthstone". Trinket Menu shows no tooltips. The minimap drawer and the
MFS button menu stay open until clicked again. Farm: 5 instances per hour, no daily cap. Situation Gear swaps the
Argent Dawn trinket only where kills still give rep.

## Taint and Forever API traps (each one caused an error flood before)

- Taints Blizzard code, don't do it: writing any field on a Blizzard frame (`LootFrame.panelMaxHeight` → TallLootWindow
  retired); `EditModeManagerFrame:ClearSelectedSystem()`, `C_EditMode.SetActiveLayout`; opening/closing the Settings
  panel from addon code while Edit Mode or the game menu is open; collapsing or re-sorting Blizzard's quest tracker
  (add/remove watches, focus a quest); changing the open world map's zone; opening quest details through the window
  manager (`ShowUIPanel`); filtering the Group Finder's own result list (its whispers then error).
- Safe routes: `C_Map.OpenWorldMap(mapID)`, the quest details popup directly, own lists/panels beside Blizzard ones,
  SetPoint/SetScale/hooksecurefunc, `ns.AfterCombat(fn)` for anything protected.
- `UnitPower` and many unit/threat numbers are secret in combat (Rotation compared one: 25,752 errors).
- Gone as globals on this client (namespaced versions exist): `GetSkillLineInfo` (use `ns.Professions`),
  `PickupSpell` (`C_Spell.PickupSpell`), `EquipItemByName` (`C_Item.`). Missing: `ChatFrame_AddChannel`,
  `CombatLogGetCurrentEventInfo`, event `SCRIPT_ERROR` (core skips unknown events). Check `../wow-forever-api` first.
- Frame names differ from Classic: zone text `MinimapCluster.ZoneTextButton`, zoom `Minimap.ZoomIn/ZoomOut`, the
  "sun" minimap icon is `AddonCompartmentFrame`; new-style tabs sit ~3 px apart (not 16 px overlap).
- The XP bar is hidden at level 60 and the rep bar needs a watched faction: no CVar brings them back.
