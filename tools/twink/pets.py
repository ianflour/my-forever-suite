"""Writes tools/twink/src/Pets.lua, the hunter pet section of Twink Helper.

Sources:
- pet_abilities.json: every pet ability rank with the pet level it needs, its training point cost and the
  beasts that teach it. Parsed from wow-petopia.com/forever/abilities.php (Petopia's Forever data); costs of
  0 there are abilities new in Forever whose cost isn't known yet.
- pet_beasts.json: Petopia's look and family pages, every tameable beast by npc id (petopia_looks.py).
- FAMILIES below: each family's ability and where to tame one per bracket, from
  foreverbattlegrounds.com/classes/hunter/pets (game data, client 1.60.1.71619, updated 28 Nov 2026).
- Training points: level x (loyalty - 1), from wow-petopia.com/forever/training.php.

Also writes MyForeverSuite_PetTooltip/Data.lua, the beasts Hunter Pet Tooltip describes.

Run: python -I tools/twink/pets.py, then luajit tools/gen_twink.lua.
"""
import json, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
BRACKETS = [19, 29, 39, 49, 59]
ABIL = json.load(open(os.path.join(HERE, "pet_abilities.json"), encoding="utf8"))

# family: ability, what it does in a battleground, attack ability, tames per bracket "beast (levels, speed) - where"
FAMILIES = {
    "Spider": ("Web", "Roots an enemy up to 20 yards away for 4 seconds (40 sec cooldown). No pet stops a runner better.", "Bite", {
        19: "Pygmy Venom Web Spider (18-19) in Duskwood, Elwynn Forest or Westfall",
        29: "Highland Lurker (28-29, elite) in the Wetlands",
        39: "Darkfang Venomspitter (37-38) in Dustwallow Marsh",
        49: "Searing Lava Spider (47-49) in Searing Gorge",
        59: "Rock Stalker (57-58) in Silithus"}),
    "Crocolisk": ("Dismember", "Cuts the healing the target gets by 25% for 6 seconds (15 sec cooldown). For a target with a healer behind him.", "Bite", {
        19: "Deviate Crocolisk (18-19) in Wailing Caverns",
        29: "Elder Crocolisk (27, elite) in the Excavation Site, Wetlands",
        39: "Sawtooth Crocolisk (38-39) in Swamp of Sorrows",
        49: "Elder Daggermaw (48-49) in Dustwallow Marsh",
        59: "Sewer Beast (50, rare) in Stormwind City, then level it"}),
    "Bat": ("Sonic Blast", "Nature damage, and the target casts 30% slower for 20 seconds (1 min cooldown). Put it on a healer.", "Bite", {
        19: "Foothills Duskbat (12-13) in Silverpine Forest, then level it",
        29: "Bloodwing Bat (24-26) in Hillsbrad Foothills",
        39: "Roosting Duskbat (37-38) in the Riverglades, or Shrike Bat (38-39, elite) in Uldaman",
        49: "Roosting Duskbat or Shrike Bat, then level it",
        59: "Monstrous Plaguebat (56-58) in Eastern Plaguelands"}),
    "Bird of Prey": ("Mine!", "Disarms the target for 3 seconds (1.5 min cooldown). Against Warriors, Rogues and Paladins; Druids are immune.", "Claw", {
        19: "Jai'vhanel (12) in Darkshore, then level it",
        29: "Carrodin (25, rare) in the Wetlands",
        39: "Marsh Owl (34-36) in Alterac Mountains",
        49: "Ironbeak Owl (48-49) in Felwood",
        59: "Winterspring Screecher (57-59) in Winterspring"}),
    "Crab": ("Pinch", "Slows the target by 50% for 9 seconds (30 sec cooldown).", "Claw", {
        19: "Encrusted Tide Crawler (18-20) in Darkshore, or Clattering Crawler (19-20) in Ashenvale",
        29: "Barbed Crustacean (25-26, elite) in Blackfathom Deeps",
        39: "Shore Crawler (39-40) in the Riverglades",
        49: "Monstrous Crawler (43-44) in Swamp of Sorrows, then level it",
        59: "Enormous Crustacean (53-54) in Azshara"}),
    "Hyena": ("Tendon Rip", "Slows the target by 50% for 9 seconds and makes them bleed (30 sec cooldown). Good on flag carriers.", "Bite", {
        19: "Hecklefang Snarler (18-19) in the Barrens",
        29: "Galak Packhound (24, attacks every 1.5) or Pesterhide Snarler (28-29) in Thousand Needles",
        39: "Rabid Bonepaw (36-38) in Desolace",
        49: "Snickerfang Hyena (49-50) in the Blasted Lands",
        59: "Ravage (51, rare, attacks every 1.3) in the Blasted Lands"}),
    "Cat": ("Prowl", "Stealth from level 30; brings no control, but cats hit hardest (+10%) and the fastest beasts are cats.", "Claw", {
        19: "Moonstalker Matriarch (19-20) or Moonstalker Sire (17-19) in Darkshore, attack every 1.3",
        29: "Feral Mountain Lion (27-28) in Hillsbrad or Needles Cougar (27-28), attack every 1.2",
        39: "Broken Tooth (37, rare) in the Badlands, attacks every 1.0",
        49: "Broken Tooth, leveled up, or Ridge Stalker Patriarch (40-41) in the Badlands",
        59: "Ta'shkal (57-58) in Mount Hyjal, attacks every 1.0"}),
    "Wolf": ("Furious Howl", "Raises your group's melee attack power; does nothing to the enemy.", "Bite", {
        19: "Slavering Worg (18-19, elite) in Shadowfang Keep, attacks every 1.2",
        29: "Ghostpaw Alpha (27-28) in Ashenvale, attacks every 1.3",
        39: "Elder Crag Coyote (39-40) in the Badlands",
        49: "Felpaw Scavenger (49-50) in Felwood",
        59: "Ghostfang Alpha (56-57) in Mount Hyjal, attacks every 1.3"}),
    "Carrion Bird": ("Demoralizing Screech", "Lowers the melee attack power of every enemy next to the pet for 30 seconds.", "Bite", {
        19: "Dire Condor (18-19) in Redridge Mountains",
        29: "Vultros (26, rare) in Westfall",
        39: "Buzzard (37-39) in the Badlands",
        49: "Searing Roc (47-49) in Tanaris",
        59: "Spiteflayer (52, rare, attacks every 1.2) in the Blasted Lands"}),
}
# Best beast you can tame by level 19, normal and rare, per faction, for the families the specs use (Petopia's
# Forever attack speeds and ability lists, zones sorted into each faction's side). Spiders, Crocolisks and Birds of
# Prey all attack every 2.0 by 19, so they're ranked by level and by the ranks they already know (a tame saved).
BEST19 = {
    "Spider": {
        "Alliance": ("Pygmy Venom Web Spider (18-19) in Duskwood, Elwynn Forest or Westfall: knows Web 1",
                     "Shanda the Spinner (19) in Loch Modan: knows Bite 3, teach it Web"),
        "Horde": ("Deepmoss Venomspitter (17-18) in Stonetalon Mountains: knows Web 1",
                  "Sri'Skulk (13) in Tirisfal Glades: knows Web 1 and Bite 2"),
    },
    "Crocolisk": {
        "Alliance": ("Daggerfang (15) or Loch Crocolisk (14-15) in Loch Modan: know Dismember 1 and Bite 2",
                     "Kackle (15-16) in Loch Modan: knows Bite 2"),
        "Horde": ("Deviate Crocolisk (18-19) in Wailing Caverns. No crocolisk on the Horde side teaches Dismember by 19: "
                  "learn it from a Loch Crocolisk in Loch Modan, or wait for a Young Wetlands Crocolisk (21) in the Wetlands",
                  "none on the Horde side by 19"),
    },
    "Bird of Prey": {
        "Alliance": ("Jai'vhanel (12) or Child of Jai'vhanel (11-12) in Darkshore: know Mine! 1",
                     "Nightscreech (10) in Teldrassil: knows Mine! 1"),
        "Horde": ("Shadowgale Shriekling (10-11) on Zephras Isle; it doesn't know Mine!, so learn that from a Child of Jai'vhanel (11-12) in Darkshore, through Ashenvale",
                  "none on the Horde side by 19"),
    },
    "Bat": {
        "Alliance": ("Foothills Duskbat (12-13) in Silverpine Forest: knows Sonic Blast 1",
                     "Ressan the Needler (12) in Tirisfal Glades: knows Sonic Blast 1"),
        "Horde": ("Foothills Duskbat (12-13) in Silverpine Forest: knows Sonic Blast 1",
                  "Ressan the Needler (12) in Tirisfal Glades: knows Sonic Blast 1"),
    },
    "Hyena": {
        "Alliance": ("Hecklefang Snarler (18-19) in the Barrens: knows Tendon Rip 1", "Snort the Heckler (17) in the Barrens"),
        "Horde": ("Hecklefang Snarler (18-19) in the Barrens: knows Tendon Rip 1", "Snort the Heckler (17) in the Barrens"),
    },
    "Cat": {
        "Alliance": ("Moonstalker Matriarch (19-20) or Moonstalker Sire (17-19) in Darkshore: attack every 1.3",
                     "Duskstalker (9) in Teldrassil: attacks every 1.4"),
        "Horde": ("Savannah Patriarch (14-16) in the Barrens: attacks every 1.3",
                  "The Rake (10) in Mulgore: attacks every 1.2, the fastest you can tame by 19 outside a dungeon"),
    },
    "Wolf": {
        "Alliance": ("Slavering Worg (18-19) in Shadowfang Keep: attacks every 1.2",
                     "Timber (10) in Dun Morogh: knows Bite 2"),
        "Horde": ("Slavering Worg (18-19) in Shadowfang Keep: attacks every 1.2",
                  "Coldrasp (12, elite) in Tirisfal Glades: attacks every 1.5, knows Furious Howl 1"),
    },
}
# Horde tames where the default beast lives deep in Alliance land.
TAME_HORDE = {
    "Spider": {19: "Deepmoss Venomspitter (17-18) in Stonetalon Mountains",
               29: "Wildthorn Lurker (28-29) in Ashenvale"},
    "Crab": {19: "Clattering Crawler (19-20) in Ashenvale"},
    "Cat": {19: "Savannah Patriarch (14-16) in the Barrens, attacks every 1.3"},
    "Carrion Bird": {19: "Taloned Swoop (8-10) in Mulgore, knows Demoralizing Screech 1, then level it"},
}
# Above 19 the best tames are picked from Petopia's Forever beasts (pet_beasts.json, every tameable beast
# with its speed, level and zone): you can tame it by the bracket, the fastest first (more hits, more interrupts),
# then one that already knows the family ability, then the highest level, open world before a dungeon.
# pet_beasts.json: Petopia's look pages, every tameable beast by npc id with its look, level, area, the ranks
# it knows when tamed and its attack speed; plus each family's diet (written by petopia_looks.py). It replaces the
# attack speed list as the pool of beasts to pick from.
PB = json.load(open(os.path.join(HERE, "pet_beasts.json"), encoding="utf8"))
FAMILY_NAME = {"bat": "Bat", "bear": "Bear", "birdofprey": "Bird of Prey", "boar": "Boar", "carrionbird": "Carrion Bird",
    "cat": "Cat", "crab": "Crab", "crocolisk": "Crocolisk", "fox": "Fox", "gorilla": "Gorilla", "hyena": "Hyena",
    "raptor": "Raptor", "scorpid": "Scorpid", "spider": "Spider", "tallstrider": "Tallstrider", "turtle": "Turtle",
    "windserpent": "Wind Serpent", "wolf": "Wolf", "corehound": "Core Hound"}
SPEEDS = [{"name": e["name"], "family": FAMILY_NAME.get(e["family"], e["family"]), "min": e["min"], "max": e["max"],
           "rare": e["rare"], "elite": e["elite"], "zone": e["zone"], "speed": e["speed"]} for e in PB["beasts"].values()]
# Tameable rares Petopia hasn't timed yet (foreverbattlegrounds.com's tables); speed shown as unknown.
SPEEDS += [e for e in [
    {"name": "Carrodin", "family": "Bird of Prey", "min": 25, "max": 25, "rare": True, "elite": False, "zone": "Wetlands", "speed": None},
] if not any(x["name"] == e["name"] for x in SPEEDS)]
ALLIANCE_ONLY = {"Elwynn Forest", "Westfall", "Dun Morogh", "Loch Modan", "Teldrassil", "Darkshore", "Redridge Mountains",
                 "Duskwood", "Stormwind City", "Ironforge", "Darnassus"}
HORDE_ONLY = {"Durotar", "Mulgore", "The Barrens", "Tirisfal Glades", "Silverpine Forest", "Orgrimmar", "Thunder Bluff",
              "Undercity"}
KNOWS = {}
for _e in PB["beasts"].values():
    for _k in _e["knows"]:
        _m = re.match(r"(.+) (\d+)$", _k)
        if _m:
            KNOWS.setdefault(_e["name"], {})[_m.group(1)] = max(int(_m.group(2)), KNOWS.get(_e["name"], {}).get(_m.group(1), 0))
for _ab, _ranks in ABIL.items():
    for _r, _info in _ranks.items():
        for _b in _info["beasts"]:
            KNOWS.setdefault(_b["name"], {})[_ab] = max(int(_r), KNOWS.get(_b["name"], {}).get(_ab, 0))

def side_ok(zone, side):
    zones = [z.strip() for z in zone.split(";")]
    bad = ALLIANCE_ONLY if side == "Horde" else HORDE_ONLY
    return any(z not in bad and "Raid" not in z for z in zones)

def best_tame(fam, ability, bracket, side, rare):
    pool = [o for o in SPEEDS if o["family"] == fam and o["min"] <= bracket and o["rare"] == rare
            and side_ok(o["zone"], side) and (o["speed"] or 2.0) < 2.4]
    near = [o for o in pool if o["min"] >= bracket - (15 if rare else 12)]
    if near or rare:
        pool = near
    if not pool:
        return None
    pool.sort(key=lambda o: (o["speed"] or 2.0, -KNOWS.get(o["name"], {}).get(ability, 0), -min(o["max"], bracket),
                             "Dungeon" in o["zone"], o["elite"]))
    o = pool[0]
    lv = str(o["min"]) if o["min"] == o["max"] else "%d-%d" % (o["min"], o["max"])
    tags = ", ".join(t for t in ("elite" if o["elite"] else "",) if t)
    k = KNOWS.get(o["name"], {})
    known = ", ".join("%s %d" % (a, r) for a, r in sorted(k.items(), key=lambda x: x[0] != ability))
    speed = ("attacks every %.1f" % o["speed"]) if o["speed"] else "speed not measured yet"
    if ability in ABIL and not k.get(ability):
        got = best_rank(ability, bracket, 10 ** 6)
        if got and got[2]:
            known = (known + "; " if known else "") + "learn %s %d from %s" % (ability, got[0], teacher_text(got[2][:1]))
    return "%s (%s%s) in %s: %s%s" % (o["name"], lv, ", " + tags if tags else "", o["zone"].replace(" (Dungeon)", ""),
                                       speed, (", knows " + known if not known.startswith("learn") else ", " + known) if known else "")

# Which pet per spec (foreverbattlegrounds.com): the pick, then the alternative.
SPECS = {
    "Beast Mastery": ("Spider", "Crocolisk", "Web roots a runner and Intimidation stuns him on top, so the pet holds a flag carrier by itself. Crocolisk when their carrier has a healer."),
    "Marksmanship": ("Crocolisk", "Bat", "Dismember cuts healing by 25%: land Aimed Shot in that window. Bat on maps full of healers. With Lone Wolf, keep the pet away for 15% more damage."),
    "Survival": ("Bird of Prey", "Spider", "You trade blows with Warriors, Rogues and Paladins, and Mine! disarms them. Spider roots a runner while you drop a trap in his path."),
}
NEW = {"Web", "Dismember", "Sonic Blast", "Mine!", "Pinch", "Tendon Rip", "Savage Rend", "Swipe", "Dust Cloud", "Trickster's Dance"}

def best_rank(ability, bracket, budget):
    """Highest rank the pet can use at this bracket that you can learn (a teacher you can tame, or the
    pet trainer) and that fits the training points left. Returns (rank, info, teachers) or None."""
    ranks = ABIL.get(ability, {})
    best = None
    for r in sorted(ranks, key=int):
        info = ranks[r]
        if info["pet"] > bracket or info["tp"] > budget:
            continue
        if info["from"] == "trainers":
            best = (int(r), info, None)
            continue
        ok = [b for b in info["beasts"] if b["min"] <= bracket]
        if ok:
            ok.sort(key=lambda b: (b["rare"] or b["elite"], "Dungeon" in b["zone"], b["min"]))
            best = (int(r), info, ok)
    return best

def teacher_text(ok):
    names = []
    for b in ok[:3]:
        lv = str(b["min"]) if b["min"] == b["max"] else "%d-%d" % (b["min"], b["max"])
        tags = ", ".join(t for t in ("rare" if b["rare"] else "", "elite" if b["elite"] else "") if t)
        names.append("%s (%s%s, %s)" % (b["name"], lv, ", " + tags if tags else "", b["zone"]))
    return "; ".join(names)

def plan(fam, ability, attack, bracket):
    """What to train, in order of how much it matters in a battleground, within level x 5 training points."""
    budget = bracket * 5
    order = [ability, attack, "Growl", "Great Stamina", "Natural Armor"]
    if bracket >= 30:
        order.append("Dive" if fam in ("Bat", "Bird of Prey", "Carrion Bird") else "Dash")
    order.append("Cower")
    # what's left goes to the resistances, from pet level 20 (against casters)
    order += ["Shadow Resistance", "Frost Resistance", "Fire Resistance", "Nature Resistance", "Arcane Resistance"]
    lines, used = [], 0
    for ab in order:
        got = best_rank(ab, bracket, budget - used)
        if not got:
            continue
        rank, info, ok = got
        cost = info["tp"]
        used += cost
        line = {"ability": ab, "rank": rank, "pet": info["pet"], "tp": cost,
                "from": teacher_text(ok) if ok else "", "unknownCost": ab in NEW}
        lines.append(line)
    return lines, used, budget

def lua(v, ind=""):
    if isinstance(v, str):
        return '"' + v.replace("\\", "\\\\").replace('"', '\\"') + '"'
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return str(v)
    inner = ind + "\t"
    if isinstance(v, list):
        return "{\n" + "".join(inner + lua(x, inner) + ",\n" for x in v) + ind + "}"
    out = []
    for k in sorted(v, key=lambda k: (isinstance(k, str), k)):
        key = ("[%d]" % k) if isinstance(k, int) else (k if k.replace("_", "").isalnum() and not k[0].isdigit() else '["%s"]' % k)
        out.append(inner + key + " = " + lua(v[k], inner) + ",\n")
    return "{\n" + "".join(out) + ind + "}"

pets = {"specs": {}, "families": {}}
for spec, (pick, alt, why) in SPECS.items():
    pets["specs"][spec] = {"pick": pick, "alt": alt, "why": why}
for fam, (ability, what, attack, tames) in FAMILIES.items():
    f = {"ability": ability, "what": what, "attack": attack, "tame": {}, "train": {}, "tp": {}}
    for br in BRACKETS:
        f["tame"][br] = tames[br]
        lines, used, budget = plan(fam, ability, attack, br)
        f["train"][br] = lines
        f["tp"][br] = {"used": used, "budget": budget}
    f["best"] = {}
    for br in BRACKETS:
        f["best"][br] = {}
        for side in ("Alliance", "Horde"):
            if br == 19 and fam in BEST19:
                normal, rare = BEST19[fam][side]
            else:
                other = "Alliance" if side == "Horde" else "Horde"
                normal = best_tame(fam, ability, br, side, False)
                if not normal:
                    across = best_tame(fam, ability, br, other, False)
                    normal = ("none on the %s side; nearest: %s" % (side, across)) if across else "none found"
                rare = best_tame(fam, ability, br, side, True) or "none within 15 levels"
            f["best"][br][side] = {"normal": normal, "rare": rare}
    if fam in TAME_HORDE:
        f["tameHorde"] = TAME_HORDE[fam]
    pets["families"][fam] = f

head = '''-- Generated by tools/twink/pets.py: don't edit, change the script.
-- Sources: foreverbattlegrounds.com/classes/hunter/pets (pet per spec, where to tame, from the game's data,
-- client 1.60.1.71619) and wow-petopia.com/forever (each rank's pet level, training point cost and the beasts
-- that teach it; training points = level x (loyalty - 1)).
local _, ns = ...
local D = ns.Data
D.HunterPets = '''
open(os.path.join(HERE, "src", "Pets.lua"), "w", encoding="utf8", newline="\n").write(head + lua(pets) + "\n")
print("families", len(pets["families"]))
for fam in ("Spider", "Crocolisk", "Bird of Prey", "Bat", "Cat"):
    for br in (29, 39):
        for side in ("Alliance", "Horde"):
            b = pets["families"][fam]["best"][br][side]
            print(fam, br, side[0], "|", b["normal"], "|", b["rare"])

# Hunter Pet Tooltip: every tameable beast by name, merged across Petopia's attack speed list and its teacher lists.
# name -> "family\tminLevel\tmaxLevel\tspeed\tflags(R rare, E elite, D dungeon)\tzone\tteaches"
FAMILY_MOD = {  # damage, armor, health from the family's hidden passive (foreverbattlegrounds.com, client data)
    "Raptor": (10, 3, -5), "Cat": (10, 0, -2), "Bat": (7, 0, 0), "Bird of Prey": (7, 0, 0), "Spider": (7, 0, 0),
    "Wind Serpent": (7, 0, 0), "Gorilla": (2, 0, 4), "Crocolisk": (0, 10, -5), "Carrion Bird": (0, 5, 0), "Fox": (0, 5, 0),
    "Hyena": (0, 5, 0), "Wolf": (0, 5, 0), "Tallstrider": (0, 0, 5), "Crab": (-5, 13, -4), "Scorpid": (-6, 10, 0),
    "Bear": (-9, 5, 8), "Turtle": (-10, 13, 0), "Boar": (-10, 9, 4),
}
FAMILY_ABILITY = {"Spider": "Web", "Crocolisk": "Dismember", "Bat": "Sonic Blast", "Bird of Prey": "Mine!", "Crab": "Pinch",
    "Hyena": "Tendon Rip", "Carrion Bird": "Demoralizing Screech", "Boar": "Charge", "Cat": "Prowl", "Wind Serpent": "Lightning Breath",
    "Gorilla": "Thunderstomp", "Raptor": "Savage Rend", "Wolf": "Furious Howl", "Bear": "Swipe", "Scorpid": "Scorpid Poison",
    "Turtle": "Shell Shield", "Fox": "Trickster's Dance", "Tallstrider": "Dust Cloud"}
rows = []
for npc in sorted(PB["beasts"], key=int):
    e = PB["beasts"][npc]
    flags = ("R" if e["rare"] else "") + ("E" if e["elite"] else "") + ("D" if "Dungeon" in e["zone"] else "") + ("B" if e.get("boss") else "")
    fields = [e["name"], FAMILY_NAME.get(e["family"], e["family"]), str(e["min"]), str(e["max"]),
              ("%.1f" % e["speed"]) if e["speed"] else "", flags, e["zone"].replace(" (Dungeon)", ""),
              ", ".join(e["knows"]), e["look"], e["note"]]
    rows.append('\t[%s] = "%s",\n' % (npc, "\\t".join(x.replace("\t", " ") for x in fields).replace('"', '\\"')))
DIET = {FAMILY_NAME.get(k, k): v for k, v in PB["diet"].items()}
fam = "".join('\t["%s"] = { ability = "%s", damage = %d, armor = %d, health = %d, diet = "%s" },\n' % (f, FAMILY_ABILITY.get(f, ""), *m, DIET.get(f, ""))
              for f, m in sorted(FAMILY_MOD.items()))
out = """-- Generated by tools/twink/pets.py: don't edit, change the script.
-- Tameable beasts from wow-petopia.com/forever's look pages (npc id, look, level, area, the ranks each knows when
-- tamed, attack speed) and family pages (diet); each family's damage, armor and health bonus from
-- foreverbattlegrounds.com/classes/hunter/pets (the client's data).
local _, ns = ...
local D = ns.modules.PetTooltip.internal.D
-- npc id = "name \\t family \\t min level \\t max level \\t attack speed \\t flags (R rare, E elite, D dungeon, B boss) \\t area \\t knows when
-- tamed \\t look \\t Petopia's note"
D.Beasts = {
""" + "".join(rows) + """}
D.Families = {
""" + fam + "}\n"
open(os.path.join(HERE, "..", "..", "MyForeverSuite_PetTooltip", "Data.lua"), "w", encoding="utf8", newline="\n").write(out)
print("pet tooltip beasts", len(rows))

# Pet Encyclopedia: the same beasts and families, plus every pet ability rank with its pet level, training point
# cost and the beasts that teach it (npc ids, from each beast's "knows when tamed").
teachers = {}
for npc, e in PB["beasts"].items():
    for k in e["knows"]:
        m = re.match(r"^(.*) (\d+)$", k)
        if m:
            teachers.setdefault((m.group(1), int(m.group(2))), []).append(int(npc))
abil = []
for name in sorted(ABIL):
    ranks = ABIL[name]
    src = "trainer" if all(r["from"] == "trainers" for r in ranks.values()) else "taming"
    parts = []
    for rk in sorted(ranks, key=int):
        r = ranks[rk]
        npcs = sorted(teachers.get((name, int(rk)), []), key=lambda n: (PB["beasts"][str(n)]["min"], PB["beasts"][str(n)]["name"]))
        tp = -1 if (name in NEW and not r["tp"]) else r["tp"]
        parts.append("{ %d, %d, %d, { %s } }" % (int(rk), r["pet"], tp, ", ".join(map(str, npcs))))
    abil.append('\t["%s"] = { from = "%s", new = %s, ranks = { %s } },\n' % (name.replace('"', '\\"'), src,
        "true" if name in NEW else "false", ", ".join(parts)))
enc = out.replace("ns.modules.PetTooltip.internal.D", "ns.modules.PetEncyclopedia.internal.D").replace(
    "-- foreverbattlegrounds.com/classes/hunter/pets (the client's data).",
    "-- foreverbattlegrounds.com/classes/hunter/pets (the client's data); pet abilities from wow-petopia.com/forever/abilities.php.")
enc += "-- ability = { from = \"taming\" or \"trainer\", ranks = { { rank, pet level, training points (-1 = not known yet), { teacher npc ids } }; new = new in Forever } }\nD.Abilities = {\n" + "".join(abil) + "}\n"
open(os.path.join(HERE, "..", "..", "MyForeverSuite_PetEncyclopedia", "Data.lua"), "w", encoding="utf8", newline="\n").write(enc)
print("pet encyclopedia abilities", len(abil), "teacher links", sum(len(v) for v in teachers.values()))
