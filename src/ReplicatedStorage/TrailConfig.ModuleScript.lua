local T = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

T.LIST = {
    { id = "White",  name = "White Trail",  rarity = "Common",    train = 1.5, price = 5e+04,
      image = "rbxassetid://102991199067627",
      colors = { rgb(255, 255, 255), rgb(214, 226, 244) } },

    { id = "Green",  name = "Green Trail",  rarity = "Uncommon",  train = 1.75, price = 5e+06,
      image = "rbxassetid://85903275527964",
      colors = { rgb(150, 255, 160), rgb(73, 237, 96) } },

    { id = "Blue",   name = "Blue Trail",   rarity = "Rare",      train = 2.0, price = 3e+08,
      image = "rbxassetid://77341958348727",
      colors = { rgb(140, 200, 255), rgb(57, 138, 255) } },

    { id = "Purple", name = "Purple Trail", rarity = "Epic",      train = 2.25, price = 1.5e+10,
      image = "rbxassetid://103482595595967",
      colors = { rgb(210, 170, 255), rgb(162, 101, 255) } },

    { id = "Golden", name = "Golden Trail", rarity = "Legendary", train = 2.5, price = 5e+11,
      image = "rbxassetid://124757260137443",
      colors = { rgb(255, 245, 150), rgb(255, 223, 55) } },

    { id = "Orange", name = "Orange Trail", rarity = "Mythic",    train = 2.75, price = 2e+13,
      image = "rbxassetid://101874541116451",
      colors = { rgb(255, 210, 130), rgb(255, 161, 45) } },

    { id = "Red",    name = "Red Trail",    rarity = "Divine",    train = 3.0, price = 2e+14,
      image = "rbxassetid://73703804410652",
      colors = { rgb(255, 150, 150), rgb(255, 71, 71) } },
}

local Money = require(script.Parent:WaitForChild("MonetizationConfig"))
local byId = {}
for i, t in ipairs(T.LIST) do
    t.order = i
    local m = Money.TRAILS[t.id] or {}
    t.productId = tonumber(m.productId) or 0
    t.robux = tonumber(m.price) or 0
    byId[t.id] = t
end

function T.byId(id)
    return byId[id]
end

return T
