import urllib.request, os, time, sys
SPECS = "warrior-arms warrior-fury warrior-protection paladin-holy paladin-protection paladin-retribution hunter-beast-mastery hunter-marksmanship hunter-survival rogue-assassination rogue-combat rogue-subtlety priest-discipline priest-holy priest-shadow shaman-elemental shaman-enhancement shaman-restoration mage-arcane mage-fire mage-frost warlock-affliction warlock-demonology warlock-destruction druid-feral-cat druid-feral-bear druid-balance druid-restoration".split()
out = sys.argv[1]; n = 0
for lvl in (29, 39):
    for spec in SPECS:
        for fac in ("ALLIANCE", "HORDE"):
            f = os.path.join(out, f"{spec}-{lvl}-{fac}.html")
            if os.path.exists(f) and os.path.getsize(f) > 100000: continue
            url = f"https://foreverupgrade.com/bis/{spec}-{lvl}?lang=en&faction={fac}"
            for tries in range(3):
                try:
                    data = urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"}), timeout=60).read(); break
                except Exception as e:
                    print("retry", url, e); time.sleep(5)
            open(f, "wb").write(data); n += 1; time.sleep(1)
print("fetched", n)
