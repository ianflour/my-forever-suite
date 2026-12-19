-- Brackets, rank points and the XP items and buffs Twink Helper's XP guard knows.
local _, ns = ...
local D = ns.Data

-- Battleground brackets: ten levels wide, a twink sits at the top of one.
-- Talent points at the cap with / without 5/5 "Talented" (Legacy, Adventure).
D.Brackets = {
	{ cap = 19, range = "10-19", talents = 10, talentsLegacy = 15, popular = true },
	{ cap = 29, range = "20-29", talents = 20, talentsLegacy = 25 },
	{ cap = 39, range = "30-39", talents = 30, talentsLegacy = 35 },
	{ cap = 49, range = "40-49", talents = 40, talentsLegacy = 45 },
	{ cap = 59, range = "50-59", talents = 50, talentsLegacy = 51 },
}

-- Rank Points per match (foreverbattlegrounds.com, measured at level 49).
D.RankRP = { win = 100, loss = 25 }

-- Items / buffs that add XP (warned about at your cap)
D.XPItems = { ["Curiously Tasty Omelet"] = "adds kill XP" }
D.XPBuffSpells = { [429959] = "Well-Rested (Cozy Sleeping Bag)" }
