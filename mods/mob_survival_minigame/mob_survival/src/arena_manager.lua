local arena_manager = {}

storage = minetest.get_mod_storage()

mob_survival.eliminated_players_invs = {}

local def_list_sizes = {
    main = 32,
    craft = 9,
    craftpreview = 1,
    craftresult = 1
}


local function split(inputstr, sep)
    if sep == nil then
      sep = "%s"
    end
    local t = {}
    for str in string.gmatch(inputstr, "([^"..sep.."]+)") do
      table.insert(t, str)
    end
    return t
end

local function tablelen(T)
    local count = 0
    for k, v in pairs(T) do count = count + 1 end
    return count
end

local function keyset(T)
    local keyset={}
    local n=0

    for k,v in pairs(T) do
        n=n+1
        keyset[n]=k
    end
    return keyset
end

function table.copy(t)
    local t2 = {}
    -- iterate the array
    for k,v in pairs(t)
    do
       t2[k] = v
    end
    return t2
 end

local function startswith(string, start)
    return string:sub(1, #start) == start
end

local function inventory_serialize(p_name, inv)
	local s_table = {}
	local lists = inv:get_lists()
	for list_name, list in pairs(lists) do
		s_table[list_name] = {}
		for idx, item in ipairs(list) do
			local item_str = item:to_string()
            local _, _, item_name = item_str:find("^([^%s]+)")
            if item_name then
                if core.registered_items[item_name] then
                    s_table[list_name][idx] = item_str
                else
                    core.log("warning", "tribyu_inventory.serialize: removing unknown item " .. item_str .. " from " .. p_name)
                    s_table[list_name][idx] = ""
                end
            end
		end
	end
	return core.serialize(s_table)
end

local function inventory_deserialize(p_name, s_inv, inv)
	local lists = core.deserialize(s_inv)
	if lists then
        for list_name, list in pairs(lists) do
            local list_size = def_list_sizes[list_name] or 0
            for idx, item in ipairs(list) do
                local _, _, item_name = item:find("^([^%s]+)")
                if item_name and not core.registered_items[item_name] then
                    core.log("warning", "tribyu_inventory.deserialize: removing unknown item " .. item .. " from " .. p_name)
                    list[idx] = ""
                end
            end
            while #list < list_size do
                table.insert(list, "")
            end
        end
        inv:set_lists(lists)
        return true
	end
	return false
end

local function add_joules(p_name, amount)
    -- Function is not available in template
end

local old_death_screen = minetest.show_death_screen

minetest.show_death_screen = function(player, reason)
	return
end

local random = math.random
local mobnames = keyset(mob_survival.mobdiffs)

mob_survival.register_global_callback(function(mob_name, killer)
    local p_meta = killer:get_meta()
    if p_meta then
      local mob_human_name = split(mob_name, ":")[2]
      -- Handle quests data
      local quest_data = minetest.deserialize(p_meta:get_string("quest_data"))
      if quest_data[mob_human_name] then
        quest_data[mob_human_name] = quest_data[mob_human_name] + 1
      else
        quest_data[mob_human_name] = 1
      end

      local kill_item = killer:get_wielded_item():get_name()

      if quest_data[kill_item] then
        quest_data[kill_item] = quest_data[mob_human_name] + 1
      else
        quest_data[kill_item] = 1
      end

      p_meta:set_string("quest_data", minetest.serialize(quest_data))

      -- Handle gold and joule additions
      local gold = p_meta:get_int("gold")

      local joules_add = p_meta:get_int("joules_add")
      joules_add = joules_add + mob_survival.mob_kills_joules
      p_meta:set_int("joules_add", joules_add)

      if mob_survival.mob_kills_gold[mob_name] then
        local addition = mob_survival.mob_kills_gold[mob_name]
        p_meta:set_int("gold", gold+addition)
        arena_lib.HUD_send_msg("hotbar", killer:get_player_name(), "You just got "..addition.." gold for killing a "..mob_human_name:gsub("_", " ").."!")
        p_meta:set_int("is_kill_HUD_active", 1)
        minetest.after(2, function(p_meta)
            p_meta:set_int("is_kill_HUD_active", 0)
        end, p_meta)
      end
    end
end)

core.register_on_joinplayer(function(player, last_login)
    core.after(0.5, function()
        local inv = player:get_inventory()
        local main_inv = inv:get_list("main")
        for i,itemstack in pairs(main_inv) do
            inv:remove_item("main", itemstack)
        end
    end)
end)

local function give_initial_stuff(inv)
    local sword = ItemStack("default:sword_steel")

    sword:get_meta():set_tool_capabilities({
        full_punch_interval = 0.8,
        groupcaps={
            snappy={times={[1]=2.5, [2]=1.20, [3]=0.35}, uses=9999, maxlevel=2},
        },
        damage_groups = {fleshy=6},
    })

    inv:add_item("main", sword)
    for item, amount in pairs(mob_survival.start_items) do
        inv:add_item("main", item.." "..amount)
    end
end

function clearMobs(arena)
    for _, mob in pairs(minetest.luaentities) do
        if mob then
            if mob.metadata and mob.metadata.arena then
                if mob.metadata.arena == arena.name then
                    mob.object:remove()
                end
            end
        end
    end

    minetest.log("action", "[mobs_mc] Cleared mobs from arena " .. arena.name)
end

arena_lib.on_join("mob_survival", function(p_name, arena, as_spectator, was_spectator)
    local inv = minetest.get_player_by_name(p_name):get_inventory()
    local p_meta = minetest.get_player_by_name(p_name):get_meta()
    if as_spectator then return end

    if not mob_survival.eliminated_players_invs[p_name] then
        give_initial_stuff(inv)

        local player = minetest.get_player_by_name(p_name)
        local p_meta = player:get_meta()


        p_meta:set_int("gold", 0)
        armor:remove_all(minetest.get_player_by_name(p_name))
    else
        local s_inv = mob_survival.eliminated_players_invs[p_name].inventory
        local gold = mob_survival.eliminated_players_invs[p_name].gold

        p_meta:set_int("gold", gold)

        if not inventory_deserialize(p_name, s_inv, inv) then
            give_initial_stuff(inv)
        end
    end
    p_meta:set_int("eliminated", 0)
    p_meta:set_int("waves_survived", 0)
end)

arena_lib.on_load("mob_survival", function(arena)
    arena.game_id = generate_random_id()
    arena.players_on_start = table.copy(arena.players)

    for pl_name, _ in pairs(arena.players) do
      armor:remove_all(minetest.get_player_by_name(pl_name))
      local inv = minetest.get_player_by_name(pl_name):get_inventory()
      give_initial_stuff(inv)

      local player = minetest.get_player_by_name(pl_name)
      local p_meta = player:get_meta()

      p_meta:set_int("eliminated", 0)
      p_meta:set_int("waves_survived", 0)
      p_meta:set_int("gold", 0)
      p_meta:set_int("joules_add", 0)
      p_meta:set_int("is_kill_HUD_active", 0)
      p_meta:set_int("mcl_hunger:hunger", 20)

      p_meta:set_string("quest_data", minetest.serialize({}))
    end
end)

local function checkShopkeeper(arena)
    if (arena.shopkeeper) then
        arena.shopkeeper:remove()
    end

    local json = minetest.deserialize(storage:get_string("shopkeeper"))
    for i, pos in pairs(json) do
        local pos_arena = arena_lib.get_arena_by_pos(pos)
        if pos_arena and pos_arena.name == arena.name then
            arena.shopkeeper = minetest.add_entity(pos, "mob_survival:shopkeeper", arena.name)
        end
    end

    arena.shopkeeper:set_properties({
        nametag = "Supplies | Round: " .. arena.diff,
        nametag_color = "#eb9e34"
    })

    minetest.log("action", "[mobs_mc] Shopkeeper added to arena ")

end

arena_lib.on_start("mob_survival", function(arena)
    minetest.log("action", "[mobs_mc] Starting mob survival arena with game id" .. arena.game_id)

    checkShopkeeper(arena)

    wave_clear(arena)
    on_time_tick(arena)
end)

arena_lib.on_end("mob_survival", function(arena, winners, is_forced)
    if is_forced then
        arena.shopkeeper:remove()
    end

    clearMobs(arena)

    arena.game_id = nil

    for pl_name, _ in pairs(arena.players_on_start) do
        local player = minetest.get_player_by_name(pl_name)
        armor:remove_all(player)

        --Calculate highscores
        minetest.after(1, function()
            if player then
                if not arena_lib.is_player_in_arena(pl_name, "mob_survival") then
                    player:set_pos(hub.get_hub_spawn_point())
                end
                local highscore = mob_survival.check_record_and_set(arena.diff)
                if highscore then
                    if highscore == arena.diff then
                        minetest.chat_send_player(pl_name, "You have set a new highscore of "..highscore.."!")
                    else
                    minetest.chat_send_player(pl_name, "You have beaten your highscore of "..highscore..
                    "! Your new highscore is: "..arena.diff.."!")
                    end
                else
                    minetest.chat_send_player(pl_name, "You haven't beaten your highscore :(.")
                end
            end
        end)
        if player then
            local p_meta = player:get_meta()

            local joules_add = p_meta:get_int("joules_add")
            --Add joules
            if arena.diff ~= 1 then
                for i=1,arena.diff do
                    if mob_survival.joule_addition[i] then
                        joules_add = joules_add + mob_survival.joule_addition[i]
                    else
                        joules_add = joules_add + mob_survival.joule_addition[#mob_survival.joule_addition]
                    end
                end
            end
            add_joules(pl_name, joules_add)

            p_meta:set_int("gold", 0)

            if not arena_lib.is_player_in_arena(pl_name, "mob_survival") then
                local inv = player:get_inventory()
                for i, stack in pairs(inv:get_list("main")) do
                    inv:remove_item("main", stack)
                end
            end

            local waves_survived = p_meta:get_int("waves_survived")
            local highscore = mob_survival.check_record_and_set(pl_name, waves_survived)
        end
    end
end)

function queue_check(arena)
    if #arena.mobqueue == 0 or not arena.in_game then
        return
    end

    if arena.moblist and #arena.moblist >= mob_survival.max_mobs_in_arena then
        return
    end

    -- Cache spawn areas for this arena if not already cached
    if not arena.valid_spawn_areas then
        local spawn_areas = minetest.deserialize(storage:get_string("spawn_coords"))
        arena.valid_spawn_areas = {}
        for _, area in ipairs(spawn_areas) do
            local arena_at_pos = arena_lib.get_arena_by_pos(area)
            if arena_at_pos and arena_at_pos.name == arena.name then
                table.insert(arena.valid_spawn_areas, area)
            end
        end
    end

    -- If no valid spawn areas found
    if #arena.valid_spawn_areas == 0 then
        minetest.log("error", "No valid spawn areas found for arena: " .. arena.name)
        return
    end

    -- Helper function to get random spawn position
    local function get_spawn_pos(mobName)
        local area = arena.valid_spawn_areas[random(#arena.valid_spawn_areas)]
        if mobName == "mobs_mc:demon" then
            area.y = area.y + 5
        end
        return area
    end

    local mob_name = arena.mobqueue[1]

    -- Spawn mob and remove from queue
    spawn_new_mob(arena, mob_name, get_spawn_pos(mob_name))
    table.remove(arena.mobqueue, 1)
end

function on_time_tick(arena)

    for pl_name, _ in pairs(arena.players) do
        local player = minetest.get_player_by_name(pl_name)
        local p_meta = player:get_meta()
        if p_meta:get_int("is_kill_HUD_active") == 0 then
            arena_lib.HUD_send_msg("hotbar", pl_name, "Mobs left: " .. #arena.moblist+#arena.mobqueue .. " | Gold: " .. p_meta:get_int("gold"))
        end
    end

    if (tablelen(arena.moblist) + tablelen(arena.mobqueue)) == 0 and not arena.wave_cleared then
        arena.wave_cleared = true
        arena.diff = arena.diff + 1
        arena.seconds = 10

        for pl_name, _ in pairs(arena.players) do
            local player = minetest.get_player_by_name(pl_name)
            local p_meta = player:get_meta()

            p_meta:set_int("waves_survived", arena.diff-1)

            local gold_player = p_meta:get_int("gold")

            if not gold_player then
                gold_player = 0
            end
            local increase
            if mob_survival.gold_addition[arena.diff-1] ~= nil then
                gold_player = gold_player + mob_survival.gold_addition[arena.diff-1]
                increase = mob_survival.gold_addition[arena.diff-1]
            else
                gold_player = gold_player + mob_survival.gold_addition[#mob_survival.gold_addition]
                increase = mob_survival.gold_addition[#mob_survival.gold_addition]
            end
            p_meta:set_int("gold", gold_player)
            arena_lib.HUD_send_msg("broadcast", pl_name, "Wave cleared! You got "..increase.." gold for clearing this wave!")
        end
    end

    if arena.wave_cleared then
        arena.seconds = arena.seconds - 1
        if arena.seconds <= 5 then
            arena_lib.HUD_send_msg_all("broadcast", arena, "Wave cleared! Wave "..arena.diff.." starts in "..arena.seconds.."!")
        end
        if arena.seconds == 0 then
            arena_lib.HUD_hide("broadcast", arena)
            wave_clear(arena)
            arena.wave_cleared = false
            checkShopkeeper(arena)
        end
    end

    local restart_time_tick = true
    if arena.players_amount == 0 then
        restart_time_tick = false
    end

    if restart_time_tick then
        minetest.after(1, function()
            on_time_tick(arena)
        end, arena)
    end

    queue_check(arena)
end

function wave_clear(arena)
    minetest.log("action", "[mobs_mc] Wave cleared! Wave " .. arena.diff .. " starts in " .. arena.seconds .. " seconds!")

    -- Cache spawn areas for this arena
    if not arena.valid_spawn_areas then
        local spawn_areas = minetest.deserialize(storage:get_string("spawn_coords"))
        arena.valid_spawn_areas = {}
        for _, area in ipairs(spawn_areas) do
            local pos_arena = arena_lib.get_arena_by_pos(area)
            if pos_arena and pos_arena.name == arena.name then
                table.insert(arena.valid_spawn_areas, area)
            end
        end
    end

    -- Helper function to get random spawn position
    local function get_spawn_pos(mobName)
        local area = arena.valid_spawn_areas[random(#arena.valid_spawn_areas)]
        if mobName == "mobs_mc:demon" then
            area.y = area.y + 5
        end
        return area
    end

    -- Handle custom rounds
    if mob_survival.custom_rounds[arena.diff] then
        for mobName, amount in pairs(mob_survival.custom_rounds[arena.diff]) do
            for i = 1, amount do
                if arena.moblist and #arena.moblist >= mob_survival.max_mobs_in_arena then
                    table.insert(arena.mobqueue, mobName)
                else
                    spawn_new_mob(arena, mobName, get_spawn_pos(mobName))
                end
            end
        end
        return
    end


    -- Handle normal rounds
    local totaldiff = math.floor((1.2 ^ arena.diff) * mob_survival.total_mob_diff)
    local currentdiff = 0
    local available_mobs = {}

    -- Pre-filter available mobs for this round
    for _, mobName in ipairs(mobnames) do
        local mob_data = mob_survival.mobdiffs[mobName]
        local max_round = mob_data.max_round or 999
        if arena.diff >= mob_data.min_round and arena.diff <= max_round then
            table.insert(available_mobs, {
                name = mobName,
                diff = mob_data.diff
            })
        end
    end

    -- Spawn mobs until difficulty target is reached
    while currentdiff <= totaldiff and #available_mobs > 0 do
        local mob_index = random(#available_mobs)
        local mob_data = available_mobs[mob_index]

        if arena.moblist and #arena.moblist >= mob_survival.max_mobs_in_arena then
            table.insert(arena.mobqueue, mob_data.name)
        else
            spawn_new_mob(arena, mob_data.name, get_spawn_pos(mob_data.name))
        end

        currentdiff = currentdiff + mob_data.diff
    end
end

function spawn_new_mob(arena, mobName, pos)
    local mob = minetest.add_entity(pos, mobName)
    local mob_id = generate_random_id()

    mob:get_luaentity().metadata = {}
    mob:get_luaentity().metadata.arena = arena.name
    mob:get_luaentity().metadata.game_id = arena.game_id
    mob:get_luaentity().metadata.mob_id = mob_id

    table.insert(arena.moblist, mob_id)

    updateNameTag(mob)
    activate_mob_death_check(mob)
end

function generate_random_id()
    local id = ""

    for i=1,10 do
        id = id .. tostring(math.random(0, 9))
    end

    return id
end

-- Function to be called on mob activation
function arena_manager.mob_activation(self)
    if (self.metadata) then
        if (self.metadata.arena) then
            local id,arena = arena_lib.get_arena_by_name("mob_survival", self.metadata.arena)

            if (arena and arena.in_game and self.metadata.game_id == arena.game_id) then
                updateNameTag(self.object)
            end

            activate_mob_death_check(self.object)
        end
    end
end

function updateNameTag(mob)
    mob:set_nametag_attributes({
        text = "V",
        color = {a=255, r=255, g=0, b=0},
        bgcolor = {a=0, r=0, g=0, b=0}
    })
end

function activate_mob_death_check(mob)
    local current_on_step = mob:get_luaentity().on_step
    local current_on_die = mob:get_luaentity().on_die

    mob:get_luaentity().on_step = function(self, dtime)
        if current_on_step then
            current_on_step(self, dtime)
        end
        check_if_mob_is_dead(self, true)
    end

    mob:get_luaentity().on_die = function(self, killer)
        if current_on_die then
            current_on_die(self, killer)
        end
        check_if_mob_is_dead(self, false)
    end
end

function check_if_mob_is_dead(mob, check_health)
    -- Validate mob and metadata
    if not mob or not mob.metadata or not mob.metadata.arena then
        minetest.log("warning", "[mobs_mc] Invalid mob or metadata in check_if_mob_is_dead")
        if mob and mob.object then
            mob.object:remove()
        end
        return
    end

    local id, arena = arena_lib.get_arena_by_name("mob_survival", mob.metadata.arena)

    -- Check if arena exists
    if not arena then
        minetest.log("warning", "[mobs_mc] Arena not found for mob " .. (mob.name or "unknown") .. " in check_if_mob_is_dead")
        if mob.object then
            mob.object:remove()
        end
        return
    end

    if mob.metadata.game_id ~= arena.game_id then
        mob.object:remove()
        minetest.log("action", "[mobs_mc] Removed mob " .. mob.name .. " because arena game id mismatch")
        return
    end

    if (check_health and mob.health > 0) then return end

    -- Handle mob death here
    local mob_id = mob.metadata.mob_id

    -- Find and remove mob_id from moblist array
    if arena.moblist then
        for i, id in ipairs(arena.moblist) do
            if id == mob_id then
                table.remove(arena.moblist, i)
                minetest.log("action", "[mobs_mc] Mob removed from arena " .. mob.metadata.arena)
                break
            end
        end
    else
        minetest.log("warning", "[mobs_mc] Arena moblist not found in check_if_mob_is_dead")
    end
end

arena_lib.on_quit("mob_survival", function(arena, p_name, is_spectator, reason, p_properties)
    local player = core.get_player_by_name(p_name)
    armor:remove_all(player)

    if player then
        local p_meta = player:get_meta()
        p_meta:set_int("eliminated", 1)
    end

    local players_eliminated = 0
    for pl_name, _ in pairs(arena.players_on_start) do
        local p = core.get_player_by_name(pl_name)
        if p then
            local meta = p:get_meta()
            if meta:get_int("eliminated") == 1 then
                players_eliminated = players_eliminated + 1
            end
        end
    end

    if arena.players_amount ~= 0 then
        core.after(1, function()
            local p = core.get_player_by_name(p_name)
            if p then
                p:set_pos(hub.get_hub_spawn_point())
            end
        end)
    end
end)

--Handle eliminations
arena_lib.on_death("mob_survival", function(arena, p_name, reason)
    local player = minetest.get_player_by_name(p_name)
    local p_meta = player:get_meta()

    p_meta:set_int("eliminated", 1)
    mob_survival.eliminated_players_invs[p_name] = {inventory = inventory_serialize(p_name, player:get_inventory()),
                                                    gold = p_meta:get_int("gold")}
    arena.players[p_name].diff_on_elim = arena.diff

    arena_lib.remove_player_from_arena(p_name, 1, "mobs", nil, true)

    for ps_name, _ in pairs(arena.players) do
        if ps_name and arena.players_amount > 0 then
            local spectate_player = minetest.get_player_by_name(ps_name)
            arena_lib.spectate_target("mob_survival", arena, p_name, spectate_player, spectate_player:get_player_name())
            arena.spectators[p_name].diff_on_elim = arena.diff
            check_for_respawn(p_name, arena.name)
            break
        end
    end

    if (arena.players_amount == 0) then
        clearMobs(arena)
    end
end)

function check_for_respawn(pl_name, arena_name)
    local player = minetest.get_player_by_name(pl_name)
    local id, arena = arena_lib.get_arena_by_name("mob_survival", arena_name)
    if not arena.spectators[pl_name] then return end -- Check if player left using the leave item
    local diff_on_elim = arena.spectators[pl_name].diff_on_elim

    if arena.diff ~= diff_on_elim then
        arena_lib.leave_spectate_mode(pl_name)
        arena_lib.join_arena("mob_survival", pl_name, id, false, true)
        local p_meta = player:get_meta()
        p_meta:set_int("eliminated", 0)
    else
        local restart_respawn_check = true
        for pl_name, _ in pairs(arena.players) do
            local player = minetest.get_player_by_name(pl_name)
            local p_meta = player:get_meta()

            local players_eliminated = 0

            if p_meta:get_int("eliminated") == 1 then
                players_eliminated = players_eliminated + 1
                if players_eliminated == tablelen(arena.players) then
                    restart_respawn_check = false
                end
            end
        end
        if restart_respawn_check then
            minetest.after(1, function()
                check_for_respawn(pl_name, arena_name)
            end, pl_name, arena_name)
        end
    end
end

-- register commands

mob_survival.setup_pos = {}

minetest.register_chatcommand("/shopkeeper", {
    description = "Set the spawnpoint of the shopkeeper!",
    privs = "server",
    func = function(name)
        local player = minetest.get_player_by_name(name)

        local spawn_areas = storage:get_string("shopkeeper")

        local json
        if not spawn_areas or spawn_areas == "" then
            json = {}
        else
            json = minetest.deserialize(spawn_areas)
        end

        table.insert(json, player:get_pos())

        storage:set_string("shopkeeper", minetest.serialize(json))

        return true, "Spawn point for shopkeeper created!"
    end,
})

--[[minetest.register_chatcommand("/leaderboard", {
    description = "Set the spawnpoint of the leaderboard zombie",
    privs = "server",
    func = function(name)
        local player = minetest.get_player_by_name(name)

        storage:set_string("leaderboardzombie", minetest.serialize(player:get_pos()))

        return true, "Spawn point for leaderboard zombie created!"
    end,
})]]

minetest.register_chatcommand("reset_shopkeeper", {
    description = "Set the spawnpoint of the shopkeeper!",
    privs = "server",
    func = function(name)
        storage:set_string("shopkeeper", "")

        return true, "Spawn points for shopkeeper successfully reset!"
    end,
})


local function calculate_spawn_points(arena)
    local spawn_coords = {}
    local spawn_coords_str = storage:get_string("spawn_coords")

    if spawn_coords_str and spawn_coords_str ~= "" then
        spawn_coords = minetest.deserialize(spawn_coords_str)
    end

    local arena_spawn_points = 0

    for _, pos in ipairs(spawn_coords) do
        local arena = arena_lib.get_arena_by_pos(pos)
        if arena and arena.name == arena.name then
            arena_spawn_points = arena_spawn_points + 1
        end
    end

    return arena_spawn_points
end


minetest.register_chatcommand("spawnmob", {
    description = "Set point to spawn a mob",
    privs = "server",
    func = function(name)

        local player = minetest.get_player_by_name(name)
        local player_pos = player:get_pos()
        local arena = arena_lib.get_arena_by_pos(player_pos)

        if not arena then
            return false, "No arena found at that position!"
        end

        local spawn_coords = {}
        local spawn_coords_str = storage:get_string("spawn_coords")

        if spawn_coords_str and spawn_coords_str ~= "" then
            spawn_coords = minetest.deserialize(spawn_coords_str)
        end

        table.insert(spawn_coords, player_pos)
        storage:set_string("spawn_coords", minetest.serialize(spawn_coords))

        return true, "Spawn point for mob created for arena " .. arena.name .. "! Total spawn points: " .. calculate_spawn_points(arena.name)
    end,
})

minetest.register_chatcommand("clearspawns", {
    description = "Clear all spawn points for specified arena",
    privs = "server",
    params = "<arena_name>",
    func = function(name, param)
        if not param or param == "" then
            return false, "Please specify an arena name"
        end

        local spawn_coords = {}
        local spawn_coords_str = storage:get_string("spawn_coords")

        if spawn_coords_str and spawn_coords_str ~= "" then
            spawn_coords = minetest.deserialize(spawn_coords_str)
        end

        local new_spawn_coords = {}
        local removed = 0

        -- Keep spawn points that don't belong to specified arena
        for _, pos in ipairs(spawn_coords) do
            local arena = arena_lib.get_arena_by_pos(pos)
            if not arena or arena.name ~= param then
                table.insert(new_spawn_coords, pos)
            else
                removed = removed + 1
            end
        end

        storage:set_string("spawn_coords", minetest.serialize(new_spawn_coords))

        if removed == 0 then
            return false, "No spawn points found for arena " .. param
        end

        return true, "Removed " .. removed .. " spawn points from arena " .. param
    end,
})

return arena_manager
