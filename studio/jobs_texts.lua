return function(log)
local EXACT = {["Gun"]="Rod",["Ammo"]="Bait",["GUN"]="ROD",["AMMO"]="BAIT",["Basic Bullet"]="Worm",["Copper Bullet"]="Bread Crumb",["Buckshot Shell"]="Sweet Corn",["Hollow Point"]="Krill",["Steel Slug"]="Cheese Cube",["Tracer Bullet"]="Spinner Lure",["Fire Bullet"]="Fly Lure",["Frost Bullet"]="Sardine",["Toxic Bullet"]="Glow Worm",["Shock Bullet"]="Squid Chunk",["Golden Bullet"]="Golden Spinner",["Plasma Bullet"]="Pearl Bait",["Crystal Bullet"]="Crystal Lure",["Rainbow Bullet"]="Rainbow Lure",["Galaxy Bullet"]="Cosmic Bait",["Lucky Bullet"]="Golden Worm",["Dragon Bullet"]="Royal Squid"}
local SUB = {{"GUN SHOP","ROD SHOP"},{"Gun Shop","Rod Shop"},{"AMMO SHOP","BAIT SHOP"},{"Ammo Shop","Bait Shop"},{"SNIPE ZONE","FISHING DOCK"},{"SHOOT AN ANIMAL!","CAST AT AN ANIMAL!"},{"Better ammo gives","Better bait gives"},{"when you shoot","when you cast"},{"GIVE ALL AMMO","GIVE ALL BAIT"},{"NEW GUN READY!","NEW ROD READY!"},{"FIRE","CAST"},{"Snipe for Animals","Fish for Animals"},{"SNIPE FOR ANIMALS","FISH FOR ANIMALS"},{"Snipe For Animals","Fish For Animals"}}

local n = 0
local roots = { workspace, game:GetService("StarterGui"), game:GetService("ReplicatedStorage"), game:GetService("ReplicatedFirst"), game:GetService("StarterPlayer"), game:GetService("ServerStorage") }
for _, root in ipairs(roots) do
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
			local t = d.Text
			local new = EXACT[t]
			if not new then
				new = t
				for _, p in ipairs(SUB) do
					local a, b = p[1], p[2]
					local i = 1
					while true do
						local s, e = new:find(a, i, true)
						if not s then break end
						-- FIRE only as a whole word
						if a == "FIRE" and ((s > 1 and new:sub(s - 1, s - 1):match("%w")) or new:sub(e + 1, e + 1):match("%w")) then
							i = e + 1
						else
							new = new:sub(1, s - 1) .. b .. new:sub(e + 1)
							i = s + #b
						end
					end
				end
			end
			if new ~= t then
				d.Text = new
				n += 1
				log(d:GetFullName(), "|", t, "->", new)
			end
		end
	end
end
return "texts changed: " .. n
end
