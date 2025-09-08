--!
--! DON'T TOUCH THIS.
--!
--! if you want to modify any of these settings just edit the file in <YOUR_WORLD_FOLDER>/mob_survival/
--Set gold addition for each round.
mob_survival.gold_addition = {
	[1] = 50,
	[2] = 50,
	[3] = 50,
	[4] = 75,
	[5] = 75,
	[6] = 100,
	[7] = 100,
	[8] = 100,
	[9] = 100,
	[10] = 100,
	[11] = 100,
	[12] = 100,
	[13] = 100,
	[14] = 100,
	[15] = 100
}

mob_survival.mob_kills_gold = {
	["mobs_mc:jockeyskeleton"] = 8,
	["mobs_mc:skeleton"] = 5,
	["mobs_mc:spider"] = 3,
	["mobs_mc:zombie"] = 3,
	["mobs_mc:buffed_skeleton"] = 20,
	["mobs_mc:buffed_zombie"] = 15,
	["mobs_mc:demon"] = 15,
}

mob_survival.shop_items = {
	--Add items to the shop. Format: ["itemname"] = <price>
	["rangedweapons:aa12"] = 200,
	["rangedweapons:mp5"] = 300,
	["rangedweapons:ak47"] = 500,
	["rangedweapons:scar"] = 500,
	["rangedweapons:m16"] = 500,
	["farming:bread"] = 25, --price for 12
	["mcl_mobitems:cooked_beef"] = 50,
	["rangedweapons:762mm"] = 25, --price for 30
	["rangedweapons:shell"] = 15,
	["rangedweapons:9mm"] = 10,
	["3d_armor:chestplate_bronze"] = 200, --Price for armor set
	["3d_armor:chestplate_steel"] = 500,
	["3d_armor:chestplate_diamond"] = 1000
}

mob_survival.start_items = {
	--Add items to the shop. Format: ["itemname"] = <amount>. Guns should always be 1
	["rangedweapons:makarov"] = 1,
	["farming:bread"] = 20,
	["rangedweapons:9mm"] = 99,
}