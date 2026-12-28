# MFS tools/ (never packaged)

Run everything from the repo root with `.` as the AddOns argument (the repo stands in for AddOns), except
generators that read installed addons: those take `"D:/World of Warcraft/_forever_/Interface/AddOns"`.

## Tests

- `luajit tools/test_<name>.lua .`: one test file; prints `N checks, M failing`, exits non-zero on failure.
- `luajit tools/sim.lua .`: loads every pack with mocked APIs and checks every `L.*` text exists
  (`missing: 0`). Can hang under Bash: run it in PowerShell `Start-Job` with a timeout (see ../CLAUDE.md).
- `sh tools/run_tests.sh`: all of them (what CI runs).
- `harness.lua`: `Harness(coreDir)` → `H.ns`, `H.tocFiles`, `H.run`, `H.loadAddon(addons, "MyForeverSuite_X")`.
  Its frames are placeholder mocks (no ScrollBox/dropdowns): test `module.internal` logic, not windows.
  Boilerplate: copy the top ~30 lines of `test_petencyclopedia.lua` (globals, `MyForeverSuiteCharDB = { known = true }`,
  load core, load pack, `check()` helper).
- **Harness quirks** (most "failures" in new tests are these, not bugs):
  - Every unknown global is auto-mocked (truthy, callable; `C_*` tables look present, uppercase globals come back as
    strings). Fake the modern API explicitly, set unwanted globals to `false` (nil brings the mock back), test
    existence with `rawget(_G, name)`. Loops over `SLASH_X1..n` never end: cap them; set `SlashCmdList = {}`.
  - `securecallfunction` / `ns.Call` is a mock, so OnEnable bodies don't run: call handlers directly.
  - `date`, `time`, `GetTime`, `Enum` are mocks: set `date, time = os.date, os.time` etc. in the test.
  - `CreateFrame` returns one shared mock (state leaks between tests): give the test its own fake frames.
  - Modules that capture globals as locals at load (`InCombatLockdown`, `GetTime`, `C_Item.*`) ignore later stubs:
    stub before loading the pack, or look the function up at call time in the module.
  - Mock `LootFrame:IsShown()` is truthy, `IsQuestFlaggedCompleted` says done, `PlayerHasToy` says owned: stub them.
  - Test output: stderr text isn't a failure; match `(?m)^FAIL` or the `N checks, 0 failing` line.
- Which test covers what: name matches the module (`test_<module>.lua`); grouped ones: `test_newmodules.lua`
  (TwinkHelper, Attunements and other newer modules), `test_leatrix.lua` (AutoAccept/AutoGossip/ChatTweaks/...),
  `test_classmodules.lua`, `test_combatmodules.lua`, `test_quicktools.lua`, `test_pvp.lua` (battleground modules),
  `test_settings.lua` (every module in a Groups.lua group), `test_rivals.lua`, `test_version.lua`.

## Module bookkeeping

- `new_pack.py <Name>`: scaffold a module folder.
- `packs.txt`: pack order for the manifest; every module listed once.
- `build_manifest.lua .` → `MyForeverSuite/Manifest.lua`; `gen_pkgmeta.lua .` → `.pkgmeta` (its ignore list is
  in the script); `gen_modules_md.lua .` → `MODULES.md` + `CURSEFORGE.md` (`curseforge_head.md` is the intro).
- `titles.lua`, `fields.lua`, `share_lists.lua`: helpers used by the above.

## Data generators

See the "Generated files" table in ../CLAUDE.md. Twink data: `tools/twink/` (own CLAUDE.md).
- `compact_rows.lua <file> <table>...`: turns one-line rows (`[id]={...}`) of a generated table into strings
  read on first use (weak cache); module code then walks it with `internal.<table>Each()` instead of `pairs`.
  Used by gen_recipes, gen_attunements, gen_itemuses, and once on Professions' hand-kept `recipes` (rows there
  are now tab-separated strings). Profession Leveling keeps a text per profession (gen_skilling.py), What's
  Training's TrainerData.lua builds only the player's class. Measured: about half to two thirds less memory.
`gen_itemuses.py` and `gen_skilling.py` need a datamine dump (SpellReagents, SkillLineAbility, SkillLine,
SpellEffect, ItemSparse): `python -I fdm.py dump --preset professions` in `c:/Users/0/code/forever-datamine`,
then pass `$(python -I ../forever-datamine/fdm.py latest)`.
