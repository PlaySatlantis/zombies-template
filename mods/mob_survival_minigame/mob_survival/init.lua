mob_survival = {}
storage = minetest.get_mod_storage()

minetest.register_chatcommand("resetleaderboard", {
  description = "Reset the leaderboard for all players!",
  privs = "server",
  func = function(name, param)
    mob_survival.reset_leaderboard()
    return true, "Leaderboard successfully reset!"
  end,
})

arena_lib.register_minigame("mob_survival", {
    name = "Mob Survival",
    prefix = "[Mob Survival] ",
    icon = "arena_icon.png",
    teams = {
        "Players",
      },
    teams_color_overlay = {
        "blue"
      },
    temp_properties = {
      diff = 1,
      wave_cleared = false,
      shopkeeper = nil,
      seconds = 0,
      players_on_start = {},
      moblist = {},
      mobqueue = {}
    },
    spectator_properties = {
      diff_on_elim = 0
    },  
    is_team_chat_default = false,
    end_when_too_few = false,
    show_nametags = true,
    regenerate_map = true,
    spectate_mode = "blind",
    min_players = 1,
    hotbar = {
        slots = 8,
        background_image = "arenalib_gui_hotbar2.png"
      },
    }
)
local total_arenas = 10

for i=1,total_arenas do
  local id, arena = arena_lib.get_arena_by_name("mob_survival", "queue"..tostring(i))
  hub.HUD_arstatus_add("mob_survival", arena)
end

local function set_player_hungers()
  for _, player in pairs(minetest.get_connected_players()) do
    if not arena_lib.is_player_in_arena(player:get_player_name()) then
      mcl_hunger.set_hunger(player, 20)
    end
  end

  minetest.after(0.5, function()
    set_player_hungers()
  end)
end

mob_survival.path = minetest.get_modpath(minetest.get_current_modname())

dofile(mob_survival.path.."/SHOP_SETTINGS.lua")
dofile(mob_survival.path.."/MOB_SETTINGS.lua")
dofile(mob_survival.path.."/JOULE_SETTINGS.lua")

dofile(mob_survival.path.."/src/api.lua")
dofile(mob_survival.path.."/src/shop.lua")
dofile(mob_survival.path.."/src/shopkeeper.lua")
dofile(mob_survival.path.."/src/leaderboardzombie.lua")

local arena_manager = dofile(mob_survival.path.."/src/arena_manager.lua")

--Do lobby stuff
set_player_hungers()


local function wait_for_playerconnect()
  local any_player_joined = false
  for _, player in pairs(minetest.get_connected_players()) do
    any_player_joined = true
  end
  if any_player_joined then
    minetest.after(3, function()
      if storage:get_string("leaderboardzombie") ~= "" then
        local pos = minetest.deserialize(storage:get_string("leaderboardzombie"))
        minetest.add_entity(pos, "mob_survival:leaderboardzombie", "check")
      end
    end)
  else
    minetest.after(5, function()
      wait_for_playerconnect()
    end)
  end
end

wait_for_playerconnect()

minetest.register_on_mods_loaded(function()
  local old_def = minetest.registered_entities["mcl_bows:arrow_entity"]
  local new_def = table.copy(old_def)
  
  local old_on_step = new_def.on_step
  new_def.on_step = function(self, dtime, ...)
      self.age = (self.age or 0) + dtime
      if self.age > 3 then
          self.object:remove()
          return
      end
      return old_on_step(self, dtime, ...)
  end

  minetest.register_entity(":mcl_bows:arrow_entity", new_def)

  minetest.debug("Arrow entity updated with new age, last for 3 seconds")
end)

minetest.register_on_mods_loaded(function()
  for name, def in pairs(minetest.registered_entities) do
      if name:find("^mobs_mc:") and def.on_activate then  -- Only for mobs_mc
          local old_activate = def.on_activate
          local old_staticdata = def.get_staticdata or function() return "" end

          def.on_activate = function(self, staticdata, dtime_s)
              old_activate(self, staticdata, dtime_s)
              
              if staticdata and staticdata ~= "" then
                  self.metadata = minetest.deserialize(staticdata)
              else
                  self.metadata = {}
              end

              arena_manager.mob_activation(self)
          end

          def.get_staticdata = function(self)
              local data = old_staticdata(self)
              if self.metadata then
                  if data and data ~= "" then
                      local old_data = minetest.deserialize(data) or {}
                      for k,v in pairs(self.metadata) do
                          old_data[k] = v
                      end
                      return minetest.serialize(old_data)
                  end
                  return minetest.serialize(self.metadata)
              end
              return data
          end

          minetest.debug("Entity " .. name .. " registered with custom data")

          minetest.registered_entities[name] = def
      end
  end
end)