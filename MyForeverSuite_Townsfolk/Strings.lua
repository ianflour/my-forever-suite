local _, ns = ...
-- English texts only this module uses, moved out of the core by split_strings.py
-- (tools/ in the repository), so they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.TOWNSFOLK_NOTICE = "Only the ones QuestieDB knows of show."
L.TOWNSFOLK_NOTICE_DESC = "Where they stand comes from QuestieDB's data, which may not have every "
.. "mailbox. A trainer's class or profession is read from the title under its name."
L.TOWNSFOLK_PINS = "Show on World Map"
L.TOWNSFOLK_PINS_DESC = "Show the icons on zone and city maps. The world map's filter menu has the "
.. "same switch."
L.TOWNSFOLK_CONTINENTS_DESC = "Also show them on continent maps, which is a lot of icons at once. "
.. "With the OpenMap addon's map they always show there, since zoomed out it is a continent's map."
L.TOWNSFOLK_SECTION_SERVICES = "Services"
L.TOWNSFOLK_SECTION_TRAINERS = "Trainers"
L.TOWNSFOLK_SECTION_VENDORS = "Vendors"
L.TOWNSFOLK_INNKEEPER_DESC = "Where to set your hearthstone."
L.TOWNSFOLK_MAILBOX_DESC = "Where to send and collect mail."
L.TOWNSFOLK_BANKER_DESC = "Where to open your bank."
L.TOWNSFOLK_AUCTIONEER_DESC = "Where to open the auction house."
L.TOWNSFOLK_STABLE_DESC = "Where a hunter keeps pets."
L.TOWNSFOLK_BATTLEMASTER_DESC = "Where to join a battleground."
L.TOWNSFOLK_CLASS_DESC = "The trainers of your own class, and a hunter's pet trainers."
L.TOWNSFOLK_PROFESSION_DESC = "The trainers of the professions you have."
L.TOWNSFOLK_ALL_PROFESSIONS = "Every Profession"
L.TOWNSFOLK_ALL_PROFESSIONS_DESC = "Show the trainers of every profession, to find one to learn."
L.TOWNSFOLK_REPAIR_DESC = "Vendors who repair your gear."
L.TOWNSFOLK_FOOD_DESC = "Vendors of food and drink."
L.TOWNSFOLK_REAGENT_DESC = "Vendors of the reagents spells use."
L.TOWNSFOLK_POISON_DESC = "Vendors of a rogue's poisons."
L.TOWNSFOLK_AMMO_DESC = "Vendors of arrows and bullets."
