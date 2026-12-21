-- First half of the Profession Leveling data: dumps ForeverDB's crafting recipes for gen_skilling.py.
-- usage: luajit tools/dump_skilling.lua <AddOnsDir> <out.tsv>
-- One line per recipe: spell, skill line, level to learn it (orange from there), yellow, green, gray,
-- item made, trainer cost (or -, or "auto" when it comes with the profession), pattern items (or -), then one line per vendor-sold item: "v", item.
local dir, out = assert(arg[1]), assert(arg[2])
for i = 1, 20 do
	local f = dir .. "/ForeverDB/ForeverDB" .. (i == 1 and "" or ("_" .. i)) .. ".lua"
	local fh = io.open(f, "rb")
	if not fh then break end
	fh:close()
	assert(loadfile(f))()
end
local D = assert(ForeverDB, "ForeverDB not found")
-- Crafting professions that make items.
local LINES = { [129] = true, [164] = true, [165] = true, [171] = true, [185] = true, [197] = true, [202] = true, [333] = true }
local function learnOf(spell)
	return D.sla[spell] and spell or (D.tspell[spell] and D.tspell[spell].learn)
end
local patterns = {}
for item, row in pairs(D.item) do
	if row[5] == 9 then
		for _, effect in ipairs(D.ieff[item] or {}) do
			local spell = effect[1]
			if effect[2] == 6 and spell ~= 483 and spell ~= 402265 then
				local learn = learnOf(spell)
				if learn then
					patterns[learn] = patterns[learn] or {}
					table.insert(patterns[learn], item)
				end
			end
		end
	end
end
local trainerCost = {}
for _, trainer in pairs(D.trainer) do
	for teach, row in pairs(trainer.s or {}) do
		local learn = learnOf(teach)
		if learn then
			local cost = row[1] or 0
			if not trainerCost[learn] or cost < trainerCost[learn] then
				trainerCost[learn] = cost
			end
		end
	end
end
local f = assert(io.open(out, "w"))
for spell, t in pairs(D.skt) do
	local made = D.smake[spell]
	if LINES[t[1]] and made then
		local p = patterns[spell]
		if p then table.sort(p) end
		local auto
		for _, row in ipairs(D.sla[spell] or {}) do
			if row[1] == t[1] and row[5] == 1 then auto = true end
		end
		f:write(table.concat({ spell, t[1], t[2], t[3], t[4], t[5], made, trainerCost[spell] or (auto and "auto") or "-",
			p and table.concat(p, ",") or "-" }, "\t"), "\n")
	end
end
for item in pairs(D.vend) do
	f:write("v\t", item, "\n")
end
f:close()
