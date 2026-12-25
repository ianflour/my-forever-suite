"""Parse Petopia Forever look pages (look/*.html) and family pages (fam/*.html), saved from
wow-petopia.com/forever/family.php?id=... and look.php?id=..., into one beast list keyed by NPC id.
Writes tools/twink/pet_beasts.json when given that path; pets.py reads it.
Usage: parse_looks.py <petopia dir> <out.json>"""
import re, json, sys, os, html
D = sys.argv[1]
def clean(x):
    return re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", x))).strip()
beasts = {}
for f in sorted(os.listdir(os.path.join(D, "look"))):
    s = open(os.path.join(D, "look", f), encoding="utf8", errors="replace").read()
    fam = re.search(r"Back to <a href='family\.php\?id=(\w+)", s)
    look = re.search(r"<h1 class='lookheading[^']*'>(.*?)</h1>", s, re.S)
    rows = re.split(r"<tr class='petstats", s)[1:]
    for r in rows:
        name = re.search(r"class='pettablename'>(.*?)</div>", r, re.S)
        lvl = re.search(r"<td class='level'>(.*?)</td>", r, re.S)
        zone = re.search(r"<td class='zone'>(.*?)</td>", r, re.S)
        npc = re.search(r"npc=(\d+)", r)
        notes = re.search(r"<td class='petnotes'[^>]*>(.*?)</td>", r, re.S)
        if not (name and lvl and npc):
            continue
        ltxt = clean(lvl.group(1))
        m = re.match(r"(\d+)(?:-(\d+))?", ltxt)
        ntxt = clean(notes.group(1)) if notes else ""
        knows = re.search(r"Knows: (.*?) when tamed", ntxt)
        speed = re.search(r"Attack speed: ([\d.]+)", ntxt)
        other = re.sub(r"Knows: .*? when tamed\.?|Attack speed: [\d.]+", "", ntxt).strip(" .")
        beasts[npc.group(1)] = {
            "name": clean(name.group(1)), "family": fam.group(1) if fam else "?", "look": clean(look.group(1)) if look else "",
            "min": int(m.group(1)) if m else 0, "max": int(m.group(2) or m.group(1)) if m else 0,
            "rare": "Rare" in ltxt, "elite": "Elite" in ltxt, "boss": "Boss" in ltxt, "zone": clean(zone.group(1)) if zone else "",
            "knows": [k.strip() for k in knows.group(1).split(",")] if knows else [],
            "speed": float(speed.group(1)) if speed else None, "note": other,
        }
diet = {}
for f in os.listdir(os.path.join(D, "fam")):
    if not f.endswith(".html"):
        continue
    s = open(os.path.join(D, "fam", f), encoding="utf8", errors="replace").read()
    d = re.search(r"familydetailsheading diet'>Diet</div>(.*?)</div></div></div>", s, re.S)
    diet[f[:-5]] = clean(d.group(1)) if d else ""
json.dump({"beasts": beasts, "diet": diet}, open(sys.argv[2], "w", encoding="utf8"), ensure_ascii=False, indent=0)
print(len(beasts), "beasts;", sum(1 for b in beasts.values() if b["speed"]), "with speed;", sum(1 for b in beasts.values() if b["rare"]), "rare;",
      sum(1 for b in beasts.values() if b["note"]), "with notes")
print({k: v[:60] for k, v in diet.items()})
