# My Forever Suite

## 1.13.2

- **Quest Tracker:** the game's quest tracker no longer gets blocked in combat. "At Login" now
  folds the suite's quest list only; collapsing the game's own tracker from an addon tainted it
  for the whole session.
- **Map Window:** opening the map in combat no longer gets its pins blocked. "Follow Zone
  Changes" is gone: switching the open map from an addon tainted it, and the map already opens
  on your zone.
- **Map pins:** refreshing the suite's map pins redraws only the suite's own pins, not the
  game's.
## 1.13.1

- **Rotation:** no more errors in combat when the game hides your Rage, Energy or combo points.
  Steps that need them wait until they can be read.
- **Party Frames** and **Professions** show their own names in the settings again.

## 1.13.0

First public release, on CurseForge and GitHub.

- **155 modules** for the interface, quests, map, items, chat, your character and automation.
  See MODULES.md in the repository for the full list.
- **Only what you use is loaded:** a module that's off isn't loaded at all, not even when you open
  the settings.
- **Quests without Questie running:** quest pins, nameplate quest marks, Quest Lines and Rep
  Planner hide quests you've finished or moved past, holiday quests outside their holiday and
  quests that aren't in the game. Only the QuestieDB addon is needed.
- **New modules:** Quest Lines, Secrets and World Events, Library Books, Farm, Rotation,
  Situation Gear, Action Bar Saver, Auto Shot Timer, Feed Pet Button and Group Buffs.
- **Fixes:** panels beside the auction house no longer overlap, minimap buttons in the drawer are
  no longer dimmed, and suite windows no longer sit above the game's own windows.
