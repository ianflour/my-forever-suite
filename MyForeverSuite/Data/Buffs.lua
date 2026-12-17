local _, ns = ...
ns.Data = ns.Data or {}
ns.Data.smartBuffs = {
PALADIN = {
{ id = 20217, name = "Blessing of Kings", who = "any", group = "blessing", stronger = { 25898 },
reach = "class" },
{ id = 19740, name = "Blessing of Might", who = "physical", group = "blessing", stronger = { 25782 },
reach = "class" },
{ id = 19742, name = "Blessing of Wisdom", who = "mana", group = "blessing", stronger = { 25894 },
reach = "class" },
},
PRIEST = {
{ id = 1243, name = "Power Word: Fortitude", who = "any", stronger = { 21562 }, reach = "all" },
{ id = 14752, name = "Divine Spirit", who = "mana", stronger = { 27681 }, reach = "all" },
{ id = 588, name = "Inner Fire", who = "self" },
},
MAGE = {
{ id = 1459, name = "Arcane Intellect", who = "mana", stronger = { 23028 }, reach = "all" },
{ id = 7302, name = "Ice Armor", who = "self", group = "armor" },
{ id = 168, name = "Frost Armor", who = "self", group = "armor" },
},
DRUID = {
{ id = 1126, name = "Mark of the Wild", who = "any", stronger = { 21849 }, reach = "all" },
{ id = 467, name = "Thorns", who = "physical", tanks = true },
{ id = 16864, name = "Omen of Clarity", who = "self" },
},
WARLOCK = {
{ id = 706, name = "Demon Armor", who = "self", group = "armor" },
{ id = 687, name = "Demon Skin", who = "self", group = "armor" },
},
SHAMAN = { { id = 324, name = "Lightning Shield", who = "self" } },
WARRIOR = { { id = 6673, name = "Battle Shout", who = "self" } },
HUNTER = { { id = 19506, name = "Trueshot Aura", who = "self" } },
}
ns.Data.smartBuffStronger = {
[25782] = "Greater Blessing of Might",
[25894] = "Greater Blessing of Wisdom",
[25898] = "Greater Blessing of Kings",
[21562] = "Prayer of Fortitude",
[27681] = "Prayer of Spirit",
[23028] = "Arcane Brilliance",
[21849] = "Gift of the Wild",
}
ns.Data.smartBuffLevels = {
[20217] = 20,
}
