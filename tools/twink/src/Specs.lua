-- PvP talent specs and class notes for the 29 and 39 brackets, shown by My Forever Suite's Twink Helper.
-- Specs: damagemeters.com level 29 and 39 PvP twink builds (client build 1.60.1.71542, compiled Dec 17 2026), read
-- Dec 18 2026; every talent name and rank checked against Forever's own talent trees. Classic-era guides were left
-- out: most of their talents don't exist in Forever's trees.
-- Notes: a pre-launch WoW Forever forum post about the 19 and 29 brackets (theorycraft, untested), shortened.
local _, ns = ...
ns.Data.Specs = {
	[29] = {
		DRUID = {
			{ source = "damagemeters.com", name = "Feral Charge flag mauler", spec = "Feral Combat", points = "0 Balance / 20 Feral Combat / 0 Restoration",
				talents = "Furor 5/5, Feral Swiftness 2/2, Feral Instinct 1/3, Brutal Impact 2/2, Savage Fury 2/2, Feral Charge 1/1, Sharpened Claws 2/2, Predatory Strikes 3/3, Blood Frenzy 2/2",
				summary = "A mobile feral-control PvP twink built around Furor powershifting, Feral Swiftness, Feral Charge, long stuns, and enough stamina/armor to survive bracket burst while still killing in Cat Form." },
		},
		HUNTER = {
			{ source = "damagemeters.com", name = "Trapline Deadzone", spec = "Survival", points = "0 Beast Mastery / 9 Marksmanship / 11 Survival",
				talents = "Hawk Eye 3/3, Improved Concussive Shot 1/5, Lethal Attacks 5/5, Improved Tracking 5/5, Entrapment 5/5, Deterrence 1/1",
				summary = "A control-heavy 29 PvP twink that wins by opening from extreme range, rooting melee with Entrapment, and trading only when Deterrence and high stamina gear make it safe." },
		},
		MAGE = {
			{ source = "damagemeters.com", name = "Shatter Lance twink", spec = "Frost", points = "0 Arcane / 0 Fire / 20 Frost",
				talents = "Improved Frostbolt 3/5, Precision 2/3, Ice Shards 5/5, Frost Channeling 1/3, Improved Blizzard 3/3, Ice Lance 1/1, Arctic Reach 1/2, Ice Block 1/1, Shatter 3/3",
				summary = "A Frost control twink built around reliable PvP hit, Frost Nova into Shatter/Ice Lance burst, and enough stamina/armor tools to survive focus long enough to reset fights." },
		},
		PALADIN = {
			{ source = "damagemeters.com", name = "Command Charger", spec = "Retribution", points = "0 Holy / 0 Protection / 20 Retribution",
				talents = "Benediction 5/5, Improved Judgement 2/2, Conviction 3/3, Unyielding Faith 2/2, Seal of Command 1/1, Pursuit of Justice 2/2, Eye for an Eye 1/2, Sacred Arbiter 1/1, Two-Handed Weapon Specialization 3/3",
				summary = "A two-handed Seal of Command PvP twink that trades a little peak damage for much better stamina, mobility, and stun-window burst." },
		},
		PRIEST = {
			{ source = "damagemeters.com", name = "Blackout Kiter", spec = "Shadow", points = "0 Discipline / 0 Holy / 20 Shadow",
				talents = "Blackout 5/5, Improved Mind Blast 4/5, Shadow Reach 2/2, Improved Psychic Scream 2/2, Mind Flay 1/1, Improved Mind Flay 2/2, Vampiric Embrace 1/1, Shadow Weaving 3/3",
				summary = "A level 29 Shadow twink that stacks stamina and spell power, stuns with Blackout procs, snares with Mind Flay and fears on a shortened cooldown to win short fights at range." },
		},
		ROGUE = {
			{ source = "damagemeters.com", name = "Cold Blood Cutthroat", spec = "Assassination", points = "16 Assassination / 4 Combat / 0 Subtlety",
				talents = "Improved Gouge 3/3, Malice 5/5, Ruthlessness 3/3, Vigor 2/2, Lethality 2/2, Cold Blood 1/1, Coup de Grace 3/3, Efficient Strikes 1/2",
				summary = "A level-29 Cold Blood sword rogue twink built to survive the opener trade, control the fight with long Gouges, then force kills with guaranteed-crit Eviscerates from oversized weapons." },
		},
		SHAMAN = {
			{ source = "damagemeters.com", name = "Stormbite twink", spec = "Enhancement", points = "0 Elemental / 20 Enhancement / 0 Restoration",
				talents = "Thundering Strikes 5/5, Guardian Totems 2/2, Mental Dexterity 3/3, Elemental Weapons 3/3, Shamanistic Focus 1/1, Anticipation 1/3, Flurry 2/5, Stormstrike 1/1, Improved Ghost Wolf 2/2",
				summary = "A two-handed Enhancement PvP twink that trades only a little damage for a large stamina pool, using instant Ghost Wolf, shock pressure, and a slow burst weapon to win short fights." },
		},
		WARLOCK = {
			{ source = "damagemeters.com", name = "Exhaustion drain twink", spec = "Affliction", points = "20 Affliction / 0 Demonology / 0 Destruction",
				talents = "Improved Corruption 5/5, Grim Reach 2/2, Improved Drains 3/3, Improved Bane of Agony 2/2, Fel Concentration 3/3, Amplify Curse 1/1, Malevolence 1/5, Nightfall 2/2, Curse of Exhaustion 1/1",
				summary = "A level 29 Affliction control twink that wins by opening with Fear, kiting with Curse of Exhaustion, and letting instant Corruption plus boosted drains grind opponents down while stacked stamina keeps you alive." },
		},
		WARRIOR = {
			{ source = "damagemeters.com", name = "Spearing Cull", spec = "Arms", points = "20 Arms / 0 Fury / 0 Protection",
				talents = "Deflection 2/5, Improved Rend 3/3, Improved Charge 2/2, Improved Tactical Mastery 3/3, Improved Overpower 2/2, Deep Wounds 3/3, Spearing Strike 1/1, Two-Handed Weapon Specialization 2/3, Impale 2/2",
				summary = "A two-handed Arms PvP twink built around high stamina, a huge polearm, Improved Overpower burst, Deep Wounds pressure, and Spearing Strike kill windows." },
		},
	},
	[39] = {
		DRUID = {
			{ source = "damagemeters.com", name = "Bleed Pounce twink", spec = "Feral Combat", points = "0 Balance / 30 Feral Combat / 0 Restoration",
				talents = "Furor 5/5, Feral Swiftness 2/2, Feral Instinct 1/3, Brutal Impact 2/2, Shredding Attacks 2/3, Savage Fury 2/2, Feral Charge 1/1, Sharpened Claws 2/2, Predatory Strikes 3/3, Blood Frenzy 2/2, Leader of the Pack 1/1, Natural Instinct 2/2, Rend and Tear 5/5",
				summary = "A level 39 feral-control Druid twink built around Pounce/Bash/Feral Charge lockdown, bleed-enabled Rend and Tear damage, and enough stamina-heavy leather to survive focus fire." },
		},
		HUNTER = {
			{ source = "damagemeters.com", name = "Scattershot skirmisher", spec = "Marksmanship", points = "0 Beast Mastery / 21 Marksmanship / 9 Survival",
				talents = "Hawk Eye 3/3, Lethal Attacks 2/5, Careful Aim 5/5, Improved Arcane Shot 5/5, Mortal Shots 5/5, Scatter Shot 1/1, Improved Tracking 5/5, Survivalist 1/5, Improved Wing Clip 3/3",
				summary = "A level-39 PvP Hunter twink built around Marksmanship control and ranged burst, with Scatter Shot, long range, Wing Clip roots, and high-stamina agility gear to survive focus fire while kiting." },
		},
		MAGE = {
			{ source = "damagemeters.com", name = "Shatter Control Twink", spec = "Frost", points = "0 Arcane / 0 Fire / 30 Frost",
				talents = "Improved Frostbolt 2/5, Precision 3/3, Ice Shards 5/5, Frostbite 3/3, Improved Frost Nova 2/2, Ice Lance 1/1, Arctic Reach 2/2, Ice Block 1/1, Shatter 3/3, Improved Cone of Cold 3/3, Cold Snap 1/1, Fingers of Frost 2/2, Winter's Chill 2/5",
				summary = "A level 39 Frost control Mage twink built around reliable spell hit, freezes, Shatter burst, Ice Block resets, and a stamina-heavy caster gear set that stays near the PvP toughness knee." },
		},
		PALADIN = {
			{ source = "damagemeters.com", name = "Command Judgement twink", spec = "Retribution", points = "0 Holy / 0 Protection / 30 Retribution",
				talents = "Deflection 2/5, Benediction 5/5, Improved Judgement 2/2, Conviction 3/3, Sanctified Judgement 3/3, Unyielding Faith 2/2, Seal of Command 1/1, Pursuit of Justice 2/2, Eye for an Eye 2/2, Sacred Arbiter 1/1, Two-Handed Weapon Specialization 3/3, Repentance 1/1, Vengeance 3/3",
				summary = "A level-39 two-handed Retribution PvP twink built around Seal of Command burst, Repentance control, Pursuit of Justice uptime, and enough stamina to survive focus fire." },
		},
		PRIEST = {
			{ source = "damagemeters.com", name = "Mind Flay Harrier", spec = "Shadow", points = "0 Discipline / 0 Holy / 30 Shadow",
				talents = "Shadow Focus 4/5, Blackout 5/5, Improved Mind Blast 5/5, Shadow Reach 1/2, Improved Psychic Scream 2/2, Mind Flay 1/1, Improved Mind Flay 2/2, Vampiric Embrace 1/1, Shadow Weaving 3/3, Silence 1/1, Darkness 5/5",
				summary = "A 0/0/30 Shadow twink for the 30–39 bracket that wins short fights with Blackout stuns, Silence, a faster fear and Mind Flay snares, backed by stamina-rich crafted and battleground gear." },
		},
		ROGUE = {
			{ source = "damagemeters.com", name = "Flayer Prep Hemo", spec = "Subtlety", points = "0 Assassination / 8 Combat / 22 Subtlety",
				talents = "Coup de Grace 3/3, Efficient Strikes 2/2, Precision 3/3, Setup 3/3, Master of Deception 2/3, Dirty Deeds 2/2, Camouflage 3/3, Initiative 3/3, Premeditation 1/1, Serrated Blades 3/3, Elusiveness 2/2, Ghostly Strike 1/1, Preparation 1/1, Hemorrhage 1/1",
				summary = "A level 39 Subtlety twink that swings two Greatflank Flayers, opens with a five-point Cheap Shot, builds with Hemorrhage and Shank, and uses Preparation for a second Vanish, Blind or Evasion." },
		},
		SHAMAN = {
			{ source = "damagemeters.com", name = "Windfury Wardcleaver", spec = "Enhancement", points = "0 Elemental / 25 Enhancement / 5 Restoration",
				talents = "Thundering Strikes 5/5, Ancestral Knowledge 5/5, Mental Dexterity 3/3, Elemental Weapons 3/3, Shamanistic Focus 1/1, Toughness 1/5, Flurry 5/5, Improved Ghost Wolf 2/2, Tidal Focus 5/5",
				summary = "A two-handed Enhancement twink for the 39 bracket that wins short fights with big Windfury crits off a slow Wardcleaver, cheap shocks for snares and interrupts, and instant Ghost Wolf to chase or reset." },
		},
		WARLOCK = {
			{ source = "damagemeters.com", name = "Soul Link Shadow Twink", spec = "Demonology", points = "9 Affliction / 21 Demonology / 0 Destruction",
				talents = "Suppression 4/5, Improved Corruption 5/5, Demonic Embrace 5/5, Demonic Aegis 2/2, Fel Vitality 3/3, Improved Sayaad 3/3, Demonic Sacrifice 1/1, Master Summoner 2/2, Decimation 2/2, Fel Domination 1/1, Demonic Brand 1/3, Soul Link 1/1",
				summary = "A Soul Link control twink that trades some raw damage for huge effective health, instant pressure, reliable hit, and pet-backed survival in level 39 PvP." },
		},
		WARRIOR = {
			{ source = "damagemeters.com", name = "Spearing Sweeper", spec = "Arms", points = "30 Arms / 0 Fury / 0 Protection",
				talents = "Deflection 2/5, Improved Rend 3/3, Improved Charge 1/2, Improved Tactical Mastery 3/3, Improved Overpower 2/2, Anger Management 1/1, Deep Wounds 3/3, Spearing Strike 1/1, Two-Handed Weapon Specialization 3/3, Impale 2/2, Bloodthrill 2/2, Sweeping Strikes 1/1, Weaponmaster 1/5, Improved Slam 2/2, Improved Hamstring 3/3",
				summary = "A level-39 two-handed Arms control twink built around Nature's Cull burst, Spearing Strike, Sweeping Strikes, Improved Hamstring, and Rend-fueled Overpower pressure." },
		},
	},
}
ns.Data.ClassNotes = {
	[19] = {
		PALADIN = "Top tier: Retribution may be the strongest all-round spec, doing a little of everything. Pursuit of Justice is the best mobility in the bracket, Judgement adds ranged damage, Blessing of Freedom works on offense and defense, and Hammer of Justice wins fights and flag chases. Self-healing, support healing and defensive cooldowns on top. The weakness: being outnumbered.",
	},
	[29] = {
		DRUID = "Good: the best Warsong Gulch flag carrier and a good flag defender (30% speed, shifting clears roots and slows, Bear Form), probably the second best healer. Damage stays low, and full Feral looks like a trap. Cat speed and Nature's Swiftness can't both be taken.",
		HUNTER = "Top tier: the best ranged damage, a strong bow and ammo, and the bracket's main healing reduction from a pet. Frost and Freezing Trap work in combat; all three specs work, Beast Mastery probably the weakest. A Human hunter is a hard counter to rogues.",
		MAGE = "Good: Polymorph, Counterspell, Blink, Ice Block, Cold Snap and area slows make the mage the best at controlling the field. Fire or Arcane do more damage but give up survival and control. Mana runs out fast: spend it on control and use a wand for damage.",
		PALADIN = "Top tier: Retribution gets Repentance and may be the best melee damage. Holy is playable but deals no damage. Mail and a shield make paladins tough flag carriers. Alliance's one-hander of item level 35 or more is weak.",
		PRIEST = "Top tier: the best healer, with good damage too. Skip Shadow: put Shadow Word: Pain up, wand, dispel and heal as needed. Troll priests can spread a 20% healing reduction. Alliance has no weapon of item level 35 or more.",
		ROGUE = "Top tier: Cheap Shot, Vanish and poisons now, but still no Wound Poison, Kidney Shot or Blind. Talented Improved Sprint and Evasion on 2-minute cooldowns make rogues hard to pin down; all three trees can work. Several one-handers of item level 35 or more, but no daggers.",
		SHAMAN = "Good, but wants level 30: instant Ghost Wolf, a ranged interrupt and slow, Earthbind and Tremor Totem. Stormstrike with a slow two-hander, or a fast weapon with Flametongue, may hit hard. Healing has no instant casts.",
		WARLOCK = "Weak: fear, a wand and Soul Link's toughness, with some control from Curse of Tongues and Curse of Exhaustion. Soul Link and 5/5 Improved Corruption don't both fit.",
		WARRIOR = "Weak: gains little from 19 to 29, with low mobility and less damage and utility than the other classes.",
	},
}
