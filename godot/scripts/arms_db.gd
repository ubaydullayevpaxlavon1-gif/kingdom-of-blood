extends RefCounted
## Written by tools/forge.py - do not edit by hand.
const DB := {
	"arms": [
		{
			"name": "Longsword",
			"kind": "sword",
			"desc": "Balanced. Three-strike combo.",
			"rar": 0,
			"o": [
				0,
				3622
			],
			"id": "sword"
		},
		{
			"name": "Greatsword",
			"kind": "greatsword",
			"desc": "Slow, wide, breaks stances.",
			"rar": 1,
			"price": 1300,
			"o": [
				3622,
				5291
			],
			"id": "greatsword"
		},
		{
			"name": "Bearded Axe",
			"kind": "axe",
			"desc": "Heavy chops, bites deep.",
			"rar": 1,
			"price": 700,
			"o": [
				8913,
				4075
			],
			"id": "axe"
		},
		{
			"name": "Pike",
			"kind": "spear",
			"desc": "Long thrusts, keeps foes away.",
			"rar": 1,
			"price": 550,
			"o": [
				12988,
				3048
			],
			"id": "spear"
		},
		{
			"name": "Rondel Dagger",
			"kind": "dagger",
			"desc": "Lightning fast, deadly ripostes.",
			"rar": 1,
			"price": 400,
			"o": [
				16036,
				2339
			],
			"id": "dagger"
		},
		{
			"name": "Hunting Bow",
			"kind": "bow",
			"desc": "Arrows. Heavy shot pierces.",
			"rar": 1,
			"price": 800,
			"o": [
				18375,
				14898
			],
			"id": "bow"
		},
		{
			"name": "Arming Sword",
			"kind": "sword",
			"desc": "Short and quick. A soldier's first blade.",
			"rar": 0,
			"price": 300,
			"mod": {
				"spd": 0.86,
				"dmg": 0.88,
				"reach": 0.9
			},
			"o": [
				33273,
				3059
			],
			"id": "shortsword"
		},
		{
			"name": "Hunter's Messer",
			"kind": "sword",
			"desc": "A knife that grew up. Cuts wide and wet.",
			"rar": 1,
			"price": 520,
			"mod": {
				"dmg": 1.08,
				"crit": 0.18,
				"reach": 0.95
			},
			"o": [
				36332,
				3141
			],
			"id": "messer"
		},
		{
			"name": "Morning Star",
			"kind": "axe",
			"desc": "A ball of spikes. Armour is only a suggestion.",
			"rar": 1,
			"price": 760,
			"mod": {
				"poise": 2.1,
				"spd": 1.32,
				"crit": 0.1
			},
			"o": [
				39473,
				3683
			],
			"id": "morningstar"
		},
		{
			"name": "Crossbow",
			"kind": "bow",
			"desc": "Slow to span, hits like a mule.",
			"rar": 2,
			"price": 1600,
			"mod": {
				"spd": 1.55,
				"dmg": 1.65,
				"poise": 1.2,
				"crit": 0.2
			},
			"o": [
				43156,
				14702
			],
			"id": "crossbow"
		},
		{
			"name": "Crownsworn Sword",
			"kind": "sword",
			"desc": "Carried by the knights of Stefan XV. The oath is engraved where only the bearer can see it.",
			"rar": 2,
			"zone": "town",
			"price": 1500,
			"mod": {
				"dmg": 1.18,
				"poise": 1.2
			},
			"o": [
				57858,
				4054
			],
			"id": "k_town"
		},
		{
			"name": "Stormhold Halberd",
			"kind": "spear",
			"desc": "The gate guard's argument. Axe, hook and spike on six feet of ash.",
			"rar": 2,
			"zone": "town",
			"price": 1700,
			"mod": {
				"dmg": 1.32,
				"spd": 1.22,
				"arc": 0.9,
				"poise": 1.5
			},
			"o": [
				61912,
				5223
			],
			"id": "k_town2"
		},
		{
			"name": "Thornleaf Blade",
			"kind": "sword",
			"desc": "Forged leaf upon leaf by the Blackwood rangers. It never rings, it whispers.",
			"rar": 2,
			"zone": "forest",
			"price": 1500,
			"mod": {
				"spd": 0.88,
				"dmg": 1.05,
				"crit": 0.2
			},
			"o": [
				67135,
				4226
			],
			"id": "k_forest"
		},
		{
			"name": "Stag Spear",
			"kind": "spear",
			"desc": "A ranger's spear crowned with antler. The deer gave it willingly, they say.",
			"rar": 1,
			"zone": "forest",
			"price": 1100,
			"mod": {
				"spd": 0.95,
				"crit": 0.18
			},
			"o": [
				71361,
				5054
			],
			"id": "k_forest2"
		},
		{
			"name": "Sunscar Scimitar",
			"kind": "sword",
			"desc": "The dunes taught its curve. One long, thirsty cut.",
			"rar": 2,
			"zone": "desert",
			"price": 1500,
			"mod": {
				"spd": 0.92,
				"dmg": 1.12,
				"arc": 1.25,
				"crit": 0.16
			},
			"o": [
				76415,
				3979
			],
			"id": "k_desert"
		},
		{
			"name": "Dune Glaive",
			"kind": "spear",
			"desc": "The palace guard dances with it. The dance ends once.",
			"rar": 2,
			"zone": "desert",
			"price": 1600,
			"mod": {
				"dmg": 1.22,
				"arc": 1.0,
				"spd": 1.12
			},
			"o": [
				80394,
				4505
			],
			"id": "k_desert2"
		},
		{
			"name": "Frostbeard",
			"kind": "axe",
			"desc": "Double-bitted, rune-cut, and older than the snow lords who swing it.",
			"rar": 2,
			"zone": "snow",
			"price": 1700,
			"mod": {
				"dmg": 1.55,
				"spd": 1.34,
				"poise": 1.95,
				"arc": 1.2
			},
			"o": [
				84899,
				6068
			],
			"id": "k_snow"
		},
		{
			"name": "Boar Spear",
			"kind": "spear",
			"desc": "Cross-winged so the boar cannot climb the shaft to reach you.",
			"rar": 1,
			"zone": "snow",
			"price": 1100,
			"mod": {
				"dmg": 1.18,
				"poise": 1.3,
				"spd": 1.14
			},
			"o": [
				90967,
				3987
			],
			"id": "k_snow2"
		},
		{
			"name": "Highland Claymore",
			"kind": "greatsword",
			"desc": "Four quatrefoils and a grudge. Handed down with both.",
			"rar": 2,
			"zone": "high",
			"price": 2100,
			"mod": {
				"dmg": 1.88,
				"spd": 1.5,
				"reach": 1.34
			},
			"o": [
				94954,
				5753
			],
			"id": "k_high"
		},
		{
			"name": "Mire Trident",
			"kind": "spear",
			"desc": "For eels. Mostly for eels.",
			"rar": 1,
			"zone": "swamp",
			"price": 1000,
			"mod": {
				"dmg": 1.12,
				"arc": 0.65,
				"crit": 0.16
			},
			"o": [
				100707,
				5241
			],
			"id": "k_swamp"
		},
		{
			"name": "Veilflame",
			"kind": "greatsword",
			"desc": "A waved blade that burns without heat. The mourners carry it to funerals. And from them.",
			"rar": 2,
			"zone": "hollow",
			"price": 2300,
			"mod": {
				"dmg": 1.72,
				"spd": 1.42,
				"crit": 0.16
			},
			"el": "shadow",
			"o": [
				105948,
				5367
			],
			"id": "k_hollow"
		},
		{
			"name": "Crimson Katana",
			"kind": "sword",
			"desc": "Folded a thousand times by a smith who no longer has a village.",
			"rar": 2,
			"zone": "japan",
			"price": 2000,
			"mod": {
				"spd": 0.84,
				"dmg": 1.16,
				"crit": 0.24,
				"reach": 1.08
			},
			"o": [
				111315,
				3342
			],
			"id": "k_japan"
		},
		{
			"name": "Cinder Maul",
			"kind": "axe",
			"desc": "Heated in the river of fire, quenched in whoever is nearest.",
			"rar": 2,
			"zone": "lava",
			"price": 2100,
			"mod": {
				"dmg": 1.78,
				"spd": 1.58,
				"poise": 2.6,
				"reach": 1.02,
				"st": 1.6
			},
			"el": "fire",
			"o": [
				114657,
				5327
			],
			"id": "k_lava"
		},
		{
			"name": "Tidecaller",
			"kind": "spear",
			"desc": "Coral grew over the shaft while its owner slept on the sea floor. He has not asked for it back.",
			"rar": 2,
			"zone": "sunken",
			"price": 1900,
			"mod": {
				"dmg": 1.25,
				"arc": 0.7,
				"spd": 1.02
			},
			"el": "frost",
			"o": [
				119984,
				5604
			],
			"id": "k_sunken"
		},
		{
			"name": "Penitent's Mace",
			"kind": "axe",
			"desc": "Every flange carries the name of a sin. There is room for more.",
			"rar": 2,
			"zone": "blood",
			"price": 2000,
			"mod": {
				"dmg": 1.5,
				"poise": 2.4,
				"spd": 1.3
			},
			"el": "blood",
			"o": [
				125588,
				4608
			],
			"id": "k_blood"
		},
		{
			"name": "Gilded Halberd",
			"kind": "spear",
			"desc": "Valdoria's guard polished it daily and used it never. That has changed.",
			"rar": 2,
			"zone": "capital",
			"price": 2300,
			"mod": {
				"dmg": 1.42,
				"arc": 0.95,
				"spd": 1.18,
				"poise": 1.6
			},
			"o": [
				130196,
				5290
			],
			"id": "k_capital"
		},
		{
			"name": "Jaguar Macuahuitl",
			"kind": "axe",
			"desc": "Obsidian teeth set in cedar. Sharper than any steel, once.",
			"rar": 2,
			"zone": "jungle",
			"price": 2100,
			"mod": {
				"dmg": 1.46,
				"spd": 1.1,
				"crit": 0.26,
				"poise": 1.3
			},
			"el": "bleed",
			"o": [
				135486,
				5819
			],
			"id": "k_jungle"
		},
		{
			"name": "Corsair Cutlass",
			"kind": "sword",
			"desc": "Won at dice, lost at dice, won again.",
			"rar": 2,
			"zone": "coral",
			"price": 1500,
			"mod": {
				"spd": 0.88,
				"dmg": 1.1,
				"crit": 0.18
			},
			"o": [
				141305,
				3567
			],
			"id": "k_coral"
		},
		{
			"name": "Dawn Lance",
			"kind": "spear",
			"desc": "It throws light, not shade. Sentinels of Avalorn sleep beside it.",
			"rar": 3,
			"zone": "aval",
			"price": 2800,
			"mod": {
				"dmg": 1.36,
				"reach": 1.6,
				"crit": 0.2
			},
			"el": "holy",
			"o": [
				144872,
				5490
			],
			"id": "k_aval"
		},
		{
			"name": "Lion Assegai",
			"kind": "spear",
			"desc": "Light enough to throw, too good to throw away.",
			"rar": 2,
			"zone": "sava",
			"price": 1500,
			"mod": {
				"spd": 0.86,
				"dmg": 1.06,
				"crit": 0.2
			},
			"o": [
				150362,
				5147
			],
			"id": "k_sava"
		},
		{
			"name": "The Butcher's Cleaver",
			"kind": "axe",
			"desc": "It has never been cleaned. You can feel it getting hungry.",
			"rar": 3,
			"boss": "butcher",
			"mod": {
				"dmg": 1.7,
				"spd": 1.28,
				"poise": 2.1,
				"crit": 0.2
			},
			"el": "bleed",
			"o": [
				155509,
				5324
			],
			"id": "b_butcher"
		},
		{
			"name": "Mirewitch's Crook",
			"kind": "spear",
			"desc": "The lamp at its head still looks at you.",
			"rar": 3,
			"boss": "mirewitch",
			"mod": {
				"dmg": 1.28,
				"reach": 1.5,
				"spd": 1.0,
				"crit": 0.2
			},
			"el": "poison",
			"o": [
				160833,
				4958
			],
			"id": "b_mirewitch"
		},
		{
			"name": "Hollow King's Oath",
			"kind": "greatsword",
			"desc": "He swore it would never leave his hand. It is lighter than you expect, and colder.",
			"rar": 3,
			"boss": "hollowking",
			"mod": {
				"dmg": 1.95,
				"spd": 1.38,
				"crit": 0.18,
				"reach": 1.36
			},
			"el": "shadow",
			"o": [
				165791,
				5984
			],
			"id": "b_hollowking"
		},
		{
			"name": "Ashen King's Brand",
			"kind": "greatsword",
			"desc": "The fire in it is not a reflection.",
			"rar": 3,
			"boss": "demon",
			"mod": {
				"dmg": 2.15,
				"spd": 1.6,
				"poise": 2.6,
				"reach": 1.34
			},
			"el": "fire",
			"o": [
				171775,
				7082
			],
			"id": "b_demon"
		},
		{
			"name": "Aldric's Last Lesson",
			"kind": "sword",
			"desc": "The sword he taught you with. It remembers every mistake you made.",
			"rar": 3,
			"boss": "regent",
			"mod": {
				"dmg": 1.45,
				"spd": 0.92,
				"crit": 0.22,
				"poise": 1.4,
				"reach": 1.1
			},
			"el": "blood",
			"o": [
				178857,
				4519
			],
			"id": "b_regent"
		},
		{
			"name": "Sylvaine's Heartroot",
			"kind": "spear",
			"desc": "Cut it and it grows back. Drop it and it takes root.",
			"rar": 3,
			"boss": "sylvaine",
			"mod": {
				"dmg": 1.34,
				"crit": 0.18,
				"spd": 1.04,
				"arc": 0.7
			},
			"el": "bleed",
			"o": [
				183376,
				6103
			],
			"id": "b_sylvaine"
		},
		{
			"name": "Khopesh of Ozymar",
			"kind": "sword",
			"desc": "Three thousand years under the sand, and the edge never noticed.",
			"rar": 3,
			"boss": "ozymar",
			"mod": {
				"dmg": 1.42,
				"arc": 1.3,
				"spd": 1.0,
				"crit": 0.18,
				"poise": 1.4
			},
			"el": "fire",
			"o": [
				189479,
				4526
			],
			"id": "b_ozymar"
		},
		{
			"name": "Halvard's Frozen Vow",
			"kind": "greatsword",
			"desc": "He held the line for a hundred winters. The ice on the blade is not melting.",
			"rar": 3,
			"boss": "halvard",
			"mod": {
				"dmg": 2.0,
				"spd": 1.5,
				"poise": 2.5,
				"reach": 1.32
			},
			"el": "frost",
			"o": [
				194005,
				7284
			],
			"id": "b_halvard"
		},
		{
			"name": "Riftshard",
			"kind": "axe",
			"desc": "A piece of the Colossus, still trying to open the sky.",
			"rar": 3,
			"boss": "colossus",
			"mod": {
				"dmg": 1.9,
				"spd": 1.52,
				"poise": 2.9,
				"reach": 1.08
			},
			"el": "shadow",
			"o": [
				201289,
				4845
			],
			"id": "b_colossus"
		},
		{
			"name": "Champion's Gladius",
			"kind": "sword",
			"desc": "The sand of the arena is ground into the grip. Nobody has asked for it to be cleaned.",
			"rar": 2,
			"boss": "champion",
			"mod": {
				"spd": 0.8,
				"dmg": 1.12,
				"crit": 0.2,
				"reach": 0.92
			},
			"o": [
				206134,
				3315
			],
			"id": "b_champion"
		},
		{
			"name": "Spiked Club",
			"kind": "axe",
			"desc": "A branch, some nails, no imagination.",
			"rar": 0,
			"price": 250,
			"mod": {
				"dmg": 1.2,
				"spd": 1.18,
				"poise": 1.6,
				"reach": 0.88
			},
			"o": [
				209449,
				3745
			],
			"id": "o_club"
		},
		{
			"name": "Cultist's Sickle",
			"kind": "dagger",
			"desc": "Harvest tool. The crop used to scream.",
			"rar": 1,
			"price": 650,
			"mod": {
				"dmg": 0.72,
				"crit": 0.34,
				"arc": 1.0
			},
			"el": "bleed",
			"o": [
				213194,
				2950
			],
			"id": "o_sickle"
		}
	],
	"items": [
		"ring_life",
		"ring_wind",
		"ring_fury",
		"ring_greed",
		"ring_guard",
		"ring_viper",
		"herb",
		"fish",
		"bread",
		"ember",
		"stoneskin",
		"estus",
		"soul_s",
		"soul_l",
		"bone",
		"cloth",
		"iron",
		"silver",
		"crystal",
		"blood_crystal",
		"ashen",
		"lantern",
		"bell",
		"journal"
	],
	"cols": 12,
	"cell": 68,
	"ang": 48
}
