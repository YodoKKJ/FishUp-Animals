local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS:WaitForChild("GameConfig"))
local FriendBoost = require(game:GetService("ServerScriptService"):WaitForChild("Services"):WaitForChild("FriendBoostService"))
local Paint = require(RS:WaitForChild("AnimalPaint"))
local Mutations = require(RS:WaitForChild("MutationConfig"))
local Sell = require(RS:WaitForChild("SellConfig"))

local map = workspace:WaitForChild("GameWorld")
local pens = map:WaitForChild("SpawnPens")

local Remotes = RS:WaitForChild("Remotes")
local remote = Remotes:FindFirstChild("Nest")
if not remote then
    remote = Instance.new("RemoteEvent")
    remote.Name = "Nest"
    remote.Parent = Remotes
end

local animals = map:FindFirstChild("PlacedAnimals")
if not animals then
    animals = Instance.new("Folder")
    animals.Name = "PlacedAnimals"
    animals.Parent = map
end

local UpgradeCfg = require(RS:WaitForChild("UpgradeConfig"))
local PLOT_MAX_LEVEL = UpgradeCfg.MAX_LEVEL

local function upgradePrice(level)
    return UpgradeCfg.price("PEN", level)
end

local HttpService = game:GetService("HttpService")
local function newKey()
    return HttpService:GenerateGUID(false)
end

local PET_KG = Cfg.PET_KG or { 0.15, 0.6, 1.5, 4, 12, 40 }
local function hashOf(s)
    local h = 0
    for i = 1, #s do h = (h * 31 + s:byte(i)) % 1000003 end
    return h
end
local function traitsOf(e, size, key)
    local gender, kg = e and e.gender, e and tonumber(e.kg)
    if gender ~= "Male" and gender ~= "Female" or not kg then
        local h = hashOf(tostring(key or newKey()))
        if gender ~= "Male" and gender ~= "Female" then
            gender = (h // 31) % 2 == 0 and "Male" or "Female"
        end
        if not kg then
            kg = math.floor((PET_KG[size] or 1) * (0.85 + (h % 31) / 100) * 100 + 0.5) / 100
        end
        if e then e.gender, e.kg = gender, kg end
    end
    return gender, kg
end
local function stampTraits(inst, gender, kg)
    inst:SetAttribute("Gender", gender)
    inst:SetAttribute("WeightKg", kg)
end

local function animalCap(pen)
    return UpgradeCfg.petCap(pen:GetAttribute("PlotLevel"))
end

local FENCE_INSET = 5

local rects = {}
local function measure(pen)
    local sign = pen:FindFirstChild("Sign")
    local lo = Vector3.new(1e9, 1e9, 1e9)
    local hi = Vector3.new(-1e9, -1e9, -1e9)
    for _, p in ipairs(pen:GetDescendants()) do
        if p:IsA("BasePart") and not (sign and p:IsDescendantOf(sign)) then
            lo = lo:Min(p.Position - p.Size / 2)
            hi = hi:Max(p.Position + p.Size / 2)
        end
    end
    rects[pen] = {
        minX = lo.X + FENCE_INSET, maxX = hi.X - FENCE_INSET,
        minZ = lo.Z + FENCE_INSET, maxZ = hi.Z - FENCE_INSET,
        floorY = lo.Y,
    }
end
for _, pen in ipairs(pens:GetChildren()) do
    measure(pen)
    pen:GetAttributeChangedSignal("PlotLevel"):Connect(function()
        task.defer(measure, pen)
        task.delay(0.5, measure, pen)
    end)
end

local lastMeasure = 0
local function penAt(pos)
    if os.clock() - lastMeasure > 2 then
        lastMeasure = os.clock()
        for _, pen in ipairs(pens:GetChildren()) do measure(pen) end
    end
    for pen, r in pairs(rects) do
        if pos.X >= r.minX and pos.X <= r.maxX and pos.Z >= r.minZ and pos.Z <= r.maxZ then
            return pen, r
        end
    end
    return nil
end

local function penOf(plr)
    for _, pen in ipairs(pens:GetChildren()) do
        if pen:GetAttribute("OwnerUserId") == plr.UserId then return pen end
    end
    return nil
end

local function penFrame(pen)
    local r = rects[pen]
    if not r then return nil end
    return (r.minX + r.maxX) / 2, (r.minZ + r.maxZ) / 2,
           (r.maxX - r.minX) / 2, (r.maxZ - r.minZ) / 2
end

local function animalListOf(plr)
    local Profile = _G.Profile
    local prof = Profile and Profile.get(plr)
    if not prof then return nil end
    if type(prof.NestAnimals) ~= "table" then prof.NestAnimals = {} end
    return prof.NestAnimals
end

local function rememberAnimal(plr, pen, pos, zone, tier, size, species, luck, gender, kg, mutation)
    local list = animalListOf(plr)
    if not list then return end
    local cx, cz, hx, hz = penFrame(pen)
    if not cx then return end
    local key = newKey()
    list[#list + 1] = {
        key = key,
        zone = zone, tier = tier, size = size, species = species, luck = luck,
        gender = gender, kg = kg, mutation = mutation,
        u = math.clamp((pos.X - cx) / math.max(1, hx), -0.95, 0.95),
        v = math.clamp((pos.Z - cz) / math.max(1, hz), -0.95, 0.95),
    }
    return key
end

local function petInventoryOf(plr)
    local Profile = _G.Profile
    local prof = Profile and Profile.get(plr)
    if not prof then return nil end
    if type(prof.PetInventory) ~= "table" then prof.PetInventory = {} end
    return prof.PetInventory
end

local function forgetByKey(list, key)
    if not (list and key and key ~= "") then return false end
    for i = #list, 1, -1 do
        if list[i].key == key then
            table.remove(list, i)
            return true
        end
    end
    return false
end

local function deny(plr, text)
    remote:FireClient(plr, "deny", text)
end

local function waitIdle(plr, seconds)
    local deadline = os.clock() + (seconds or 30)
    while plr.Parent and plr:GetAttribute("ProfileCommitBusy") and os.clock() < deadline do
        task.wait(0.1)
    end
    return plr.Parent ~= nil and not plr:GetAttribute("ProfileCommitBusy")
end

local function animalIndex(size, tier)
    if tier >= 3 then return 6 + (tier - 2) end
    return math.clamp(size, 1, 6)
end

local SpecialEggs = require(RS:WaitForChild("SpecialEggConfig"))

local function animalTemplate(zone, tier, size, species)
    local special = SpecialEggs.model(species)
    if special then
        local copy = special:Clone()
        Paint.paint(copy, tier or 1)
        return copy
    end
    local folder = workspace:FindFirstChild("AnimalLibrary")
    folder = folder and (folder:FindFirstChild("Zone" .. zone) or folder:FindFirstChild("Default"))
    if folder then
        local list = folder:GetChildren()
        table.sort(list, function(a, b) return a.Name < b.Name end)
        if #list > 0 then

            local pick = species and folder:FindFirstChild(species)
            pick = pick or list[((animalIndex(size or 1, tier or 1) - 1) % #list) + 1]
            local copy = pick:Clone()

            Paint.paint(copy, tier or 1)
            return copy
        end
    end
    return nil
end

local function speciesSlot(zone, species)
    local lib = workspace:FindFirstChild("AnimalLibrary")
    local folder = lib and lib:FindFirstChild("Zone" .. zone)
    if not (folder and species) then return nil end
    local list = folder:GetChildren()
    table.sort(list, function(a, b) return a.Name < b.Name end)
    for i, m in ipairs(list) do
        if m.Name == species then return i end
    end
    return nil
end

local function grantAnimal(plr, zone, tier, size, opts)
    if plr:GetAttribute("ProfileCommitBusy") then return nil end
    opts = opts or {}
    tier = math.clamp(math.floor(tonumber(tier) or 1), 1, #Cfg.TIERS)
    size = math.clamp(math.floor(tonumber(size) or 1), 1, #Cfg.SIZES)
    if not opts.restoring and not petInventoryOf(plr) then return nil end
    if not opts.restoring then
        local inv = petInventoryOf(plr)
        if inv and #inv >= (Cfg.MAX_PETS or 300) then
            if not SpecialEggs.model(opts.species) and _G.PetIndex and _G.PetIndex.discover then
                pcall(_G.PetIndex.discover, plr, zone,
                    speciesSlot(zone, opts.species) or animalIndex(size, tier))
            end
            local luck = opts.luck or (Mutations.byId(opts.mutation) and Mutations.luckOf(opts.mutation)) or nil
            local price = Sell.price(zone, tier, size, luck)
            local P = _G.Profile
            if P then P.set(plr, "Coins", (P.value(plr, "wallet", "Coins") or 0) + price) end
            deny(plr, ("Backpack full (%d pets) - new pet sold for %s"):format(#inv, Cfg.fmtMoney(price)))
            return false
        end
    end
    local bag = plr:FindFirstChildOfClass("Backpack")
    if not bag then return nil end
    local m = animalTemplate(zone, tier, size, opts.species)
    if not m then return nil end
    local mutation = Mutations.byId(opts.mutation)
    if mutation then
        Mutations.apply(m, mutation.id)
        opts.luck = opts.luck or Mutations.luckOf(mutation.id)
    end

    m:ScaleTo(m:GetScale() * ((Cfg.ANIMAL_SCALE and Cfg.ANIMAL_SCALE[size]) or 1))
    local ownPen = penOf(plr)
    local r = ownPen and rects[ownPen]
    if r then
        local _, box = m:GetBoundingBox()
        local longest = math.max(box.X, box.Z)
        local room = math.min(r.maxX - r.minX, r.maxZ - r.minZ) * (Cfg.ANIMAL_PEN_FILL or 0.8)
        if longest > room and longest > 0.01 then
            m:ScaleTo(m:GetScale() * (room / longest))
        end
    end

    local _, heldBox = m:GetBoundingBox()
    local reach = (Cfg.ANIMAL_HOLD and Cfg.ANIMAL_HOLD[size]) or 3
    local heldLong = math.max(heldBox.X, heldBox.Y, heldBox.Z)
    if heldLong > reach then
        m:ScaleTo(m:GetScale() * (reach / heldLong))
    end

    if not opts.restoring and not SpecialEggs.model(opts.species) and _G.PetIndex and _G.PetIndex.discover then
        pcall(_G.PetIndex.discover, plr, zone,
            speciesSlot(zone, opts.species) or animalIndex(size or 1, tier or 1))
    end

    local handle = m:FindFirstChild("Handle")
        or m:FindFirstChild(tostring(m:GetAttribute("RootPart")))
        or m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
    if not handle then m:Destroy() return nil end
    local pivotOffset = handle.CFrame:ToObjectSpace(m:GetPivot())
    local boxCF, box = m:GetBoundingBox()
    local centre = m:GetPivot():PointToObjectSpace(boxCF.Position)
    local held = CFrame.new(0, -box.Y * 0.3, -box.Z * 0.25) * CFrame.new(-centre)

    local tool = Instance.new("Tool")
    tool.Name = ("%s %s %s"):format(
        (SpecialEggs.model(opts.species) and opts.species) or Cfg.NAMES[zone] or ("Zone" .. zone), Cfg.TIERS[tier].name, Cfg.SIZES[size].name)
    tool.RequiresHandle = true
    tool.CanBeDropped = false
    tool.Grip = (held * pivotOffset:Inverse()):Inverse()
    tool:SetAttribute("AnimalZone", zone)
    tool:SetAttribute("AnimalTier", tier)
    tool:SetAttribute("AnimalSize", size)
    tool:SetAttribute("Species", m:GetAttribute("Species") or tool.Name)
    local specialId = SpecialEggs.find(opts.species)
    if specialId then tool:SetAttribute("SpecialEgg", specialId) end
    if opts.luck then tool:SetAttribute("Luck", opts.luck) end
    if mutation then
        tool.Name = mutation.name .. " " .. tool.Name
        tool:SetAttribute("Mutation", mutation.id)
    end

    for _, p in ipairs(m:GetDescendants()) do
        if p:IsA("BasePart") then
            p.Anchored = false
            p.CanCollide = false
            p.Massless = true
        end
    end
    handle.Name = "Handle"

    handle:SetAttribute("RestOffset", CFrame.new())
    handle:SetAttribute("PivotOffset", pivotOffset)
    handle.Parent = tool
    for _, p in ipairs(m:GetChildren()) do
        if p:IsA("BasePart") then
            p:SetAttribute("RestOffset", handle.CFrame:ToObjectSpace(p.CFrame))
            local w = Instance.new("WeldConstraint")
            w.Part0 = handle
            w.Part1 = p
            w.Parent = handle
            p.Parent = tool
        end
    end
    m:Destroy()

    local key = opts.key or newKey()
    local gender, kg = traitsOf({ gender = opts.gender, kg = opts.kg }, size, key)
    tool:SetAttribute("SaveKey", key)
    stampTraits(tool, gender, kg)
    bag = plr:FindFirstChildOfClass("Backpack")
    if not bag then
        tool:Destroy()
        return nil
    end
    if not opts.restoring then
        local inv = petInventoryOf(plr)
        if inv then
            inv[#inv + 1] = { key = key, zone = zone, tier = tier, size = size,
                species = tool:GetAttribute("Species"), luck = opts.luck, gender = gender, kg = kg,
                mutation = mutation and mutation.id or nil }
        end
    end

    tool.Parent = bag
    return tool
end

local function heldAnimal(plr)
    local ch = plr.Character
    if not ch then return nil end
    for _, t in ipairs(ch:GetChildren()) do
        if t:IsA("Tool") and t:GetAttribute("AnimalZone") then return t end
    end
    return nil
end

local function animalsIn(pen)
    local n = 0
    for _, a in ipairs(animals:GetChildren()) do
        if a:GetAttribute("Pen") == pen.Name then n = n + 1 end
    end
    return n
end

local pushPets

local function placeAnimal(plr, pos, forcedTool)
    if plr:GetAttribute("ProfileCommitBusy") then return nil end
    if typeof(pos) ~= "Vector3" then return end
    local tool = forcedTool or heldAnimal(plr)
    if not tool then
        deny(plr, "Hold a pet first")
        return
    end
    local heldKey = tool:GetAttribute("SaveKey")
    local owned = false
    for _, e in ipairs(petInventoryOf(plr) or {}) do
        if heldKey and heldKey ~= "" and e.key == heldKey then owned = true break end
    end
    if not owned then
        tool:Destroy()
        deny(plr, "This pet is no longer yours")
        return
    end
    local pen = penAt(pos)
    if not pen then
        deny(plr, "You can only place pets in your own pen")
        return
    end
    if pen:GetAttribute("OwnerUserId") ~= plr.UserId then
        deny(plr, "This isn't your plot")
        return
    end
    local cap = animalCap(pen)
    if animalsIn(pen) >= cap then
        deny(plr, ("Pen limit is %d pets"):format(cap))
        return
    end

    local zone = tool:GetAttribute("AnimalZone") or 1
    local tier = tool:GetAttribute("AnimalTier") or 1
    local size = tool:GetAttribute("AnimalSize") or 1
    local species = tool:GetAttribute("Species")
    local luck = tool:GetAttribute("Luck")
    local mutation = tool:GetAttribute("Mutation")
    local gender, kg = traitsOf({ gender = tool:GetAttribute("Gender"), kg = tool:GetAttribute("WeightKg") },
        size, tool:GetAttribute("SaveKey"))

    local m = animalTemplate(zone, tier, size, species)
    if not m then return end
    m.Name = tool.Name

    local scale = (Cfg.ANIMAL_SCALE and Cfg.ANIMAL_SCALE[size]) or 1
    m:ScaleTo(m:GetScale() * scale)

    local r = rects[pen]

    if r then
        local _, box = m:GetBoundingBox()
        local longest = math.max(box.X, box.Z)
        local room = math.min(r.maxX - r.minX, r.maxZ - r.minZ) * (Cfg.ANIMAL_PEN_FILL or 0.8)
        if longest > room and longest > 0.01 then
            m:ScaleTo(m:GetScale() * (room / longest))
        end
    end

    local ground = r and r.floorY or pos.Y
    m:PivotTo(CFrame.new(pos.X, ground, pos.Z))
    Mutations.apply(m, mutation)

    m:SetAttribute("OwnerUserId", plr.UserId)
    m:SetAttribute("Pen", pen.Name)
    m:SetAttribute("AnimalZone", zone)
    m:SetAttribute("AnimalTier", tier)
    m:SetAttribute("AnimalSize", size)
    m:SetAttribute("GroundY", ground)

    m:SetAttribute("Seed", math.random(1, 2 ^ 30))
    m:SetAttribute("SpawnAt", workspace:GetServerTimeNow())

    m:SetAttribute("Income", Cfg.petIncome(zone, size, tier, luck))
    if luck then m:SetAttribute("Luck", luck) end
    m:SetAttribute("Species", m:GetAttribute("Species") or m.Name)
    m:SetAttribute("Rarity", (Cfg.TIERS[tier] and Cfg.TIERS[tier].name) or "Common")

    m.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
    local key = rememberAnimal(plr, pen, pos, zone, tier, size, m:GetAttribute("Species"), luck, gender, kg, mutation)
    m:SetAttribute("SaveKey", key or "")
    stampTraits(m, gender, kg)
    m.Parent = animals
    pcall(function() m:AddPersistentPlayer(plr) end)
    forgetByKey(petInventoryOf(plr), tool:GetAttribute("SaveKey"))
    tool:Destroy()
    if pushPets then pushPets(plr) end
    return true
end

local PAYOUT_EVERY = Cfg.PET_PAYOUT_EVERY or 1.0

local owed = {}
Players.PlayerRemoving:Connect(function(plr) owed[plr] = nil end)
task.spawn(function()
    while true do
        task.wait(PAYOUT_EVERY)
        local Profile = _G.Profile
        if Profile then
            local sum = {}
            for _, a in ipairs(animals:GetChildren()) do
                local id = a:GetAttribute("OwnerUserId")
                local inc = tonumber(a:GetAttribute("Income")) or 0
                if id and id ~= 0 and inc > 0 then
                    sum[id] = (sum[id] or 0) + inc
                end
            end
            for _, plr in ipairs(Players:GetPlayers()) do
                local gain = sum[plr.UserId] and sum[plr.UserId] * PAYOUT_EVERY
                if gain then

                    local mult = math.max(1, tonumber(plr:GetAttribute("MoneyMult")) or 1)
                        * math.max(1, tonumber(plr:GetAttribute("IndexBonus")) or 1)
                        * (_G.GlobalBoost and _G.GlobalBoost.value("money") or 1)
                        * FriendBoost.Multiplier(plr)
                    gain = gain * mult
                    for _, pet in ipairs(animals:GetChildren()) do
                        if pet:GetAttribute("OwnerUserId") == plr.UserId then
                            local effective = (tonumber(pet:GetAttribute("Income")) or 0) * mult
                            if pet:GetAttribute("EffectiveIncome") ~= effective then
                                pet:SetAttribute("EffectiveIncome", effective)
                            end
                        end
                    end
                    owed[plr] = (owed[plr] or 0) + gain
                    local whole = math.floor(owed[plr])
                    if whole >= 1 then
                        owed[plr] -= whole
                        local have = Profile.value(plr, "wallet", "Coins") or 0
                        Profile.set(plr, "Coins", have + whole)
                    end
                end
            end
        end
    end
end)

pushPets = function(plr)
    if not plr.Parent then return end
    local pen = penOf(plr)
    if not pen then return end
    local level = math.clamp(tonumber(pen:GetAttribute("PlotLevel")) or 1, 1, PLOT_MAX_LEVEL)
    remote:FireClient(plr, "pets", {
        count = animalsIn(pen), cap = animalCap(pen),
        level = level, maxLevel = PLOT_MAX_LEVEL,
        price = (level < PLOT_MAX_LEVEL) and upgradePrice(level) or 0,
    })
end

local function petToolsOf(plr)
    local out = {}
    for _, holder in ipairs({ plr:FindFirstChildOfClass("Backpack"), plr.Character }) do
        if holder then
            for _, t in ipairs(holder:GetChildren()) do
                if t:IsA("Tool") and t:GetAttribute("AnimalZone") then table.insert(out, t) end
            end
        end
    end
    return out
end

local function syncPetTools(plr)
    if plr:GetAttribute("ProfileCommitBusy") then return nil end
    local inv = petInventoryOf(plr)
    if not inv or not plr.Parent then return 0 end
    local have = {}
    for _, t in ipairs(petToolsOf(plr)) do
        local k = t:GetAttribute("SaveKey")
        if not k or k == "" then
            k = newKey()
            t:SetAttribute("SaveKey", k)
            local size = t:GetAttribute("AnimalSize") or 1
            local gender, kg = traitsOf({ gender = t:GetAttribute("Gender"), kg = t:GetAttribute("WeightKg") }, size, k)
            stampTraits(t, gender, kg)
            inv[#inv + 1] = { key = k, zone = t:GetAttribute("AnimalZone") or 1,
                tier = t:GetAttribute("AnimalTier") or 1, size = size,
                species = t:GetAttribute("Species"), gender = gender, kg = kg }
        end
        have[k] = true
    end
    local made = 0
    for _, e in ipairs(inv) do
        e.key = e.key or newKey()
        local gender, kg = traitsOf(e, e.size or 1, e.key)
        if not have[e.key] then
            if grantAnimal(plr, e.zone or 1, e.tier or 1, e.size or 1,
                { key = e.key, restoring = true, species = e.species, luck = e.luck, gender = gender, kg = kg,
                    mutation = e.mutation }) then
                made += 1
            end
        end
    end
    return made
end

local heldTools = Instance.new("Folder")
heldTools.Name = "HeldPetTools"
heldTools.Parent = game:GetService("ServerStorage")

local function stashPetTools(plr)
    if not plr.Parent then return end
    local box = heldTools:FindFirstChild(tostring(plr.UserId)) or Instance.new("Folder")
    box.Name = tostring(plr.UserId)
    box.Parent = heldTools
    for _, t in ipairs(petToolsOf(plr)) do t.Parent = box end
end

local function unstashPetTools(plr)
    local box = heldTools:FindFirstChild(tostring(plr.UserId))
    if not box then return end
    local bag = plr:FindFirstChildOfClass("Backpack") or plr:WaitForChild("Backpack", 10)
    if bag and plr.Parent then
        for _, t in ipairs(box:GetChildren()) do t.Parent = bag end
    end
    box:Destroy()
end

Players.PlayerRemoving:Connect(function(plr)
    local box = heldTools:FindFirstChild(tostring(plr.UserId))
    if box then box:Destroy() end
end)

local function unequipPet(plr, model)
    if plr:GetAttribute("ProfileCommitBusy") then return nil end
    if not (typeof(model) == "Instance" and model.Parent == animals
        and model:GetAttribute("OwnerUserId") == plr.UserId) then
        return false
    end
    local inv = petInventoryOf(plr)
    if inv and #inv >= (Cfg.MAX_PETS or 300) then
        deny(plr, "Backpack full - sell some pets first")
        return false
    end
    local zone = model:GetAttribute("AnimalZone") or 1
    local tier = model:GetAttribute("AnimalTier") or 1
    local size = model:GetAttribute("AnimalSize") or 1
    local species, luck = model:GetAttribute("Species"), model:GetAttribute("Luck")
    local gender, kg = model:GetAttribute("Gender"), model:GetAttribute("WeightKg")
    local mutation = model:GetAttribute("Mutation")
    local tool = grantAnimal(plr, zone, tier, size, { species = species, luck = luck, gender = gender, kg = kg, mutation = mutation })
    if not tool then
        deny(plr, "Could not pick up this pet")
        return false
    end
    local list = animalListOf(plr)
    if list and not forgetByKey(list, model:GetAttribute("SaveKey")) then

        for i = #list, 1, -1 do
            local e = list[i]
            if e.zone == zone and e.tier == tier and e.size == size then
                table.remove(list, i)
                break
            end
        end
    end
    model:Destroy()
    return true
end

local function freeSpot(pen)
    local r = rects[pen]
    if not r then return nil end
    local rng = Random.new()
    return Vector3.new(rng:NextNumber(r.minX + 3, r.maxX - 3), r.floorY + 0.5,
        rng:NextNumber(r.minZ + 3, r.maxZ - 3))
end

local function equipBest(plr)
    if plr:GetAttribute("ProfileCommitBusy") then return nil end
    local pen = penOf(plr)
    if not pen then return end
    local cap = animalCap(pen)
    local all = {}
    for _, m in ipairs(animals:GetChildren()) do
        if m:GetAttribute("OwnerUserId") == plr.UserId then
            table.insert(all, { model = m, income = tonumber(m:GetAttribute("Income")) or 0 })
        end
    end
    for _, t in ipairs(petToolsOf(plr)) do
        table.insert(all, { tool = t, income = Cfg.petIncome(t:GetAttribute("AnimalZone") or 1,
            t:GetAttribute("AnimalSize") or 1, t:GetAttribute("AnimalTier") or 1, t:GetAttribute("Luck")) })
    end
    if #all == 0 then
        deny(plr, "You have no pets yet")
        return
    end
    table.sort(all, function(a, b)
        if a.income ~= b.income then return a.income > b.income end
        return a.model ~= nil and b.model == nil
    end)
    local keep = {}
    for i = 1, math.min(cap, #all) do keep[all[i]] = true end

    for _, e in ipairs(all) do
        if e.model and not keep[e] then unequipPet(plr, e.model) end
    end
    for _, e in ipairs(all) do
        if e.tool and keep[e] and e.tool.Parent then
            local spot = freeSpot(pen)
            if spot then placeAnimal(plr, spot, e.tool) end
        end
    end
    pushPets(plr)
end

local function upgradePlot(plr)
    if _G.PlotUpgrade and _G.PlotUpgrade.buy then
        _G.PlotUpgrade.buy(plr, "PEN")
        return
    end
    deny(plr, "Upgrades are loading. Try again.")
end

local lastPetAction = {}
local function petBusy(plr)
    local now = os.clock()
    if (lastPetAction[plr] or 0) + 0.4 > now then return true end
    lastPetAction[plr] = now
    return false
end
Players.PlayerRemoving:Connect(function(plr) lastPetAction[plr] = nil end)

local lastPlace = {}
local lastMisc = {}
Players.PlayerRemoving:Connect(function(plr)
    lastPlace[plr] = nil
    lastMisc[plr] = nil
end)
local function miscBusy(plr, kind, gap)
    local now = os.clock()
    local t = lastMisc[plr]
    if not t then
        t = {}
        lastMisc[plr] = t
    end
    if (t[kind] or 0) + gap > now then return true end
    t[kind] = now
    return false
end
local function placeBusy(plr)
    local now = os.clock()
    if (lastPlace[plr] or 0) + 0.2 > now then return true end
    lastPlace[plr] = now
    return false
end

remote.OnServerEvent:Connect(function(plr, action, arg)
    if plr:GetAttribute("TradeSaving") or plr:GetAttribute("ProfileCommitBusy") then return end
    if action == "placeAnimal" then
        if not placeBusy(plr) then placeAnimal(plr, arg) end
    elseif action == "petsState" then
        if not miscBusy(plr, "pets", 0.25) then pushPets(plr) end
    elseif action == "unequipPet" then
        if not petBusy(plr) and unequipPet(plr, arg) then pushPets(plr) end
    elseif action == "equipBest" then
        if not petBusy(plr) then equipBest(plr) end
    elseif action == "upgradePlot" then
        if not petBusy(plr) then upgradePlot(plr) end
    end
end)

Players.PlayerRemoving:Connect(function(plr)
    for _, model in ipairs(animals:GetChildren()) do
        if model:GetAttribute("OwnerUserId") == plr.UserId then model:Destroy() end
    end
end)

local function restoreAnimals(plr)
    if plr:GetAttribute("ProfileCommitBusy") then return nil end
    local list = animalListOf(plr)
    if not list or #list == 0 then return 0 end
    local pen = penOf(plr)
    if not pen then return 0 end
    local cx, cz, hx, hz = penFrame(pen)
    if not cx then return 0 end
    local r = rects[pen]
    local built = 0

    for _, e in ipairs(list) do
        local zone, tier, size = e.zone or 1, e.tier or 1, e.size or 1
        local m = animalTemplate(zone, tier, size, e.species)
        if m then
            m.Name = ("%s %s %s"):format(
                (SpecialEggs.model(e.species) and e.species) or Cfg.NAMES[zone] or ("Zone" .. zone),
                Cfg.TIERS[tier] and Cfg.TIERS[tier].name or "Common",
                Cfg.SIZES[size] and Cfg.SIZES[size].name or "Normal")
            m:ScaleTo(m:GetScale() * ((Cfg.ANIMAL_SCALE and Cfg.ANIMAL_SCALE[size]) or 1))
            if r then
                local _, box = m:GetBoundingBox()
                local longest = math.max(box.X, box.Z)
                local room = math.min(r.maxX - r.minX, r.maxZ - r.minZ) * (Cfg.ANIMAL_PEN_FILL or 0.8)
                if longest > room and longest > 0.01 then
                    m:ScaleTo(m:GetScale() * (room / longest))
                end
            end
            local x = cx + (e.u or 0) * hx
            local z = cz + (e.v or 0) * hz
            local ground = r and r.floorY or 0
            m:PivotTo(CFrame.new(x, ground, z))
            local mutation = Mutations.byId(e.mutation)
            if mutation then
                Mutations.apply(m, mutation.id)
                m.Name = mutation.name .. " " .. m.Name
            end
            m:SetAttribute("OwnerUserId", plr.UserId)
            m:SetAttribute("Pen", pen.Name)
            m:SetAttribute("AnimalZone", zone)
            m:SetAttribute("AnimalTier", tier)
            m:SetAttribute("AnimalSize", size)
            m:SetAttribute("GroundY", ground)
            m:SetAttribute("Seed", math.random(1, 2 ^ 30))
            m:SetAttribute("SpawnAt", workspace:GetServerTimeNow())
            m:SetAttribute("Income", Cfg.petIncome(zone, size, tier, e.luck))
            if e.luck then m:SetAttribute("Luck", e.luck) end
            m:SetAttribute("Species", e.species or m:GetAttribute("Species") or m.Name)
            m:SetAttribute("Rarity", (Cfg.TIERS[tier] and Cfg.TIERS[tier].name) or "Common")
            e.key = e.key or newKey()
            m:SetAttribute("SaveKey", e.key)
            stampTraits(m, traitsOf(e, size, e.key))
            m.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
            m.Parent = animals
            pcall(function() m:AddPersistentPlayer(plr) end)
            built += 1
        end
    end
    return built
end

local function restoreWhenReady(plr)
    while plr.Parent and not (_G.Profile and _G.Profile.get(plr) and penOf(plr)) do
        task.wait(0.2)
    end
    if not plr.Parent then return end

    local prof = _G.Profile and _G.Profile.get(plr)
    if not prof then return end
    local myPen = penOf(plr)
    if myPen then
        myPen:SetAttribute("PlotLevel", math.clamp(tonumber(prof and prof.PlotLevel) or 1, 1, PLOT_MAX_LEVEL))
    end
    repeat until waitIdle(plr, 35) or not plr.Parent
    if not plr.Parent then return end
    restoreAnimals(plr)

    syncPetTools(plr)
    plr.CharacterRemoving:Connect(function() stashPetTools(plr) end)
    plr.CharacterAdded:Connect(function()
        unstashPetTools(plr)
        task.wait(1)
        waitIdle(plr, 35)
        syncPetTools(plr)
    end)
end

Players.PlayerAdded:Connect(function(plr) task.spawn(restoreWhenReady, plr) end)
for _, plr in ipairs(Players:GetPlayers()) do task.spawn(restoreWhenReady, plr) end

local function speciesEntries(plr, species)
    local out = {}
    if type(species) ~= "string" then return out end
    for _, e in ipairs(petInventoryOf(plr) or {}) do
        if e.species == species then out[#out + 1] = { e = e, bag = true } end
    end
    for _, e in ipairs(animalListOf(plr) or {}) do
        if e.species == species then out[#out + 1] = { e = e, bag = false } end
    end
    return out
end

local function hasSpecies(plr, species)
    return #speciesEntries(plr, species) > 0
end

local function takeSpecies(plr, species)
    if plr:GetAttribute("ProfileCommitBusy") or plr:GetAttribute("TradeSaving") then return false end
    local pick, pickScore
    for _, c in ipairs(speciesEntries(plr, species)) do
        local e = c.e
        local score = Sell.price(e.zone or 1, e.tier or 1, e.size or 1, e.luck) * (e.mutation and 1000 or 1)
        if not pickScore or score < pickScore then pick, pickScore = c, score end
    end
    if not pick then return false end
    local key = pick.e.key
    if pick.bag then
        for _, t in ipairs(petToolsOf(plr)) do
            if key and t:GetAttribute("SaveKey") == key then t:Destroy() break end
        end
        local inv = petInventoryOf(plr)
        for i = #inv, 1, -1 do
            if inv[i] == pick.e then table.remove(inv, i) break end
        end
    else
        for _, m in ipairs(animals:GetChildren()) do
            if key and m:GetAttribute("SaveKey") == key and m:GetAttribute("OwnerUserId") == plr.UserId then m:Destroy() break end
        end
        local list = animalListOf(plr)
        for i = #list, 1, -1 do
            if list[i] == pick.e then table.remove(list, i) break end
        end
        if pushPets then pushPets(plr) end
    end
    return true
end

_G.Animals = {
    discover = function(plr, d)
        if type(d) == "table" and SpecialEggs.model(d.species) then return end
        local zone = type(d) == "table" and tonumber(d.zone)
        if not (zone and _G.PetIndex and _G.PetIndex.discover) then return end
        pcall(_G.PetIndex.discover, plr, zone,
            speciesSlot(zone, d.species) or animalIndex(tonumber(d.size) or 1, tonumber(d.tier) or 1))
    end,
    grant = grantAnimal,
    hasSpecies = hasSpecies,
    takeSpecies = takeSpecies,
}

_G.Nest = {
    pushPets = function(plr) if pushPets then pushPets(plr) end end,
}
