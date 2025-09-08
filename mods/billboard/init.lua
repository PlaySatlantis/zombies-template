local texturepath = minetest.get_modpath("billboard") .. "/textures/"

local boardlist = {}

-- open the texture folder 
for _, file in ipairs(minetest.get_dir_list(texturepath, false)) do

    -- possible formats:
    -- cryptologo-2.png -- name = cryptologo, scale = 2
    -- cryptologo.png -- name = cryptologo, scale = 1

    local fileparts = {}

    -- split file name into parts at "-" and "."
    local name_and_scale = string.match(file, "^(.-)%.")
    local scale = 1

    if name_and_scale:find("-") then
        local name, scale_str = name_and_scale:match("^(.-)%-(%d+)$")
        if name and scale_str then
            table.insert(boardlist, {
                title = name,
                scale = tonumber(scale_str),
                file = file
            })
        end
    else
        local title = name_and_scale
        table.insert(boardlist, {
            title = title,
            scale = scale,
            file = file
        })
    end
end

-- Register the nodes
for i, n in ipairs(boardlist) do
    minetest.register_node("billboard:bb_" .. n.title, {
        description = n.title,
        drawtype = "signlike",
        visual_scale = n.scale,
        tiles = {
            n.file
        },
        inventory_image = n.file,
        wield_image = n.file,
        paramtype = "light",
        paramtype2 = "wallmounted",
        sunlight_propagates = true,
        walkable = false,
        light_source = 1, -- reflecting a bit of light might be expected
        selection_box = {
            type = "wallmounted"
        },
        groups = {choppy = 2, dig_immediate = 3, attached_node = 1, picture = 1},
        legacy_wallmounted = true,
    })
end
