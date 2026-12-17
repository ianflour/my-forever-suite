"""Create MyForeverSuite_<Name>/ with a TOC and Pack.lua. Usage: new_pack.py Name [Dep ...]"""
import os, sys
# The repository root (the folder holding MyForeverSuite and its packs), unless given as ADDONS.
ADDONS = os.environ.get("ADDONS") or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
name, deps = sys.argv[1], sys.argv[2:]
d = os.path.join(ADDONS, "MyForeverSuite_" + name)
# New packs get the version the core has, so every TOC matches the release tag.
with open(os.path.join(ADDONS, "MyForeverSuite", "MyForeverSuite.toc"), encoding="utf-8") as f:
    VERSION = next(l.split(":", 1)[1].strip() for l in f if l.startswith("## Version:"))
os.makedirs(d, exist_ok=True)
toc = f"""## Interface: 16001
## Title: My Forever Suite |cff999999({name})|r
## Notes: Part of My Forever Suite. Loads by itself when this module is on: keep it enabled.
## Author: iemon
## Version: {VERSION}
## LoadOnDemand: 1
## Dependencies: {", ".join(["MyForeverSuite"] + ["MyForeverSuite_" + x for x in deps])}
## Group: MyForeverSuite
## IconTexture: Interface\\AddOns\\MyForeverSuite\\Media\\Icon

Pack.lua
Strings.lua
{name}.lua
"""
open(os.path.join(d, f"MyForeverSuite_{name}.toc"), "w", newline="\n").write(toc)
open(os.path.join(d, "Pack.lua"), "w", newline="\n").write(
"""-- My Forever Suite module pack: its files share the suite's namespace.
local _, own = ...
setmetatable(own, { __index = MyForeverSuite_Private, __newindex = MyForeverSuite_Private })
""")
print("created", d)
