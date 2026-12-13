--==================================================
-- ISAÍAS HUB PRIV v2 (ELERIUM) - Optimizado y corregido
-- UI: Elerium v2 | Créditos: Isaías
-- PARTE 1/5  (pega las 5 partes en orden, una debajo de otra)
--==================================================

local env = (getgenv and getgenv()) or _G
if env.IsaiasHubDestroy then pcall(env.IsaiasHubDestroy) end -- evita cargas duplicadas

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local VU = game:GetService("VirtualUser")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local StarterGui = game:GetService("StarterGui")
local player = Players.LocalPlayer

-- === JUEGO ===
local MUSCLE_LEGENDS_PLACE_ID = 3623096087

if game.PlaceId ~= MUSCLE_LEGENDS_PLACE_ID then
    return warn("[Hub] Solo funciona en Muscle Legends.")
end

-- === ESTADO ===
local State = {
    Alive = true,
    AutoRepFarm = false, RepMode = "normal",
    AutoSell = { Enabled = false, SelectedPets = {}, KeepOnePerType = false },
    AutoEvo = { Enabled = false, SelectedPets = {}, KeepOneBase = false },
    AutoFarmBoss = false,
    BossSelection = { Boss1 = true, Boss2 = true, Boss3 = true, Boss4 = true, Boss5 = true, RainbowBoss = true },
    AutoFarmingNormal = false, AutoFarmingRebirth = false, FastRebirth = false,
    AutoKill = false, AutoWhitelistFriends = true,
    AutoKillWhitelist = {}, -- por UserId
    FastPunch = false, SpamPack = false, SpamPackType = "dano", ShowHealth = false,
    RebirthBoost = true, BoostTerms = {}, AntiLag = false,
    ShowOwnHP = true, ShowBossHP = false,
    KillTarget = nil, KillTargetEnabled = false,
    AutoSpinWheel = false, AntiAFK = true,
    Noclip = false, InfJump = false,
    AutoChristmasBoss = false, AutoChristmasSpots = false,
    AutoEquipWeight = false, ReequipWeightAfterRebirth = true,
    WalkSpeed = nil, JumpPower = nil, LowGraphics = false,
}

local Connections = {}
local function Track(c) table.insert(Connections, c); return c end

-- === CARGAR ELERIUM ===
local library
for _, url in ipairs({
    "https://raw.githubusercontent.com/memejames/elerium-v2-ui-library/main/Library",
    "https://raw.githubusercontent.com/memejames/elerium-v2-ui-library/refs/heads/main/Library",
}) do
    local ok, lib = pcall(function() return loadstring(game:HttpGet(url, true))() end)
    if ok and lib then library = lib; break end
end
if not library then
    return warn("[Hub] No se pudo cargar Elerium.")
end

local function Notify(titulo, texto)
    pcall(function()
        StarterGui:SetCore("SendNotification", { Title = titulo, Text = texto, Duration = 4 })
    end)
end

-- === UTILIDADES (con caché) ===
local cache = { hrp = nil, hum = nil }

local function GetCharacter() return player.Character end

local function GetHRP()
    local c = player.Character
    if not c then return nil end
    local h = cache.hrp
    if h and h.Parent == c then return h end
    h = c:FindFirstChild("HumanoidRootPart")
    cache.hrp = h
    return h
end

local function GetHum()
    local c = player.Character
    if not c then return nil end
    local h = cache.hum
    if h and h.Parent == c then return h end
    h = c:FindFirstChildOfClass("Humanoid")
    cache.hum = h
    return h
end

-- Aplica velocidad/salto guardados (se reaplica al reaparecer)
local function ApplyMovement()
    local h = GetHum()
    if not h then return end
    if State.WalkSpeed then h.WalkSpeed = State.WalkSpeed end
    if State.JumpPower then h.UseJumpPower = true; h.JumpPower = State.JumpPower end
end

Track(player.CharacterAdded:Connect(function(char)
    char:WaitForChild("Humanoid", 5)
    task.wait(0.2)
    ApplyMovement()
end))

-- Sufijos de K hasta Dc (decillón)
local SUFFIX = {
    K = 1e3, M = 1e6, B = 1e9, T = 1e12,
    QA = 1e15, QI = 1e18, SX = 1e21, SP = 1e24,
    OC = 1e27, NO = 1e30, DC = 1e33,
}
local NUM_STEPS = {
    { 1e33, "Dc" }, { 1e30, "No" }, { 1e27, "Oc" }, { 1e24, "Sp" },
    { 1e21, "Sx" }, { 1e18, "Qi" }, { 1e15, "Qa" }, { 1e12, "T" },
    { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" },
}

local function ToNum(v)
    if type(v) == "number" then return v end
    if type(v) ~= "string" then return tonumber(v) or 0 end
    local clean = v:gsub(",", "")
    local n = tonumber(clean)
    if n then return n end
    local num, suf = clean:match("^([%d%.]+)%s*(%a+)$")
    local mult = suf and SUFFIX[suf:upper()]
    if num and mult then return (tonumber(num) or 0) * mult end
    return 0
end

-- 1500 -> "1.5K" | 2.3e12 -> "2.3T" | 4e33 -> "4Dc"
local function FormatNum(n)
    if type(n) ~= "number" or n ~= n then return "0" end
    if n == math.huge then return "inf" end
    local neg = n < 0
    if neg then n = -n end
    local sign = neg and "-" or ""
    if n < 1000 then return sign .. tostring(math.floor(n + 0.5)) end
    for _, step in ipairs(NUM_STEPS) do
        if n >= step[1] then
            local v = n / step[1]
            local s = string.format(v >= 100 and "%.0f" or (v >= 10 and "%.1f" or "%.2f"), v)
            if s:find("%.") then
                s = s:gsub("0+$", "")
                s = s:gsub("%.$", "")
            end
            return sign .. s .. step[2]
        end
    end
    return sign .. tostring(math.floor(n))
end

local function GetStats() -- devuelve fuerza, rebirths
    local ls = player:FindFirstChild("leaderstats")
    if not ls then return 0, 0 end
    local s, r = ls:FindFirstChild("Strength"), ls:FindFirstChild("Rebirths")
    return s and ToNum(s.Value) or 0, r and ToNum(r.Value) or 0
end
local function GetRequiredStrength(reb) return math.floor(5000 + 2500 * reb) end

-- Remotes en caché
local RemoteCache = {}
local function FindRemote(key, folders, names)
    local r = RemoteCache[key]
    if r and r.Parent then return r end
    for _, fname in ipairs(folders) do
        local f = RS:FindFirstChild(fname)
        if f then
            for _, n in ipairs(names) do
                local o = f:FindFirstChild(n)
                if o and (o:IsA("RemoteEvent") or o:IsA("RemoteFunction")) then
                    RemoteCache[key] = o
                    return o
                end
            end
        end
    end
    return nil
end

local function GetMuscleEvent()
    local e = RemoteCache.muscle
    if e and e.Parent then return e end
    e = player:FindFirstChild("muscleEvent")
    RemoteCache.muscle = e
    return e
end

local function FirePunch()
    local ev = GetMuscleEvent()
    if ev then pcall(function() ev:FireServer("punch", "leftHand"); ev:FireServer("punch", "rightHand") end) end
end

local function FireRep(n)
    local ev = GetMuscleEvent()
    if not ev then return end
    pcall(function() for _ = 1, n or 1 do ev:FireServer("rep") end end)
end

local function CallRemote(remote, action, arg)
    return pcall(function()
        if remote:IsA("RemoteFunction") then remote:InvokeServer(action, arg)
        else remote:FireServer(action, arg) end
    end)
end

local function EquipWeightOnce()
    local bp = player:FindFirstChild("Backpack")
    local char = player.Character
    if not bp or not char then return end
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") and string.find(string.lower(t.Name), "weight", 1, true) then
            t.Parent = char
        end
    end
end

-- Convierte "a, b, c" en un set { ["a"]=true, ... } (minúsculas)
local function ParseNames(text)
    local set = {}
    for name in string.gmatch(text or "", "[^,]+") do
        local clean = string.lower((name:gsub("^%s+", ""):gsub("%s+$", "")))
        if clean ~= "" then set[clean] = true end
    end
    return set
end

-- === RENDIMIENTO (ping / FPS) ===
local Perf = { Ping = nil, Fps = 0, Lag = false }
local pingItem
local function ReadPing()
    if not pingItem then
        pcall(function() pingItem = Stats.Network.ServerStatsItem["Data Ping"] end)
    end
    if pingItem then
        local ok, v = pcall(pingItem.GetValue, pingItem)
        if ok and type(v) == "number" then return v end
    end
    return nil
end

local frames = 0
Track(RunService.Heartbeat:Connect(function() frames = frames + 1 end))

-- >>> FIN PARTE 1 (sigue la Parte 2) <<<
-- >>> PARTE 2/5 <<<

-- === AUTO REP ===
local REP_MODES = {
    normal = { batch = 55,  delay = 0.05 },
    fast   = { batch = 100, delay = 0.05 },
    ultra  = { batch = 100, delay = 0.01 },
}

local repThread = nil
local function StopAutoRep()
    State.AutoRepFarm = false
    Perf.Lag = false
    if repThread then
        pcall(task.cancel, repThread)
        repThread = nil
    end
end

local function StartAutoRep()
    if repThread then pcall(task.cancel, repThread); repThread = nil end
    State.AutoRepFarm = true
    repThread = task.spawn(function()
        local nextPing, lag = 0, false
        while State.Alive and State.AutoRepFarm do
            local now = os.clock()
            if now >= nextPing then
                nextPing = now + 0.5
                local p = ReadPing() or 0
                if p > 500 then lag = true elseif p <= 250 then lag = false end
                Perf.Lag = lag
            end
            if lag then
                task.wait(0.2)
            else
                local m = REP_MODES[State.RepMode] or REP_MODES.normal
                FireRep(m.batch)
                task.wait(m.delay)
            end
        end
    end)
end

-- === PETS ===
local function GetAllPets()
    local out = {}
    local f = player:FindFirstChild("petsFolder")
    if not f then return out end
    for _, s in ipairs(f:GetChildren()) do
        if not string.find(string.lower(s.Name), "aura", 1, true) then
            if s:IsA("Folder") then
                for _, p in ipairs(s:GetChildren()) do out[#out + 1] = p end
            else
                out[#out + 1] = s
            end
        end
    end
    return out
end

local function GetEquippedSet()
    local set = {}
    local eq = player:FindFirstChild("equippedPets")
    if not eq then return set end
    for _, h in ipairs(eq:GetChildren()) do
        set[h] = true
        for _, d in ipairs(h:GetDescendants()) do
            if d:IsA("ObjectValue") and d.Value then set[d.Value] = true end
        end
    end
    return set
end

local SELL_NAMES = { "sellPetEvent", "sellPetRemote", "sellPet", "sellPetsEvent", "sellPetFunction" }
local EVO_NAMES = { "evolvePetEvent", "evolvePetRemote", "evoPetEvent", "evoPetRemote", "petEvolutionEvent" }
local EQUIP_NAMES = { "equipPetEvent", "equipPetRemote", "equipPet", "EquipPet", "equipPetsEvent", "EquipPetEvent" }

local function GetSellRemote() return FindRemote("sell", { "rEvents" }, SELL_NAMES) end
local function GetEvoRemote() return FindRemote("evo", { "rEvents" }, EVO_NAMES) end
local function GetEquipRemote() return FindRemote("equip", { "rEvents", "Remotes" }, EQUIP_NAMES) end

local function StartAutoSell()
    if State.AutoSell.Enabled then return end
    State.AutoSell.Enabled = true
    task.spawn(function()
        local remote = GetSellRemote()
        if not remote then
            State.AutoSell.Enabled = false
            return Notify("Auto Sell", "Remote de venta no encontrado.")
        end
        while State.Alive and State.AutoSell.Enabled do
            local selected = State.AutoSell.SelectedPets
            if next(selected) then
                local equipped = GetEquippedSet()
                local groups = {}
                for _, p in ipairs(GetAllPets()) do
                    if selected[string.lower(p.Name)] and not equipped[p] then
                        local g = groups[p.Name]
                        if not g then g = {}; groups[p.Name] = g end
                        g[#g + 1] = p
                    end
                end
                for _, list in pairs(groups) do
                    local limit = State.AutoSell.KeepOnePerType and (#list - 1) or #list
                    for i = 1, math.max(0, limit) do
                        if not State.AutoSell.Enabled then break end
                        if list[i] and list[i].Parent then CallRemote(remote, "sellPet", list[i]) end
                        task.wait(0.03)
                    end
                end
            end
            task.wait(0.5)
        end
    end)
end

local function StartAutoEvo()
    if State.AutoEvo.Enabled then return end
    State.AutoEvo.Enabled = true
    task.spawn(function()
        local remote = GetEvoRemote()
        if not remote then
            State.AutoEvo.Enabled = false
            return Notify("Auto Evo", "Remote de evolución no encontrado.")
        end
        while State.Alive and State.AutoEvo.Enabled do
            local selected = State.AutoEvo.SelectedPets
            if next(selected) then
                local groups = {}
                for _, p in ipairs(GetAllPets()) do
                    if selected[string.lower(p.Name)] then
                        local g = groups[p.Name]
                        if not g then g = {}; groups[p.Name] = g end
                        g[#g + 1] = p
                    end
                end
                for _, list in pairs(groups) do
                    local keep = State.AutoEvo.KeepOneBase and 1 or 0
                    for i = 1, #list - keep do
                        if not State.AutoEvo.Enabled then break end
                        if list[i] and list[i].Parent then CallRemote(remote, "evolvePet", list[i]) end
                        task.wait(0.08)
                    end
                end
            end
            task.wait(0.6)
        end
    end)
end

-- Equipa hasta "count" mascotas por nombre
local function EquipPetsByName(names, count)
    local folder = player:FindFirstChild("petsFolder")
    local eq = GetEquipRemote()
    if not folder or not eq then return end
    local equipped = GetEquippedSet()
    local n = 0
    local function try(pet)
        if not equipped[pet] then CallRemote(eq, "equipPet", pet) end
        n = n + 1
        return n >= count
    end
    for _, want in ipairs(names) do
        for _, sub in ipairs(folder:GetChildren()) do
            if sub:IsA("Folder") then
                for _, pet in ipairs(sub:GetChildren()) do
                    if pet.Name == want and try(pet) then return end
                end
            elseif sub.Name == want and try(sub) then
                return
            end
        end
    end
end

-- === CHAOS PACK ===
local CHAOS_HEALTH = { "Mighty Monster" }
local CHAOS_DAMAGE = { "Wild Wizard" }

local function EquipChaosPack(tipo)
    if tipo == "vida" then EquipPetsByName(CHAOS_HEALTH, 12)
    elseif tipo == "dano" then EquipPetsByName(CHAOS_DAMAGE, 12) end
end

-- === PET/AURA 2x RENACIMIENTOS ===
local boostWarned = false

local function EquipOwned(matchFn, count)
    local folder = player:FindFirstChild("petsFolder")
    local eq = GetEquipRemote()
    if not folder or not eq then return 0 end
    local equipped = GetEquippedSet()
    local n, targets = 0, {}
    local function visit(item)
        if n < count and matchFn(string.lower(item.Name), item) then
            if not equipped[item] then CallRemote(eq, "equipPet", item) end
            n = n + 1
            targets[#targets + 1] = item
        end
    end
    for _, sub in ipairs(folder:GetChildren()) do
        visit(sub)
        if sub:IsA("Folder") then
            for _, it in ipairs(sub:GetChildren()) do visit(it) end
        end
    end
    return n, targets
end

local function AnyEquipped(list)
    local set = GetEquippedSet()
    for _, p in ipairs(list) do
        if set[p] then return true end
    end
    return false
end

local function IsRebirthItem(name, item)
    if string.find(name, "rebirth", 1, true) or string.find(name, "renac", 1, true) then return true end
    local pf = item and item:FindFirstChild("perksFolder")
    if pf then
        for _, c in ipairs(pf:GetChildren()) do
            if string.find(string.lower(c.Name), "rebirth", 1, true) then return true end
        end
    end
    return false
end

local auraWarned = false
local function EquipRebirthAura()
    local folder = player:FindFirstChild("powerUpsFolder")
    local ev = player:FindFirstChild("equipPowerUpEvent")
    if not folder or not ev then return false end
    local current = player:FindFirstChild("equippedPowerUp")
    local function try(aura)
        if not IsRebirthItem(string.lower(aura.Name), aura) then return false end
        if current and current.Value == aura then return true end
        pcall(function() ev:FireServer("equipPowerUp", aura) end)
        task.wait(0.3)
        if current and current.Value ~= aura and not auraWarned then
            auraWarned = true
            Notify("Rebirth", "Encontré un aura de renacimientos pero el juego no la equipó (formato del remote sin confirmar).")
        end
        return true
    end
    for _, child in ipairs(folder:GetChildren()) do
        if child:IsA("Folder") then
            for _, aura in ipairs(child:GetChildren()) do
                if try(aura) then return true end
            end
        elseif try(child) then
            return true
        end
    end
    return false
end

local function EquipRebirthBoost()
    local found = 0
    for _ = 1, 3 do
        local n, targets = EquipOwned(IsRebirthItem, 12)
        found = n
        if n == 0 or AnyEquipped(targets) then break end
        task.wait(0.25)
        if AnyEquipped(targets) then break end
    end
    local auraOk = false
    pcall(function() auraOk = EquipRebirthAura() end)
    if found == 0 and not auraOk and not boostWarned then
        boostWarned = true
        Notify("Rebirth", "No se encontró ningún pet/aura de renacimientos en tu inventario.")
    end
    return found
end

-- >>> FIN PARTE 2 (sigue la Parte 3) <<<
-- >>> PARTE 3/5 <<<

-- === FAST PUNCH / SPAM PACK ===
local fastPunchRunning = false
local function StartFastPunch()
    if fastPunchRunning then return end
    fastPunchRunning = true
    task.spawn(function()
        while State.Alive and State.FastPunch do
            if (Perf.Ping or 0) <= 500 then
                local ev = GetMuscleEvent()
                if ev then
                    pcall(function()
                        for _ = 1, 6 do
                            ev:FireServer("punch", "leftHand")
                            ev:FireServer("punch", "rightHand")
                        end
                    end)
                end
                local char, hum = player.Character, GetHum()
                if char and hum and hum.Health > 0 then
                    local punch = char:FindFirstChild("Punch")
                    if not punch then
                        local bp = player:FindFirstChild("Backpack")
                        punch = bp and bp:FindFirstChild("Punch")
                        if punch then pcall(function() hum:EquipTool(punch) end) end
                    end
                    if punch and punch.Parent == char then pcall(function() punch:Activate() end) end
                end
            end
            task.wait(0.03)
        end
        fastPunchRunning = false
    end)
end

local spamPackRunning = false
local function StartSpamPack()
    if spamPackRunning then return end
    spamPackRunning = true
    task.spawn(function()
        while State.Alive and State.SpamPack do
            pcall(EquipChaosPack, State.SpamPackType or "dano")
            task.wait(2)
        end
        spamPackRunning = false
    end)
end

-- === POSICIONES / TAGS ===
local function PosOf(inst)
    if not inst then return nil end
    if inst:IsA("BasePart") then return inst.Position end
    if inst:IsA("Attachment") then return inst.WorldPosition end
    if inst:IsA("Model") then
        local ok, cf = pcall(function() return inst:GetPivot() end)
                if ok and cf then return cf.Position end
        local pp = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
        return pp and pp.Position or nil
    end
    return nil
end

local function GetBossList()
    local list, seen = {}, {}
    local function add(c)
        if not seen[c] and State.BossSelection[c.Name] then
            seen[c] = true
            table.insert(list, c)
        end
    end
    local ev = Workspace:FindFirstChild("Events")
    local arena = ev and ev:FindFirstChild("BossArena")
    if arena then
        for _, c in ipairs(arena:GetChildren()) do
            if c:IsA("Model") then add(c) end
        end
    end
    for _, c in ipairs(CollectionService:GetTagged("BossEventBoss")) do add(c) end
    return list
end

local function GetBossHealth(boss)
    local s = boss:FindFirstChild("stats")
    local hp = s and s:FindFirstChild("Health")
    if hp and hp:IsA("ValueBase") and type(hp.Value) == "number" then return hp.Value end
    local hum = boss:FindFirstChildOfClass("Humanoid")
    if hum then return hum.Health end
end

local function MakeHitbox(boss)
    if not boss then return nil end
    local e = boss:FindFirstChild("Hitbox")
    if e and e:IsA("BasePart") then return e end
    local base = boss:FindFirstChild("BossDamageHitbox", true) or boss:FindFirstChild("HumanoidRootPart", true) or boss.PrimaryPart or boss:FindFirstChildWhichIsA("BasePart")
    if not base then return nil end
    local hb = Instance.new("Part")
    hb.Name = "Hitbox"; hb.Size = Vector3.new(12,12,12); hb.Transparency = 1; hb.CanCollide = false; hb.CanTouch = true
    hb.Massless = true; hb.Anchored = false; hb.CFrame = base.CFrame
    local w = Instance.new("WeldConstraint"); w.Part0 = base; w.Part1 = hb; w.Parent = hb
    hb.Parent = boss
    return hb
end

-- === ATAQUE / BOSSES ===
local function AttackTarget(target, hitbox)
    local char = GetCharacter()
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then return end
    local bp = player:FindFirstChild("Backpack")
    local punch = char:FindFirstChild("Punch") or (bp and bp:FindFirstChild("Punch"))
    if punch and punch.Parent == bp then hum:EquipTool(punch) end
    local head = target:FindFirstChild("Head", true)
    local pos = head and head.Position or (hitbox.Position + Vector3.new(0, hitbox.Size.Y * 0.35, 0))
    hrp.CFrame = CFrame.lookAt(pos + Vector3.new(0, 8, 0), pos)
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    local lh, rh = char:FindFirstChild("LeftHand"), char:FindFirstChild("RightHand")
    if lh and rh then
        pcall(function()
            firetouchinterest(hitbox, rh, 0); firetouchinterest(hitbox, rh, 1)
            firetouchinterest(hitbox, lh, 0); firetouchinterest(hitbox, lh, 1)
        end)
    end
    FirePunch()
    if punch and punch.Parent == char then pcall(function() punch:Activate() end) end
end

local ChestSeen = setmetatable({}, { __mode = "k" })

local function FindChest()
    for _, c in ipairs(CollectionService:GetTagged("BossEventChest")) do
        if c:IsDescendantOf(Workspace) and not ChestSeen[c] then
            local p = c:FindFirstChild("bossChestPrompt", true)
            local part = p and p.Parent or c:FindFirstChildWhichIsA("BasePart", true)
            if part and part:IsA("BasePart") then return c, p, part end
        end
    end
end

local function ClaimChest(boss, prompt, part)
    ChestSeen[boss] = true
    task.wait(0.3)
    local hrp = GetHRP()
    if hrp and part.Parent then
        pcall(function()
            hrp.CFrame = CFrame.lookAt(part.Position + Vector3.new(0,3,4), part.Position)
            hrp.AssemblyLinearVelocity = Vector3.zero
        end)
    end
    task.wait(0.2)
    for _ = 1, 6 do
        if not State.AutoFarmBoss or not boss.Parent then break end
        local ok = false
        if prompt and prompt.Parent and type(fireproximityprompt) == "function" then ok = pcall(fireproximityprompt, prompt) end
        if not ok then
            pcall(function()
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                task.wait(0.1)
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
            end)
        end
        task.wait(0.5)
    end
end

local function StartBossFarm()
    if State.AutoFarmBoss then return end
    State.AutoFarmBoss = true
    task.spawn(function()
        while State.Alive and State.AutoFarmBoss do
            pcall(function()
                local chest, prompt, part = FindChest()
                if chest and part then ClaimChest(chest, prompt, part); return end
                local hrp = GetHRP()
                local best, bestD = nil, math.huge
                for _, b in ipairs(GetBossList()) do
                    local hp = GetBossHealth(b)
                    if hp == nil or hp > 0 then
                        local base = b:FindFirstChild("BossDamageHitbox", true) or b.PrimaryPart or b:FindFirstChildWhichIsA("BasePart", true)
                        local d = (hrp and base) and (hrp.Position - base.Position).Magnitude or 0
                        if d < bestD then best = b; bestD = d end
                    end
                end
                if not best then return end
                local hb = best:FindFirstChild("BossDamageHitbox", true)
                if not (hb and hb:IsA("BasePart")) then hb = MakeHitbox(best) end
                if hb then AttackTarget(best, hb) end
            end)
            task.wait(0.02)
        end
    end)
end

-- === REBIRTH ===
local REBIRTH_PACK_PETS = {"Swift Samurai","Omega Overlord","Mythic Boss Pet","Legendary Boss Pet","Rainbow Boss Pet","Zeus Spark","Epic Boss Pet"}

local function DoRebirthLoop(flagKey, usePacks, fast)
    task.spawn(function()
        while State.Alive and State[flagKey] do
            if usePacks then pcall(function() EquipPetsByName(REBIRTH_PACK_PETS, 12) end) end
            if State.RebirthBoost then pcall(EquipRebirthBoost) end
            task.wait(fast and 0.1 or 0.5)
            local need = GetRequiredStrength(select(2, GetStats()))
            while GetStats() < need and State[flagKey] do
                FireRep(fast and 100 or 31)
                task.wait(fast and 0.01 or 0.05)
            end
            if not State[flagKey] then break end
            local _, before = GetStats()
            local rEvents = RS:FindFirstChild("rEvents")
            local rr = rEvents and rEvents:FindFirstChild("rebirthRemote")
            if not rr then break end
            local attempts = 0
            repeat
                pcall(function() rr:InvokeServer("rebirthRequest") end)
                task.wait(fast and 0.1 or 0.3)
                attempts = attempts + 1
            until select(2, GetStats()) > before or not State[flagKey] or attempts > 20
            if State.ReequipWeightAfterRebirth then
                task.wait(0.5)
                pcall(EquipWeightOnce)
            end
            task.wait(fast and 0.3 or 1)
        end
    end)
end

-- === CONTADOR DE RENAS ===
local RebirthCounter = { Start = nil, Last = nil, Reb = nil, First = nil }
local function UpdateRebirthCounter()
    local _, reb = GetStats()
    if RebirthCounter.Reb == nil then
        RebirthCounter.Reb = reb
        RebirthCounter.First = reb
        RebirthCounter.Start = tick()
        RebirthCounter.Last = tick()
    elseif reb > RebirthCounter.Reb then
        RebirthCounter.Reb = reb
        RebirthCounter.Last = tick()
    end
end

-- >>> FIN PARTE 3 (sigue la Parte 4) <<<
-- >>> PARTE 4/5 <<<

-- === JUGADORES / KILL ===
local function IsWhitelisted(plr)
    if State.AutoWhitelistFriends and player:IsFriendsWith(plr.UserId) then return true end
    return State.AutoKillWhitelist[plr.UserId] == true
end

local killThread = nil
local function StartAutoKill()
    if killThread then return end
    killThread = task.spawn(function()
        while State.Alive and (State.AutoKill or State.KillTargetEnabled) do
            pcall(function()
                local char = GetCharacter()
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if not hrp then return end

                if State.KillTargetEnabled and State.KillTarget then
                    local targetPlr = Players:FindFirstChild(State.KillTarget)
                    if targetPlr and targetPlr.Character and targetPlr ~= player then
                        local thrp = targetPlr.Character:FindFirstChild("HumanoidRootPart")
                        local hum = targetPlr.Character:FindFirstChildOfClass("Humanoid")
                        if thrp and hum and hum.Health > 0 then
                            hrp.CFrame = thrp.CFrame * CFrame.new(0, 0, 2)
                            task.wait(0.05)
                            if hum.Health > 0 then
                                FirePunch()
                                local punch = char:FindFirstChild("Punch") or (player:FindFirstChild("Backpack") and player.Backpack:FindFirstChild("Punch"))
                                if punch and punch.Parent == char then pcall(function() punch:Activate() end) end
                            end
                            return
                        end
                    end
                end

                if State.AutoKill then
                    for _, plr in ipairs(Players:GetPlayers()) do
                        if plr ~= player and not IsWhitelisted(plr) and plr.Character then
                            local thrp = plr.Character:FindFirstChild("HumanoidRootPart")
                            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                            if thrp and hum and hum.Health > 0 then
                                hrp.CFrame = thrp.CFrame * CFrame.new(0, 0, 2)
                                task.wait(0.05)
                                if hum.Health > 0 then
                                    FirePunch()
                                    local punch = char:FindFirstChild("Punch") or (player:FindFirstChild("Backpack") and player.Backpack:FindFirstChild("Punch"))
                                    if punch and punch.Parent == char then pcall(function() punch:Activate() end) end
                                end
                                break
                            end
                        end
                    end
                end
            end)
            task.wait(0.1)
        end
        killThread = nil
    end)
end

-- === EVENTO DE NAVIDAD (SIN LÓGICA CONFIRMADA) ===
local xmasCache, xmasLast = {}, -100

local function IsInAnyCharacter(obj)
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character and obj:IsDescendantOf(p.Character) then return true end
    end
    return false
end

local function FindChristmasObjects()
    local now = os.clock()
    if now - xmasLast >= 10 then
        xmasLast = now
        xmasCache = {}
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("Model") or obj:IsA("BasePart") then
                local n = string.lower(obj.Name)
                if (string.find(n, "christmas", 1, true) or string.find(n, "gift", 1, true)
                    or string.find(n, "navidad", 1, true) or string.find(n, "santa", 1, true))
                    and not IsInAnyCharacter(obj) then
                    xmasCache[#xmasCache + 1] = obj
                end
            end
        end
    end
    return xmasCache
end

local christmasThread = nil
local function StartChristmas()
    if christmasThread then return end
    christmasThread = task.spawn(function()
        while State.Alive and (State.AutoChristmasBoss or State.AutoChristmasSpots) do
            pcall(function()
                local hrp = GetHRP()
                if not hrp then return end
                local bestPos, bestD = nil, math.huge
                for _, obj in ipairs(FindChristmasObjects()) do
                    if obj.Parent then
                        local pos = PosOf(obj)
                        if pos then
                            local d = (hrp.Position - pos).Magnitude
                            if d < bestD then bestPos, bestD = pos, d end
                        end
                    end
                end
                if bestPos then
                    hrp.CFrame = CFrame.new(bestPos + Vector3.new(0, 5, 0))
                    hrp.AssemblyLinearVelocity = Vector3.zero
                end
            end)
            task.wait(1)
        end
        christmasThread = nil
    end)
end

-- === BARRAS DE VIDA (CORREGIDAS: K ... Dc) ===
-- Error original: string.format("%d") revienta con vidas enormes.
-- Ahora usa FormatNum, se actualiza 10 veces/seg y se recrea al reaparecer.
local healthGui = Instance.new("ScreenGui")
healthGui.Name = "IsaiasHealthBars"
healthGui.ResetOnSpawn = false
healthGui.Parent = player:WaitForChild("PlayerGui")

local HP = { bars = {}, boss = {}, acc = 0 }

local function HPDestroy(tbl, key)
    local d = tbl[key]
    if d and d.gui then pcall(function() d.gui:Destroy() end) end
    tbl[key] = nil
end

local function HPClear(tbl)
    for k in pairs(tbl) do HPDestroy(tbl, k) end
end

local function HPMake(adornee, width, offsetY)
    local gui = Instance.new("BillboardGui")
    gui.Name = "HPBar"
    gui.Adornee = adornee
    gui.AlwaysOnTop = true
    gui.Size = UDim2.fromOffset(width or 150, 18)
    gui.StudsOffset = Vector3.new(0, offsetY or 2.6, 0)
    gui.MaxDistance = 500
    gui.Parent = healthGui

    local bg = Instance.new("Frame")
    bg.Size = UDim2.fromScale(1, 1)
    bg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    bg.BorderSizePixel = 0
    bg.Parent = gui

    local fill = Instance.new("Frame")
    fill.Size = UDim2.fromScale(1, 1)
    fill.BackgroundColor3 = Color3.fromRGB(0, 200, 0)
    fill.BorderSizePixel = 0
    fill.Parent = bg

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextStrokeTransparency = 0.4
    label.TextSize = 11
    label.Font = Enum.Font.GothamBold
    label.Text = ""
    label.Parent = bg

    return { gui = gui, fill = fill, label = label, max = 0 }
end

-- Lee vida actual y máxima: primero stats.Health (como los bosses), si no, Humanoid
local function ReadHP(model)
    local stats = model:FindFirstChild("stats")
    local hv = stats and stats:FindFirstChild("Health")
    if hv and hv:IsA("ValueBase") and type(hv.Value) == "number" then
        local mv = stats:FindFirstChild("MaxHealth")
        return hv.Value, (mv and type(mv.Value) == "number") and mv.Value or nil
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum then return hum.Health, hum.MaxHealth end
end

local function HPSet(d, name, cur, max)
    cur = cur or 0
    if max and (max ~= max or max == math.huge) then max = nil end
    d.max = max or math.max(d.max or 0, cur)
    local ratio = d.max > 0 and math.clamp(cur / d.max, 0, 1) or 0
    d.fill.Size = UDim2.fromScale(ratio, 1)
    d.fill.BackgroundColor3 = Color3.fromRGB(255 * (1 - ratio), 200 * ratio, 0)
    d.label.Text = string.format("%s  %s / %s", name, FormatNum(cur), FormatNum(d.max))
    d.gui.Enabled = cur > 0
end

local function HPSync()
    -- Jugadores
    local live = {}
    if State.ShowHealth then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= player or State.ShowOwnHP then
                local char = plr.Character
                local head = char and char:FindFirstChild("Head")
                if head then
                    live[plr] = true
                    local d = HP.bars[plr]
                    if not d or not d.gui.Parent or d.gui.Adornee ~= head then
                        HPDestroy(HP.bars, plr)
                        d = HPMake(head, 150, 2.6)
                        HP.bars[plr] = d
                    end
                    local cur, max = ReadHP(char)
                    HPSet(d, plr.Name, cur, max)
                end
            end
        end
    end
    for plr in pairs(HP.bars) do
        if not live[plr] then HPDestroy(HP.bars, plr) end
    end

    -- Bosses
    local liveB = {}
    if State.ShowBossHP then
        for _, b in ipairs(GetBossList()) do
            local base = b:FindFirstChild("BossDamageHitbox", true) or b.PrimaryPart or b:FindFirstChildWhichIsA("BasePart", true)
            if base then
                liveB[b] = true
                local d = HP.boss[b]
                if not d or not d.gui.Parent or d.gui.Adornee ~= base then
                    HPDestroy(HP.boss, b)
                    d = HPMake(base, 210, 8)
                    HP.boss[b] = d
                end
                local cur, max = ReadHP(b)
                HPSet(d, b.Name, cur, max)
            end
        end
    end
    for b in pairs(HP.boss) do
        if not liveB[b] then HPDestroy(HP.boss, b) end
    end
end

Track(RunService.Heartbeat:Connect(function(dt)
    HP.acc = HP.acc + dt
    if HP.acc < 0.1 then return end
    HP.acc = 0
    if State.ShowHealth or State.ShowBossHP or next(HP.bars) or next(HP.boss) then
        pcall(HPSync)
    end
end))

-- === FUNCIONES EXTRA (antes faltaban) ===
local function FindPlayerByName(text)
    text = string.lower(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return nil end
    for _, p in ipairs(Players:GetPlayers()) do
        if string.lower(p.Name) == text or string.lower(p.DisplayName) == text then return p end
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if string.find(string.lower(p.Name), text, 1, true) or string.find(string.lower(p.DisplayName), text, 1, true) then
            return p
        end
    end
end

local function WhitelistPlayer(text, add)
    local plr = FindPlayerByName(text)
    if not plr or plr == player then return Notify("Whitelist", "Jugador no encontrado.") end
    State.AutoKillWhitelist[plr.UserId] = add and true or nil
    Notify("Whitelist", plr.Name .. (add and " agregado." or " quitado."))
end

local function StopBossFarm() State.AutoFarmBoss = false end

local function RebirthReport()
    local _, reb = GetStats()
    local C = RebirthCounter
    if not C.Start then return Notify("Renas", "Aún sin datos.") end
    local gained = reb - (C.First or reb)
    local hours = math.max((tick() - C.Start) / 3600, 1 / 3600)
    Notify("Renas", string.format("Total: %s | Ganadas: %s | %s/hora | Ping: %s ms | FPS: %d",
        FormatNum(reb), FormatNum(gained), FormatNum(gained / hours), tostring(math.floor(Perf.Ping or 0)), Perf.Fps))
end

-- === ANTI LAG ===
local antiLagThread = nil
local function StartAntiLag()
    if antiLagThread then return end
    antiLagThread = task.spawn(function()
        while State.Alive and State.AntiLag do
            pcall(function()
                for _, obj in ipairs(Workspace:GetDescendants()) do
                    if obj:IsA("ParticleEmitter") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
                        obj.Enabled = false
                    elseif obj:IsA("BasePart") and obj.Material == Enum.Material.Neon and obj.Transparency < 1 then
                        obj.Material = Enum.Material.SmoothPlastic
                    end
                end
                for _, light in ipairs(Lighting:GetChildren()) do
                    if light:IsA("BlurEffect") or light:IsA("BloomEffect") or light:IsA("SunRaysEffect") then
                        light.Enabled = false
                    end
                end
            end)
            task.wait(5)
        end
        antiLagThread = nil
    end)
end

-- === TELEPORT A PORTALES ===
local PORTAL = { Saved = nil }
local function SavePortalPos()
    local hrp = GetHRP()
    if hrp then
                PORTAL.Saved = hrp.CFrame
        Notify("Portal", "Posición guardada.")
    end
end
local function TeleportToPortal()
    local hrp = GetHRP()
    if hrp and PORTAL.Saved then
        hrp.CFrame = PORTAL.Saved
        hrp.AssemblyLinearVelocity = Vector3.zero
        Notify("Portal", "Teletransportado.")
    else
        Notify("Portal", "Primero guarda una posición.")
    end
end

-- === GIMNASIO CERO ===
local GYM = { Saved = nil }
local function SaveGymPos()
    local hrp = GetHRP()
    if hrp then
        GYM.Saved = hrp.CFrame
        Notify("Gimnasio", "Posición guardada.")
    end
end
local function TeleportToGym()
    local hrp = GetHRP()
    if hrp and GYM.Saved then
        hrp.CFrame = GYM.Saved
        hrp.AssemblyLinearVelocity = Vector3.zero
        Notify("Gimnasio", "Teletransportado al gimnasio cero.")
    else
        Notify("Gimnasio", "Primero guarda una posición.")
    end
end

-- === OPTIMIZAR RENDIMIENTO ===
local PERF = { Original = {} }
local function OptimizeGraphics()
    if State.LowGraphics then return end
    State.LowGraphics = true
    pcall(function()
        for _, v in ipairs(Lighting:GetDescendants()) do
            if v:IsA("PostEffect") then
                PERF.Original[v] = v.Enabled
                v.Enabled = false
            end
        end
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    end)
    Notify("Rendimiento", "Gráficos bajados al mínimo.")
end
local function RestoreGraphics()
    if not State.LowGraphics then return end
    State.LowGraphics = false
    pcall(function()
        for v, enabled in pairs(PERF.Original) do
            if v and v.Parent then v.Enabled = enabled end
        end
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level21
    end)
    Notify("Rendimiento", "Gráficos restaurados.")
end

-- >>> FIN PARTE 4 (sigue la Parte 5) <<<
-- >>> PARTE 5/5 <<<

-- === UI (pestañas) ===
local Window
local okW, errW = pcall(function()
    Window = library:CreateWindow({
        Title = "ISAÍAS HUB PRIV v2",
        Subtitle = "Créditos: Isaías | Elerium v2",
        Icon = "skull",
        Size = UDim2.fromOffset(620, 480),
    })
end)
if not okW then warn("[Hub] CreateWindow falló: " .. tostring(errW)) end

local function SafeCall(fn, ...)
    local ok, res = pcall(fn, ...)
    if not ok then warn("[Hub UI] " .. tostring(res)) end
    return ok and res or nil
end

if Window then
    -- Pestaña: FARM & REPS
    local tabFarm = SafeCall(function() return Window:Tab({ Title = "Farm & Reps", Icon = "dumbbell" }) end)
    if tabFarm then
        SafeCall(function() tabFarm:Dropdown({
            Title = "Velocidad de Reps",
            Values = { "Normal", "Fast", "Ultra" },
            Value = "Normal",
            Callback = function(o)
                State.RepMode = (o == "Fast" and "fast") or (o == "Ultra" and "ultra") or "normal"
            end,
        }) end)
        SafeCall(function() tabFarm:Toggle({
            Title = "Auto Rep Farm",
            Value = false,
            Callback = function(e) if e then StartAutoRep() else StopAutoRep() end end,
        }) end)
        SafeCall(function() tabFarm:Toggle({
            Title = "Auto Equipar Pesa",
            Value = false,
            Callback = function(e)
                State.AutoEquipWeight = e
                if e then
                    task.spawn(function()
                        while State.Alive and State.AutoEquipWeight do
                            pcall(EquipWeightOnce)
                            task.wait(1)
                        end
                    end)
                end
            end,
        }) end)
    end

    -- Pestaña: REBIRTHS
    local tabReb = SafeCall(function() return Window:Tab({ Title = "Rebirths", Icon = "refresh-cw" }) end)
    if tabReb then
        SafeCall(function() tabReb:Toggle({
            Title = "Auto Rebirth Normal",
            Value = false,
            Callback = function(e) State.AutoFarmingNormal = e; if e then DoRebirthLoop("AutoFarmingNormal", false, false) end end,
        }) end)
        SafeCall(function() tabReb:Toggle({
            Title = "Auto Rebirth Packs",
            Value = false,
            Callback = function(e) State.AutoFarmingRebirth = e; if e then DoRebirthLoop("AutoFarmingRebirth", true, false) end end,
        }) end)
        SafeCall(function() tabReb:Toggle({
            Title = "⚡ Fast Rebirth",
            Value = false,
            Callback = function(e) State.FastRebirth = e; if e then DoRebirthLoop("FastRebirth", true, true) end end,
        }) end)
        SafeCall(function() tabReb:Toggle({
            Title = "Reequipar pesa al renacer",
            Value = true,
            Callback = function(e) State.ReequipWeightAfterRebirth = e end,
        }) end)
        SafeCall(function() tabReb:Toggle({
            Title = "Pet/Aura 2x renacimientos",
            Value = true,
            Callback = function(e) State.RebirthBoost = e end,
        }) end)
    end

    -- Pestaña: PETS
    local tabPets = SafeCall(function() return Window:Tab({ Title = "Pets", Icon = "paw-print" }) end)
    if tabPets then
        SafeCall(function() tabPets:Input({
            Title = "Mascotas a vender (separadas por coma)",
            Value = "",
            Callback = function(txt) State.AutoSell.SelectedPets = ParseNames(txt) end,
        }) end)
        SafeCall(function() tabPets:Toggle({
            Title = "Mantener 1 por tipo",
            Value = false,
            Callback = function(e) State.AutoSell.KeepOnePerType = e end,
        }) end)
        SafeCall(function() tabPets:Toggle({
            Title = "AUTO SELL",
            Value = false,
            Callback = function(e) if e then StartAutoSell() else State.AutoSell.Enabled = false end end,
        }) end)
        SafeCall(function() tabPets:Input({
            Title = "Mascotas a evolucionar (separadas por coma)",
            Value = "",
            Callback = function(txt) State.AutoEvo.SelectedPets = ParseNames(txt) end,
        }) end)
        SafeCall(function() tabPets:Toggle({
            Title = "AUTO EVO",
            Value = false,
            Callback = function(e) if e then StartAutoEvo() else State.AutoEvo.Enabled = false end end,
        }) end)
    end

    -- Pestaña: CHAOS PACK
    local tabChaos = SafeCall(function() return Window:Tab({ Title = "Pack del Caos", Icon = "flame" }) end)
    if tabChaos then
        SafeCall(function() tabChaos:Toggle({
            Title = "Equipar Pack Vida (Mighty Monster)",
            Value = false,
            Callback = function(e)
                if e then
                    State.SpamPackType = "vida"; State.SpamPack = true; StartSpamPack()
                elseif State.SpamPackType == "vida" then
                    State.SpamPack = false
                end
            end,
        }) end)
        SafeCall(function() tabChaos:Toggle({
            Title = "Equipar Pack Daño (Wild Wizard)",
            Value = false,
            Callback = function(e)
                if e then
                    State.SpamPackType = "dano"; State.SpamPack = true; StartSpamPack()
                elseif State.SpamPackType == "dano" then
                    State.SpamPack = false
                end
            end,
        }) end)
        SafeCall(function() tabChaos:Button({
            Title = "Equipar Vida una vez",
            Callback = function() pcall(function() EquipChaosPack("vida") end) end,
        }) end)
        SafeCall(function() tabChaos:Button({
            Title = "Equipar Daño una vez",
            Callback = function() pcall(function() EquipChaosPack("dano") end) end,
        }) end)
    end

    -- Pestaña: KILLS & BRAWL
    local tabKills = SafeCall(function() return Window:Tab({ Title = "Kills & Brawl", Icon = "skull" }) end)
    if tabKills then
        SafeCall(function() tabKills:Toggle({
            Title = "Auto Kill Jugadores",
            Value = false,
            Callback = function(e) State.AutoKill = e; if e then StartAutoKill() end end,
        }) end)
        SafeCall(function() tabKills:Toggle({
            Title = "Whitelist automática (amigos)",
            Value = true,
            Callback = function(e) State.AutoWhitelistFriends = e end,
        }) end)
        SafeCall(function() tabKills:Input({
            Title = "Nombre del objetivo (Target Kill)",
            Value = "",
            Callback = function(txt) State.KillTarget = (txt ~= "" and txt) or nil end,
        }) end)
        SafeCall(function() tabKills:Toggle({
            Title = "🎯 Target Kill",
            Value = false,
            Callback = function(e) State.KillTargetEnabled = e; if e then StartAutoKill() end end,
        }) end)
        SafeCall(function() tabKills:Toggle({
            Title = "Fast Punch",
            Value = false,
            Callback = function(e) State.FastPunch = e; if e then StartFastPunch() end end,
        }) end)
        -- NUEVO: whitelist por nombre
        SafeCall(function() tabKills:Input({
            Title = "Agregar a whitelist (nombre)",
            Value = "",
            Callback = function(txt) if txt ~= "" then WhitelistPlayer(txt, true) end end,
        }) end)
        SafeCall(function() tabKills:Input({
            Title = "Quitar de whitelist (nombre)",
            Value = "",
            Callback = function(txt) if txt ~= "" then WhitelistPlayer(txt, false) end end,
        }) end)
    end

    -- NUEVO - Pestaña: BOSSES
    local tabBoss = SafeCall(function() return Window:Tab({ Title = "Bosses", Icon = "swords" }) end)
    if tabBoss then
        SafeCall(function() tabBoss:Toggle({
            Title = "Auto Farm Bosses",
            Value = false,
            Callback = function(e) if e then StartBossFarm() else StopBossFarm() end end,
        }) end)
        for _, bossName in ipairs({ "Boss1", "Boss2", "Boss3", "Boss4", "Boss5", "RainbowBoss" }) do
            SafeCall(function() tabBoss:Toggle({
                Title = "Atacar " .. bossName,
                Value = true,
                Callback = function(e) State.BossSelection[bossName] = e end,
            }) end)
        end
    end

    -- Pestaña: JUGADOR
    local tabPlayer = SafeCall(function() return Window:Tab({ Title = "Jugador", Icon = "user" }) end)
    if tabPlayer then
        SafeCall(function() tabPlayer:Slider({
            Title = "Velocidad",
            Value = 16, Min = 16, Max = 250,
            Callback = function(v) State.WalkSpeed = v; ApplyMovement() end,
        }) end)
        SafeCall(function() tabPlayer:Slider({
            Title = "Salto",
            Value = 50, Min = 50, Max = 300,
            Callback = function(v) State.JumpPower = v; ApplyMovement() end,
        }) end)
        SafeCall(function() tabPlayer:Toggle({
            Title = "Noclip",
            Value = false,
            Callback = function(e) State.Noclip = e end,
        }) end)
        SafeCall(function() tabPlayer:Toggle({
            Title = "Salto Infinito",
            Value = false,
            Callback = function(e) State.InfJump = e end,
        }) end)
        SafeCall(function() tabPlayer:Toggle({
            Title = "Anti-AFK",
            Value = true,
            Callback = function(e) State.AntiAFK = e end,
        }) end)
        SafeCall(function() tabPlayer:Toggle({
            Title = "Mostrar barras de vida",
            Value = false,
            Callback = function(e)
                State.ShowHealth = e
                if not e then HPClear(HP.bars) end
            end,
        }) end)
        SafeCall(function() tabPlayer:Toggle({
            Title = "Mostrar mi propia vida",
            Value = true,
            Callback = function(e) State.ShowOwnHP = e end,
        }) end)
        SafeCall(function() tabPlayer:Toggle({
            Title = "Mostrar vida de bosses",
            Value = false,
            Callback = function(e)
                State.ShowBossHP = e
                if not e then HPClear(HP.boss) end
            end,
        }) end)
        SafeCall(function() tabPlayer:Toggle({
            Title = "Anti Lag",
            Value = false,
            Callback = function(e) State.AntiLag = e; if e then StartAntiLag() end end,
        }) end)
        SafeCall(function() tabPlayer:Button({
            Title = "Optimizar rendimiento",
            Callback = OptimizeGraphics,
        }) end)
        SafeCall(function() tabPlayer:Button({
            Title = "Restaurar gráficos",
            Callback = RestoreGraphics,
        }) end)
    end

    -- Pestaña: UTILIDADES
    local tabUtil = SafeCall(function() return Window:Tab({ Title = "Utilidades", Icon = "wrench" }) end)
    if tabUtil then
        SafeCall(function() tabUtil:Button({
            Title = "Guardar posición del portal",
            Callback = SavePortalPos,
        }) end)
        SafeCall(function() tabUtil:Button({
            Title = "Ir al portal",
            Callback = TeleportToPortal,
        }) end)
        SafeCall(function() tabUtil:Button({
            Title = "Guardar posición del gimnasio cero",
            Callback = SaveGymPos,
        }) end)
        SafeCall(function() tabUtil:Button({
            Title = "Ir al gimnasio cero",
            Callback = TeleportToGym,
        }) end)
        SafeCall(function() tabUtil:Toggle({
            Title = "Auto Girar Ruleta",
            Value = false,
            Callback = function(e) State.AutoSpinWheel = e end,
        }) end)
        SafeCall(function() tabUtil:Button({
            Title = "Ver contador de renas / ping / FPS",
            Callback = RebirthReport,
        }) end)
    end

    -- Pestaña: EVENTO NAVIDAD
    local tabXmas = SafeCall(function() return Window:Tab({ Title = "Evento Navidad", Icon = "gift" }) end)
    if tabXmas then
        SafeCall(function() tabXmas:Toggle({
            Title = "Auto Christmas Boss (solo teletransporte)",
            Value = false,
            Callback = function(e) State.AutoChristmasBoss = e; if e then StartChristmas() end end,
        }) end)
        SafeCall(function() tabXmas:Toggle({
            Title = "Auto Christmas Spots (solo teletransporte)",
            Value = false,
            Callback = function(e) State.AutoChristmasSpots = e; if e then StartChristmas() end end,
        }) end)
    end
end

-- === CONEXIONES y bucles ===
Track(RunService.Stepped:Connect(function()
    if State.Noclip then
        local char = player.Character
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end
    end
end))

Track(UIS.JumpRequest:Connect(function()
    if State.InfJump then
        local hum = GetHum()
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end))

Track(player.Idled:Connect(function()
    if State.AntiAFK then
        pcall(function() VU:CaptureController(); VU:ClickButton2(Vector2.new()) end)
    end
end))

local lastFpsTime = tick()
local lastFrames = 0
Track(RunService.Heartbeat:Connect(function()
    local now = tick()
    if now - lastFpsTime >= 1 then
        Perf.Fps = frames - lastFrames
        lastFrames = frames
        lastFpsTime = now
        Perf.Ping = ReadPing()
        UpdateRebirthCounter()
    end
end))

task.spawn(function()
    while State.Alive do
        if State.AutoSpinWheel then
            pcall(function()
                local r = RS:FindFirstChild("rEvents")
                local rf = r and r:FindFirstChild("openFortuneWheelRemote")
                if rf then rf:InvokeServer("openFortuneWheel") end
            end)
        end
        task.wait(0.5)
    end
end)

-- === DESTROY ===
env.IsaiasHubDestroy = function()
    State.Alive = false
    for _, c in ipairs(Connections) do
        pcall(function() c:Disconnect() end)
    end
    HPClear(HP.bars)
    HPClear(HP.boss)
    pcall(function() healthGui:Destroy() end)
    pcall(function() if Window and Window.Destroy then Window:Destroy() end end)
    pcall(function() if library and library.Unload then library:Unload() end end)
    env.IsaiasHubDestroy = nil
    Notify("Hub", "Script detenido correctamente.")
end

Track(player.AncestryChanged:Connect(function()
    if not player:IsDescendantOf(game) then
        pcall(env.IsaiasHubDestroy)
    end
end))

Notify("ISAÍAS HUB PRIV v2", "Cargado correctamente. Créditos: Isaías.")
