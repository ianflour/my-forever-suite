# My Forever Suite

Small additions and changes to the default UI of **WoW Forever**, in one addon: 155 modules for
the interface, quests, map, items, chat, your character and automation. Almost every module
starts off. Turn on only what you want in `/mfs`; a module that's off isn't loaded and uses no
memory.

- **[All modules](MODULES.md)**, with what each one does
- **CurseForge:** [project 1882064](https://www.curseforge.com/projects/1882064)
- **Licence:** GPL-3.0 ([LICENSE.txt](LICENSE.txt)); borrowed parts are listed in [CREDITS.md](CREDITS.md)

## Install

Install it with the CurseForge app, or download the zip from
[Releases](https://github.com/ianflour/my-forever-suite/releases) and unpack it into
`World of Warcraft\_forever_\Interface\AddOns`. You get one `MyForeverSuite` folder and one
`MyForeverSuite_<Module>` folder per module; keep them all. The game only loads the module
folders you turn on.

The quest features (quest pins, quest lines, attunements, secrets and more) need the
**QuestieDB** addon. Questie itself doesn't have to be running.

## Use

| Command | What it does |
|---|---|
| `/mfs` | Settings: turn modules on and off, and set their options |
| `/mfs layout` | Move and size the suite's frames and some of the game's |

The minimap button's menu lists every window and command, plus every module under All Modules.

## How it's built

- `MyForeverSuite/` is the core: settings, profiles, layout mode and shared libraries.
  `Manifest.lua` lists every module, so the settings window works without loading them.
- `MyForeverSuite_<Module>/` folders are the modules, each a load-on-demand addon that the core
  loads only when the module is on.
- `tools/` holds the tests and generators. They're never packaged.

## Develop

Everything runs with [LuaJIT](https://luajit.org/) outside the game.

```sh
sh tools/run_tests.sh                       # every test plus the load check of all packs
python tools/new_pack.py Name              # scaffold a new module folder
luajit tools/build_manifest.lua .           # rebuild MyForeverSuite/Manifest.lua after changing modules
luajit tools/gen_pkgmeta.lua .              # rebuild .pkgmeta after adding a module
luajit tools/gen_modules_md.lua .           # rebuild MODULES.md
luajit tools/gen_questhidden.lua <AddOns>   # refresh the quest lists copied from an installed Questie
```

Releasing is described in [RELEASE.md](RELEASE.md).
