"""Writes tools/twink/src/Pets.lua, the hunter pet section of Twink Helper.

Sources:
- pet_teachers.json: which beasts teach each rank of each pet ability, with the pet level each rank needs.
  Parsed from talentsforever.com/hunter-pets (its data: the game's pet tables, build 1.60.1.71427, and
  AllTheThings' Forever database, read 14 Dec 2026).
- FAMILIES below: each family's ability and where to tame one per bracket, from
  foreverbattlegrounds.com/classes/hunter/pets (game data, client 1.60.1.71619, updated 28 Nov 2026).
- Pet-trainer ranks (Growl, Great Stamina, Natural Armor, resistances): talentsforever.com/hunter-pets.

Run: python -I tools/twink/pets.py, then luajit tools/gen_twink.lua.
"""
import json, os

HERE = os.path.dirname(os.path.abspath(__file__))
BRACKETS = [19, 29, 39, 49, 59]
TEACH = json.load(open(os.path.join(HERE, "pet_teachers.json"), encoding="utf8"))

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
    "Carrion Bird": ("Screech", "Lowers the melee attack power of every enemy next to the pet for 30 seconds.", "Bite", {
        19: "Dire Condor (18-19) in Redridge Mountains",
        29: "Vultros (26, rare) in Westfall",
        39: "Buzzard (37-39) in the Badlands",
        49: "Searing Roc (47-49) in Tanaris",
        59: "Spiteflayer (52, rare, attacks every 1.2) in the Blasted Lands"}),
}
# Which pet per spec (foreverbattlegrounds.com): the pick, then the alternative.
SPECS = {
    "Beast Mastery": ("Spider", "Crocolisk", "Web roots a runner and Intimidation stuns him on top, so the pet holds a flag carrier by itself. Crocolisk when their carrier has a healer."),
    "Marksmanship": ("Crocolisk", "Bat", "Dismember cuts healing by 25%: land Aimed Shot in that window. Bat on maps full of healers. With Lone Wolf, keep the pet away for 15% more damage."),
    "Survival": ("Bird of Prey", "Spider", "You trade blows with Warriors, Rogues and Paladins, and Mine! disarms them. Spider roots a runner while you drop a trap in his path."),
}
# Pet-trainer abilities (no taming): pet level of each rank.
TRAINER = {
    "Growl": [10, 10, 20, 30, 40, 50, 60],
    "Great Stamina": [10, 12, 18, 24, 30, 36, 42, 48, 54, 60],
    "Natural Armor": [10, 12, 18, 24, 30, 36, 42, 48, 54, 60],
    "Resistances": [20, 30, 40, 50],
}

def teachers(ability, bracket):
    """Highest rank your pet can use at this bracket that some beast you can tame teaches, and up to 3 teachers."""
    ranks = TEACH.get(ability, {})
    best = None
    for r in sorted(ranks, key=int):
        info = ranks[r]
        if info["pet"] > bracket:
            break
        ok = [b for b in info["beasts"] if b["min"] <= bracket]
        if ok:
            best = (int(r), info["pet"], ok)
    if not best:
        return None
    r, pet, ok = best
    ok.sort(key=lambda b: (b["rare"], b["min"]))
    names = []
    for b in ok[:3]:
        lv = str(b["min"]) if b["min"] == b["max"] else "%d-%d" % (b["min"], b["max"])
        names.append("%s (%s%s, %s)" % (b["name"], lv, ", rare" if b["rare"] else "", b["zone"]))
    return {"rank": r, "pet": pet, "from": "; ".join(names)}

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

pets = {"specs": {}, "families": {}, "trainer": {}}
for spec, (pick, alt, why) in SPECS.items():
    pets["specs"][spec] = {"pick": pick, "alt": alt, "why": why}
for fam, (ability, what, attack, tames) in FAMILIES.items():
    f = {"ability": ability, "what": what, "attack": attack, "tame": {}, "train": {}}
    for br in BRACKETS:
        f["tame"][br] = tames[br]
        lines = []
        for ab in (ability, attack, "Cower"):
            t = teachers(ab, br)
            if t:
                lines.append({"ability": ab, "rank": t["rank"], "pet": t["pet"], "from": t["from"]})
        if br >= 30:
            t = teachers("Dive" if fam in ("Bat", "Bird of Prey", "Carrion Bird") else "Dash", br)
            if t:
                lines.append({"ability": "Dive" if fam in ("Bat", "Bird of Prey", "Carrion Bird") else "Dash", "rank": t["rank"], "pet": t["pet"], "from": t["from"]})
        f["train"][br] = lines
    pets["families"][fam] = f
for br in BRACKETS:
    out = []
    for ab, levels in TRAINER.items():
        rank = sum(1 for lv in levels if lv <= br)
        if rank:
            out.append({"ability": ab, "rank": rank})
    pets["trainer"][br] = out

head = '''-- Generated by tools/twink/pets.py: don't edit, change the script.
-- Sources: foreverbattlegrounds.com/classes/hunter/pets (pet per spec, where to tame, from the game's data,
-- client 1.60.1.71619) and talentsforever.com/hunter-pets (which beasts teach each rank, from the game's pet
-- tables and AllTheThings' Forever database, read 14 Dec 2026).
local _, ns = ...
local D = ns.Data
D.HunterPets = '''
open(os.path.join(HERE, "src", "Pets.lua"), "w", encoding="utf8", newline="\n").write(head + lua(pets) + "\n")
print("families", len(pets["families"]))
for fam in ("Spider", "Crocolisk", "Bird of Prey"):
    for br in (19, 29, 39):
        print(fam, br, [(l["ability"], l["rank"]) for l in pets["families"][fam]["train"][br]])
