"""Builds MyForeverSuite_Enchants/Data.lua: every enchant a player can put on gear, by slot.

Sources:
  - the WoW Forever client's own tables (Blizzard Entertainment's game data, with the server's
    hotfixes), dumped by forever-datamine/fdm.py: SpellEffect, SpellItemEnchantment,
    SpellEquippedItems, SpellName. What each enchant does, which slots take it, its item level limit.
  - ForeverDB (GPL-3.0, see LICENSE-ForeverDB.txt): recipes (skill, reagents), the items that apply
    enchants (armor kits, scopes, oils, ...), which items vendors sell and for how much.
Usage: python -I gen_enchants.py <AddOns dir> <datamine out dir>
"""
import json, os, re, sys, shutil, subprocess

addons, dm = sys.argv[1], sys.argv[2]
here = os.path.dirname(os.path.abspath(__file__))
pack = os.path.join(here, "..", "MyForeverSuite_Enchants")


def table(name):
    return json.load(open(os.path.join(dm, name + ".json"), encoding="utf-8"))


ENCHANT, TEMPORARY = 53, 54
effects = {}
for row in table("SpellEffect").values():
    if row["Effect"] in (ENCHANT, TEMPORARY) and row.get("DifficultyID", 0) == 0 and row["EffectMiscValue"][0]:
        effects.setdefault(row["SpellID"], (row["Effect"], row["EffectMiscValue"][0]))
sie = table("SpellItemEnchantment")
names = {int(k): v.get("Name_lang", "") for k, v in table("SpellName").items()}
equipped = {}
for row in table("SpellEquippedItems").values():
    equipped[row["SpellID"]] = row

# ForeverDB, read by a small Lua script: recipes (R), item effects (E), items (I), what makes an item (M).
fdb = os.path.join(addons, "ForeverDB")
script = os.path.join(here, "_fdb_enchants.lua")
open(script, "w", encoding="utf-8").write(r'''
local dir = arg[1]
ForeverDB = {}
for line in io.lines(dir .. "/ForeverDB.toc") do
local file = line:match("^([^#%s][^%s]*%.lua)%s*$")
local fn = file and loadfile(dir .. "/" .. file:gsub("\\", "/"))
if fn then pcall(fn, "ForeverDB", {}) end
end
local D = ForeverDB
local out = {}
for spell, r in pairs(D.recipe or {}) do
local re = {}
for item, n in pairs(r.re or {}) do re[#re + 1] = item .. ":" .. n end
table.sort(re)
out[#out + 1] = table.concat({ "R", spell, r.s or 0, r.l or 0, (r.i and r.i[1]) or 0, table.concat(re, ",") }, "\t")
end
for item, list in pairs(D.ieff or {}) do
for _, e in ipairs(list) do out[#out + 1] = "E\t" .. item .. "\t" .. e[1] end
end
for item, row in pairs(D.item or {}) do
local price = D.iprice and D.iprice[item] and D.iprice[item][1] or 0
local vendors = D.vend and D.vend[item] and #D.vend[item] or 0
out[#out + 1] = table.concat({ "I", item, (row[1] or ""):gsub("\t", " "), row[2] or 1, row[3] or 0, row[4] or 0, price, vendors, row[5] or -1, row[6] or -1 }, "\t")
end
for item, list in pairs(D.rmade or {}) do
for _, spell in ipairs(list) do out[#out + 1] = "M\t" .. item .. "\t" .. spell end
end
io.write(table.concat(out, "\n"))
''')
raw = subprocess.run(["luajit", script, fdb], capture_output=True, text=True, encoding="utf-8").stdout
os.remove(script)
recipes, item_spells, items, made = {}, {}, {}, {}
for line in raw.split("\n"):
    f = line.split("\t")
    if f[0] == "R":
        re_list = [tuple(int(x) for x in p.split(":")) for p in f[5].split(",") if p]
        recipes[int(f[1])] = (int(f[2]), int(f[3]), int(f[4]), re_list)
    elif f[0] == "E":
        item_spells.setdefault(int(f[1]), []).append(int(f[2]))
    elif f[0] == "I":
        items[int(f[1])] = (f[2], int(f[3]), int(f[4]), int(f[5]), int(f[6]), int(f[7]), int(f[8]), int(f[9]))
    elif f[0] == "M":
        made.setdefault(int(f[1]), []).append(int(f[2]))
assert recipes and items, "ForeverDB not read"

# Our slot codes (the module's SLOTS list uses the same numbers).
HEAD, NECK, SHOULDER, BACK, CHEST, WRIST, HANDS, WAIST, LEGS, FEET, RING, WEAPON, TWOHAND, SHIELD, RANGED, OFFHAND = range(1, 17)
INVTYPE = {1: HEAD, 2: NECK, 3: SHOULDER, 5: CHEST, 20: CHEST, 6: WAIST, 7: LEGS, 8: FEET, 9: WRIST, 10: HANDS,
           11: RING, 16: BACK, 14: SHIELD, 23: OFFHAND, 13: WEAPON, 21: WEAPON, 17: TWOHAND, 15: RANGED, 26: RANGED}
TWO_HAND_SUB = {1, 5, 6, 8, 10}
RANGED_SUB = {2, 3, 18}


def slots_of(spell):
    row = equipped.get(spell)
    if not row:
        return []
    found = set()
    cls, inv, sub = row["EquippedItemClass"], row["EquippedItemInvTypes"], row["EquippedItemSubclass"]
    if cls == 2:
        subs = {b for b in range(32) if sub & (1 << b)} if sub > 0 else set(range(20))
        melee = subs - RANGED_SUB - {19, 20, 14}
        if melee and melee <= TWO_HAND_SUB:
            found.add(TWOHAND)
        elif melee:
            found.add(WEAPON)
        if subs & RANGED_SUB:
            found.add(RANGED)
    elif cls == 4:
        for bit, code in INVTYPE.items():
            if inv & (1 << bit):
                found.add(code)
        if sub > 0 and sub & (1 << 6) and not inv:
            found.add(SHIELD)
    return sorted(found)


def effect_text(enchant_id):
    row = sie.get(str(enchant_id))
    if not row:
        return None, 0, 0
    text = row.get("Name_lang") or ""
    points = row.get("EffectPointsMin") or [0, 0, 0]
    text = re.sub(r"\$k(\d)", lambda m: str(points[int(m.group(1)) - 1]), text)
    return text, row.get("ItemLevelMin") or 0, row.get("MinLevel") or 0


ENCHANTING = 333
CLASSES = {}
# Items that apply an enchant: enhancements (armor kits, spikes, scopes, stones, oils), trade goods and quest items
# (arcanums, signets, mantles), misc (ZG enchants). Not: recipes, relics and the engraving runes, which use the same
# mechanics, and enchanting scrolls the Enchanting spells already list.
RUNE = re.compile(r"^(Rune of|Spell Notes|Prophecy|Memory of|Echo of|Enchant |Formula|Pattern|Plans|Schematic)|Epiphany|Icon$|Idol|Libram", re.I)


def keep_item(info):
    name, cls = info[0], info[6]
    if not name or RUNE.search(name):
        return False
    return cls in (0, 7, 12, 15)


entries, used_items = [], set()
skip_name = re.compile(r"^(QA|Test|zz|\[|Deprecated|OLD|NPC)|DNT|Unused", re.I)
for spell, (skill, rank, _, reagents) in recipes.items():
    if skill != ENCHANTING or spell not in effects:
        continue
    kind, enchant = effects[spell]
    text, ilvl, level = effect_text(enchant)
    name = names.get(spell, "")
    slots = slots_of(spell)
    if not text or not name or skip_name.search(name) or not slots:
        continue
    entries.append((spell, 0, name, text, slots, skill, rank, level, ilvl, kind == TEMPORARY, reagents))
    used_items.update(i for i, _ in reagents)
for item, spells in item_spells.items():
    info = items.get(item)
    if not info:
        continue
    for spell in spells:
        if spell not in effects:
            continue
        kind, enchant = effects[spell]
        text, ilvl, level = effect_text(enchant)
        slots = slots_of(spell)
        if not text or not slots or skip_name.search(info[0]):
            continue
        CLASSES[(info[6], info[7])] = CLASSES.get((info[6], info[7]), []) + [info[0]]
        if not keep_item(info):
            continue
        skill, rank, reagents = 0, 0, []
        for maker in made.get(item, []):
            if maker in recipes:
                skill, rank, _, reagents = recipes[maker]
                break
        # Engraving runes use temporary enchants too: a real temporary one goes on a weapon or shield.
        if kind == TEMPORARY:
            if not set(slots) & {WEAPON, TWOHAND, SHIELD}:
                continue
            slots = [x for x in slots if x != RANGED] or slots
        if re.search(r"Test", info[0]):
            continue
        level = max(level, info[2])
        entries.append((spell, item, info[0], text, slots, skill, rank, level, ilvl, kind == TEMPORARY, reagents))
        used_items.add(item)
        used_items.update(i for i, _ in reagents)
        break
# The same item can exist twice (an old and a Forever copy): keep the one that's crafted, else the first.
best = {}
for e in entries:
    key = (e[2], e[3])
    if key not in best or (e[5] and not best[key][5]):
        best[key] = e
entries = list(best.values())
used_items = set()
for e in entries:
    if e[1]:
        used_items.add(e[1])
    used_items.update(i for i, _ in e[10])
entries.sort(key=lambda e: (e[2], e[1]))


def q(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


os.makedirs(pack, exist_ok=True)
lines = [
    "local _, ns = ...",
    "-- Generated by tools/gen_enchants.py: don't edit. What enchants do, their slots and item level limits come from",
    "-- the WoW Forever client's own tables (Blizzard Entertainment's game data). Recipes, items that apply enchants and",
    "-- vendor prices: ForeverDB (GPL-3.0), see LICENSE-ForeverDB.txt.",
    "local internal = ns.modules.Enchants.internal",
    "-- { spell, applying item or 0, name, effect, { slots }, profession, skill, character level, item level, temporary,",
    "--   { reagent, count, ... } }",
    "internal.enchants = {",
]
for spell, item, name, text, slots, skill, rank, level, ilvl, temp, reagents in entries:
    flat = ",".join(f"{i},{n}" for i, n in reagents)
    lines.append(f"{{{spell},{item},{q(name)},{q(text)},{{{','.join(map(str, slots))}}},{skill},{rank},{level},{ilvl},"
                 f"{'true' if temp else 'false'},{{{flat}}}}},")
lines.append("}")
lines.append("-- [item] = { name, quality, vendor price in copper or 0 when no vendor sells it }")
lines.append("internal.items = {")
for item in sorted(used_items):
    info = items.get(item)
    if info:
        price = info[4] if info[5] > 0 else 0
        lines.append(f"[{item}]={{{q(info[0])},{info[1]},{price}}},")
lines.append("}")
open(os.path.join(pack, "Data.lua"), "w", encoding="utf-8", newline="\n").write("\n".join(lines) + "\n")
shutil.copyfile(os.path.join(fdb, "LICENSE-GPL.txt"), os.path.join(pack, "LICENSE-ForeverDB.txt"))
print(f"{len(entries)} enchants, {len(used_items)} items")
