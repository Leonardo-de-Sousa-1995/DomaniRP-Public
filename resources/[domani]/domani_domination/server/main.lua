--- Estado runtime por zona (server-side — fonte da verdade).
---@class ZoneRuntimeState
---@field dominantGang string|nil
---@field dominantLabel string|nil
---@field progress number segundos acumulados
---@field status 'idle'|'dominating'|'contested'|'below_min'|'cooldown'
---@field cooldownUntil number unix timestamp
---@field lastStatus 'idle'|'dominating'|'contested'|'below_min'|'cooldown'
---@field dominationStarted boolean
---@field paidCycleId number|nil evita pagamento duplicado no mesmo ciclo
---@field lastTick number unix timestamp

local ZoneStates = {}
local FarmBonuses = {}
local PayCycleCounter = 0

---@type table<string, table>
local ZoneById = {}

for _, zone in ipairs(Config.Zones) do
    ZoneById[zone.id] = zone
    ZoneStates[zone.id] = {
        dominantGang = nil,
        dominantLabel = nil,
        progress = 0,
        status = 'idle',
        cooldownUntil = 0,
        lastStatus = 'idle',
        dominationStarted = false,
        paidCycleId = nil,
        lastTick = os.time(),
    }
end

local function debugPrint(...)
    if Config.Debug then
        print('[domani_domination]', ...)
    end
end

local function formatMoney(amount)
    amount = math.floor(tonumber(amount) or 0)
    if lib and lib.math and lib.math.groupdigits then
        return lib.math.groupdigits(amount)
    end
    return tostring(amount)
end

local function formatTime(seconds)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))
    local m = math.floor(seconds / 60)
    local s = seconds % 60
    return ('%02d:%02d'):format(m, s)
end

---@param zone table
---@param source number
---@return boolean
local function isPlayerInZone(zone, source)
    local coords = Bridge.getPlayerCoords(source)
    if not coords then return false end
    return #(coords - zone.coords) <= zone.radius
end

--- Jogador elegível: online, vivo, com gangue, dentro da zona.
---@param zone table
---@param source number
---@return boolean
local function isEligibleParticipant(zone, source)
    source = tonumber(source)
    if not source then return false end
    if Bridge.isPlayerDead(source) then return false end
    local gangName = Bridge.getPlayerGang(source)
    if not gangName then return false end
    if not isPlayerInZone(zone, source) then return false end
    return true
end

--- Contagem de membros vivos por gangue dentro da zona.
---@param zone table
---@return table<string, number> counts
---@return table<string, number[]> membersByGang
local function countGangsInZone(zone)
    local counts = {}
    local membersByGang = {}

    for _, playerId in ipairs(GetPlayers()) do
        local src = tonumber(playerId)
        if isEligibleParticipant(zone, src) then
            local gangName, gangLabel = Bridge.getPlayerGang(src)
            if gangName then
                counts[gangName] = (counts[gangName] or 0) + 1
                membersByGang[gangName] = membersByGang[gangName] or {}
                membersByGang[gangName][#membersByGang[gangName] + 1] = src
            end
        end
    end

    return counts, membersByGang
end

--- Resolve maioria; retorna gangue dominante ou nil + motivo.
---@param counts table<string, number>
---@param minMembers number
---@return string|nil dominantGang
---@return 'dominating'|'contested'|'below_min' reason
---@return number topCount
local function resolveMajority(counts, minMembers)
    local topCount = 0
    local leaders = {}

    for gangName, count in pairs(counts) do
        if count > topCount then
            topCount = count
            leaders = { gangName }
        elseif count == topCount and count > 0 then
            leaders[#leaders + 1] = gangName
        end
    end

    if topCount < minMembers then
        return nil, 'below_min', topCount
    end

    if #leaders > 1 then
        return nil, 'contested', topCount
    end

    return leaders[1], 'dominating', topCount
end

---@param zone table
---@param state ZoneRuntimeState
---@param message string
local function broadcastGangs(zone, state, message)
    if not message then return end
    Bridge.notifyGangs(message)
    debugPrint(('[%s] %s'):format(zone.id, message))
end

---@param zone table
---@param state ZoneRuntimeState
---@param gangName string
---@param membersByGang table<string, number[]>
local function payVictoryRewards(zone, state, gangName)
    PayCycleCounter = PayCycleCounter + 1
    local cycleId = PayCycleCounter
    state.paidCycleId = cycleId

    local paidCount = 0
    local reward = math.floor(tonumber(zone.rewardDirtyMoney) or 0)

    for _, playerId in ipairs(GetPlayers()) do
        local src = tonumber(playerId)
        if isEligibleParticipant(zone, src) then
            local playerGang = Bridge.getPlayerGang(src)
            if playerGang == gangName then
                local ok = Bridge.giveDirtyMoney(src, reward)
                if ok then
                    paidCount = paidCount + 1
                    Bridge.notify(
                        src,
                        ('Você recebeu $%s de dinheiro sujo pela vitória em %s.'):format(
                            formatMoney(reward),
                            zone.name
                        ),
                        'success'
                    )
                end
            end
        end
    end

    -- Bônus de farm para toda a facção
    local duration = math.floor(tonumber(zone.farmBonusDuration) or 0)
    local percent = math.floor(tonumber(zone.farmBonusPercent) or 0)
    if duration > 0 and percent > 0 then
        FarmBonuses[gangName] = {
            percent = percent,
            expiresAt = os.time() + duration,
        }
    end

    debugPrint(('[%s] Vitória: %s — %d jogadores pagos'):format(zone.id, gangName, paidCount))
end

---@param zone table
---@param state ZoneRuntimeState
---@param gangName string
---@param membersByGang table<string, number[]>
local function handleVictory(zone, state, gangName, membersByGang)
    local label = Bridge.getGangLabel(gangName)

    broadcastGangs(
        zone,
        state,
        ('A facção %s venceu a dominação de %s.'):format(label, zone.name)
    )

    payVictoryRewards(zone, state, gangName)

    local cooldown = math.floor(tonumber(zone.cooldown) or 0)
    state.cooldownUntil = os.time() + cooldown
    state.status = 'cooldown'
    state.dominantGang = nil
    state.dominantLabel = nil
    state.progress = 0
    state.dominationStarted = false
    state.lastStatus = 'cooldown'
end

---@param zone table
---@param state ZoneRuntimeState
local function resetDominationProgress(state)
    state.progress = 0
    state.dominationStarted = false
end

---@param zone table
---@param state ZoneRuntimeState
---@param dominantGang string|nil
---@param membersByGang table<string, number[]>
---@param elapsed number
local function tickDomination(zone, state, dominantGang, membersByGang, elapsed)
    if not dominantGang then return end

    state.progress = state.progress + elapsed
    state.status = 'dominating'

    if not state.dominationStarted then
        state.dominationStarted = true
        local label = Bridge.getGangLabel(dominantGang)
        local minutes = math.floor((zone.dominationTime or 600) / 60)
        broadcastGangs(
            zone,
            state,
            ('A facção %s iniciou a dominação de %s. Se manter o controle por %d minutos, vencerá.'):format(
                label,
                zone.name,
                minutes
            )
        )
    end

    if state.progress >= zone.dominationTime then
        handleVictory(zone, state, dominantGang, membersByGang)
    end
end

---@param zone table
---@param state ZoneRuntimeState
local function processZone(zone, state)
    local now = os.time()
    local elapsed = math.max(0, now - (state.lastTick or now))
    state.lastTick = now

    -- Cooldown ativo
    if state.status == 'cooldown' or (state.cooldownUntil and state.cooldownUntil > now) then
        if state.cooldownUntil and state.cooldownUntil <= now then
            state.status = 'idle'
            state.cooldownUntil = 0
            state.lastStatus = 'idle'
        else
            state.status = 'cooldown'
            return
        end
    end

    local counts, membersByGang = countGangsInZone(zone)
    local dominantGang, reason, topCount = resolveMajority(counts, zone.minMembersToStart or 2)
    local previousGang = state.dominantGang
    local previousStatus = state.lastStatus

    if reason == 'contested' then
        state.status = 'contested'
        state.dominantGang = nil
        state.dominantLabel = nil

        if previousStatus ~= 'contested' then
            broadcastGangs(
                zone,
                state,
                ('A dominação de %s está contestada. O tempo foi pausado.'):format(zone.name)
            )
        end

        state.lastStatus = 'contested'
        return
    end

    if reason == 'below_min' then
        state.status = 'below_min'

        if Config.Global.resetWhenBelowMinMembers then
            if state.progress > 0 or state.dominantGang then
                resetDominationProgress(state)
                state.dominantGang = nil
                state.dominantLabel = nil
            end
        end
        -- pauseWhenBelowMinMembers: simplesmente não avança o timer

        state.lastStatus = 'below_min'
        return
    end

    -- Maioria definida
    local gangLabel = Bridge.getGangLabel(dominantGang)

    if previousGang and previousGang ~= dominantGang then
        if Config.Global.resetProgressOnGangChange then
            resetDominationProgress(state)
        end

        broadcastGangs(
            zone,
            state,
            ('A facção %s assumiu o controle da dominação de %s.'):format(gangLabel, zone.name)
        )
    end

    state.dominantGang = dominantGang
    state.dominantLabel = gangLabel
    tickDomination(zone, state, dominantGang, membersByGang, elapsed)
    state.lastStatus = state.status
end

CreateThread(function()
    while true do
        for _, zone in ipairs(Config.Zones) do
            local state = ZoneStates[zone.id]
            if state then
                local ok, err = pcall(processZone, zone, state)
                if not ok then
                    print(('[domani_domination] Erro na zona %s: %s'):format(zone.id, err))
                end
            end
        end
        Wait(Config.TickInterval or 2000)
    end
end)

--- Export: bônus de farm ativo para uma gangue.
---@param gangName string
---@return table
local function getFarmBonusExport(gangName)
    gangName = gangName and tostring(gangName):lower() or ''
    if gangName == '' then
        return { active = false, percent = 0, expiresAt = 0 }
    end

    local bonus = FarmBonuses[gangName]
    local now = os.time()

    if not bonus or bonus.expiresAt <= now then
        if bonus then FarmBonuses[gangName] = nil end
        return { active = false, percent = 0, expiresAt = 0 }
    end

    return {
        active = true,
        percent = bonus.percent,
        expiresAt = bonus.expiresAt,
    }
end

exports('GetFarmBonus', getFarmBonusExport)

--- Export auxiliar: status de todas as zonas.
exports('GetZoneStates', function()
    local snapshot = {}
    for id, state in pairs(ZoneStates) do
        snapshot[id] = {
            dominantGang = state.dominantGang,
            progress = state.progress,
            status = state.status,
            cooldownUntil = state.cooldownUntil,
        }
    end
    return snapshot
end)

--- Reset manual de uma zona (admin / export).
---@param zoneId string
---@return boolean
local function resetZone(zoneId)
    zoneId = zoneId and tostring(zoneId):lower() or ''
    local zone = ZoneById[zoneId]
    local state = ZoneStates[zoneId]
    if not zone or not state then return false end

    ZoneStates[zoneId] = {
        dominantGang = nil,
        dominantLabel = nil,
        progress = 0,
        status = 'idle',
        cooldownUntil = 0,
        lastStatus = 'idle',
        dominationStarted = false,
        paidCycleId = nil,
        lastTick = os.time(),
    }
    return true
end

exports('ResetZone', resetZone)

-- ---------------------------------------------------------------------------
-- Comandos admin
-- ---------------------------------------------------------------------------

lib.addCommand('domstatus', {
    help = 'Ver status das dominações de território',
    restricted = Config.AdminAce,
}, function(source)
    if source ~= 0 and not Bridge.isAdmin(source) then
        Bridge.notify(source, 'Sem permissão.', 'error')
        return
    end

    local lines = { '--- Status das dominações ---' }
    local now = os.time()

    for _, zone in ipairs(Config.Zones) do
        local state = ZoneStates[zone.id]
        local line

        if state.status == 'cooldown' and state.cooldownUntil > now then
            line = ('[%s] %s — COOLDOWN (%s restante)'):format(
                zone.id,
                zone.name,
                formatTime(state.cooldownUntil - now)
            )
        elseif state.dominantGang then
            line = ('[%s] %s — %s (%s / %s)'):format(
                zone.id,
                zone.name,
                state.dominantLabel or state.dominantGang,
                formatTime(state.progress),
                formatTime(zone.dominationTime)
            )
        else
            line = ('[%s] %s — %s'):format(zone.id, zone.name, state.status:upper())
        end

        lines[#lines + 1] = line
    end

    local message = table.concat(lines, '\n')

    if source == 0 then
        print(message)
    else
        TriggerClientEvent('chat:addMessage', source, {
            color = { 160, 32, 240 },
            multiline = true,
            args = { 'Dominação', message },
        })
    end
end)

lib.addCommand('domreset', {
    help = 'Resetar dominação de uma zona (id da zona)',
    params = {
        { name = 'zona', type = 'string', help = 'ID da zona (ex: favela_norte)' },
    },
    restricted = Config.AdminAce,
}, function(source, args)
    if source ~= 0 and not Bridge.isAdmin(source) then
        Bridge.notify(source, 'Sem permissão.', 'error')
        return
    end

    local zoneId = args.zona and tostring(args.zona):lower() or ''
    if zoneId == '' then
        if source == 0 then
            print('Uso: domreset [zona]')
        else
            Bridge.notify(source, 'Informe o ID da zona. Ex: /domreset favela_norte', 'error')
        end
        return
    end

    if not resetZone(zoneId) then
        if source == 0 then
            print(('Zona "%s" não encontrada.'):format(zoneId))
        else
            Bridge.notify(source, ('Zona "%s" não encontrada.'):format(zoneId), 'error')
        end
        return
    end

    local msg = ('Dominação da zona "%s" resetada.'):format(zoneId)
    if source == 0 then
        print(msg)
    else
        Bridge.notify(source, msg, 'success')
    end
end)

lib.addCommand('dombonus', {
    help = 'Verificar bônus de farm ativo de uma gangue',
    params = {
        { name = 'gangue', type = 'string', help = 'Nome interno da gangue (ex: ballas)' },
    },
    restricted = Config.AdminAce,
}, function(source, args)
    if source ~= 0 and not Bridge.isAdmin(source) then
        Bridge.notify(source, 'Sem permissão.', 'error')
        return
    end

    local gangName = args.gangue and tostring(args.gangue):lower() or ''
    if gangName == '' then
        if source == 0 then
            print('Uso: dombonus [gangue]')
        else
            Bridge.notify(source, 'Informe a gangue. Ex: /dombonus ballas', 'error')
        end
        return
    end

    local bonus = getFarmBonusExport(gangName)
    local label = Bridge.getGangLabel(gangName)
    local msg

    if bonus.active then
        msg = ('Bônus %s: %d%% ativo até %s (%s restante)'):format(
            label,
            bonus.percent,
            os.date('%d/%m/%Y %H:%M', bonus.expiresAt),
            formatTime(bonus.expiresAt - os.time())
        )
    else
        msg = ('Bônus %s: inativo.'):format(label)
    end

    if source == 0 then
        print(msg)
    else
        Bridge.notify(source, msg, bonus.active and 'success' or 'inform')
    end
end)

if Config.Debug then
    print('[domani_domination] Server iniciado — ' .. #Config.Zones .. ' zona(s) carregada(s)')
end
