-- InZoiCoopProbe v2: experiments for the inZOI co-op MVP.
--   Ctrl+F5  export the selected Zoi's attributes to JSON (B2ExportCharacterAttribute)
--   Ctrl+F6  create a clone Zoi from that JSON (B2Character_CreateFromJsonFile)
--   Ctrl+F7  toggle "puppet follow": every 100 ms move the clone 2 m beside the selected Zoi
-- Everything is logged with the [InZoiCoopProbe] tag in UE4SS.log.

local TAG = "[InZoiCoopProbe] "
local function log(s) print(TAG .. tostring(s) .. "\n") end
local function safe(f, ...)
    local ok, r = pcall(f, ...)
    if not ok then log("error: " .. tostring(r)) return nil end
    return r
end

local EXPORT_NAME = "coop_me"

local function getPC()
    local pc = FindFirstOf("B1PlayerController")
    if pc and pc:IsValid() then return pc end
    return nil
end

local function getMyZoi()
    local pc = getPC()
    if not pc then return nil end
    local ch = pc:GetB1Character()
    if ch and ch:IsValid() then return ch end
    return nil
end

local function entityId(ch)
    local id = ch:GetEntityId()
    return id.Value
end

local function getCheat()
    local cm = FindFirstOf("B2CheatManager")
    if cm and cm:IsValid() then return cm end
    local pc = getPC()
    if not pc then return nil end
    local cls = StaticFindObject("/Script/BlueClientCore.B2CheatManager")
    if not cls or not cls:IsValid() then log("B2CheatManager class not found") return nil end
    cm = StaticConstructObject(cls, pc)
    if cm and cm:IsValid() then
        log("constructed B2CheatManager " .. cm:GetFullName())
        return cm
    end
    log("could not construct B2CheatManager")
    return nil
end

local function allZoiIds()
    local set = {}
    local all = FindAllOf("B1Character")
    if all then
        for _, c in ipairs(all) do
            if c:IsValid() then set[entityId(c)] = c end
        end
    end
    return set
end

local function locStr(a)
    local l = a:K2_GetActorLocation()
    return string.format("(%.1f, %.1f, %.1f)", l.X, l.Y, l.Z)
end

-- periodic status (only when the selected Zoi changes, or every 30 s)
local lastSel, ticks = nil, 0
LoopAsync(5000, function()
    ExecuteInGameThread(function()
        safe(function()
            local me = getMyZoi()
            ticks = ticks + 1
            local name = me and me:GetFullName() or "nil"
            if name ~= lastSel or ticks % 6 == 0 then
                lastSel = name
                if me then
                    log("selected Zoi: " .. name .. " entity=" .. tostring(entityId(me)) .. " loc=" .. locStr(me))
                else
                    log("selected Zoi: nil")
                end
            end
        end)
    end)
    return false
end)

RegisterKeyBind(Key.F5, { ModifierKey.CONTROL }, function()
    ExecuteInGameThread(function()
        safe(function()
            local me = getMyZoi(); if not me then log("export: no selected Zoi") return end
            local cm = getCheat(); if not cm then return end
            local id = entityId(me)
            log("export: B2ExportCharacterAttribute('" .. EXPORT_NAME .. "', " .. tostring(id) .. ")")
            cm:B2ExportCharacterAttribute(EXPORT_NAME, id)
            log("export: called (look for the written file)")
        end)
    end)
end)

local cloneId = nil
RegisterKeyBind(Key.F6, { ModifierKey.CONTROL }, function()
    ExecuteInGameThread(function()
        safe(function()
            local cm = getCheat(); if not cm then return end
            local before = allZoiIds()
            log("create: B2Character_CreateFromJsonFile('" .. EXPORT_NAME .. "')")
            cm:B2Character_CreateFromJsonFile(EXPORT_NAME)
            -- the actor may appear a few frames later
            ExecuteWithDelay(3000, function()
                ExecuteInGameThread(function()
                    safe(function()
                        local after = allZoiIds()
                        local n = 0
                        for id, c in pairs(after) do
                            if not before[id] then
                                n = n + 1
                                cloneId = id
                                log("create: NEW Zoi entity=" .. tostring(id) .. " " .. c:GetFullName() .. " loc=" .. locStr(c))
                            end
                        end
                        if n == 0 then log("create: no new B1Character actor found after 3 s") end
                    end)
                end)
            end)
        end)
    end)
end)

local following = false
RegisterKeyBind(Key.F7, { ModifierKey.CONTROL }, function()
    following = not following
    log("follow: " .. tostring(following) .. " cloneId=" .. tostring(cloneId))
end)

local followTicks = 0
LoopAsync(100, function()
    if not following or not cloneId then return false end
    ExecuteInGameThread(function()
        safe(function()
            local me = getMyZoi(); if not me then return end
            local clone = allZoiIds()[cloneId]
            if not clone then log("follow: clone actor gone") following = false return end
            local l = me:K2_GetActorLocation()
            local target = { X = l.X + 200.0, Y = l.Y, Z = l.Z }
            -- measure whether our previous move stuck (did the game move it back?)
            followTicks = followTicks + 1
            if followTicks % 20 == 0 then
                local c = clone:K2_GetActorLocation()
                log(string.format("follow: clone at (%.1f, %.1f, %.1f), target (%.1f, %.1f, %.1f)",
                    c.X, c.Y, c.Z, target.X, target.Y, target.Z))
            end
            clone:K2_SetActorLocation(target, false, {}, true)
            clone:K2_SetActorRotation(me:K2_GetActorRotation(), true)
        end)
    end)
    return false
end)

log("v2 loaded (Ctrl+F5 export, Ctrl+F6 clone, Ctrl+F7 follow)")
