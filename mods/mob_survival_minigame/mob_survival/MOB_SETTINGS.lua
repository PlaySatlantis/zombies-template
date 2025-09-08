--!
--! DON'T TOUCH THIS.
--!
--! if you want to modify any of these settings just edit the file in <YOUR_WORLD_FOLDER>/mob_survival/
--Add mobs with a given difficulty
mob_survival.mobdiffs = {}
mob_survival.mobdiffs["mobs_mc:buffed_skeleton"] = {diff = 10, min_round = 10}
mob_survival.mobdiffs["mobs_mc:buffed_zombie"] = {diff = 10, min_round = 10}
-- mob_survival.mobdiffs["mobs_mc:demon"] = {diff = 20, min_round = 15}
mob_survival.mobdiffs["mobs_mc:jockeyskeleton"] = {diff = 8, min_round = 7, max_round = 19}
mob_survival.mobdiffs["mobs_mc:skeleton"] = {diff = 3, min_round = 4, max_round = 10}
mob_survival.mobdiffs["mobs_mc:zombie"] = {diff = 2, min_round = 1, max_round = 10}
mob_survival.mobdiffs["mobs_mc:spider"] = {diff = 1, min_round = 1, max_round = 10}

--Add the total difficulty of all mobs that can spawn in a wave.
--The difficulty for each wave is total_mob_diff*wave_number.
--So for wave 3 and total_mob_diff 4, the total diff of mobs that can spawn is 12
mob_survival.total_mob_diff = 15

-- Define max amount of mobs simultaniously in an arena.
-- If the amount of mobs exceeds this limit then it will start putting them in queue,
-- spawning the mobs when other mobs get killed.
mob_survival.max_mobs_in_arena = 100

mob_survival.custom_rounds = {}

