import re, sys, os, html, json
sys.stdout.reconfigure(encoding="utf8")
def text(s): return re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", s.replace("<!-- -->", "")))).strip()
out = {}
for f in sorted(os.listdir(sys.argv[1])):
    cls, lvl = f[:-5].rsplit("-", 1)
    s = open(os.path.join(sys.argv[1], f), encoding="utf8").read()
    title = text(re.search(r"<title>(.*?)</title>", s, re.S).group(1)).split(" · ")[0]
    name = re.search(r"“\s*(.*?)\s*”", text(s[s.find("<h1"):s.find("<h1") + 3000]))
    desc = re.search(r'<meta name="description" content="([^"]*)"', s)
    sec = s[s.find('id="sheet-talents"'):]
    sec = sec[:sec.find("</section>")]
    totals = text(re.search(r"<p[^>]*>(.*?)</p>", sec, re.S).group(1))
    trees = []
    for h3, body in re.findall(r"<h3[^>]*>(.*?)</h3>(.*?)(?=<h3|$)", sec, re.S):
        picks = [(text(n), text(r)) for n, r in re.findall(r"<span[^>]*>([^<]+)</span><span[^>]*>(\d+<!-- -->/<!-- -->\d+)</span>", body)]
        trees.append((text(h3), picks))
    out[f"{lvl}:{cls.upper()}"] = {"title": title, "name": name and name.group(1), "desc": desc and html.unescape(desc.group(1)), "totals": totals, "trees": trees}
json.dump(out, open(sys.argv[2], "w", encoding="utf8"), ensure_ascii=False, indent=1)
for k, v in out.items():
    pts = sum(int(r.split("/")[0]) for _, p in v["trees"] for _, r in p)
    print(k, "|", v["title"], "|", v["name"], "|", v["totals"], "| sum", pts)
