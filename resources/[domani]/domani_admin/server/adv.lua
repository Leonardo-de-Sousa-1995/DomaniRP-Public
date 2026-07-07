local Helpers = require 'server.helpers'
local Permissions = require 'server.permissions'
local Logs = require 'server.logs'
local Guards = require 'server.guards'
local Streamer = require 'server.streamer'
local SecConfig = require 'config.security'
local Security = require 'server.security'
local PermConfig = require 'config.permissions'
local Punishments = require 'server.punishments'
local AdvConfig = DomaniAdvConfig

local Adv = {}
local typeByKey = {}

for i = 1, #AdvConfig.types do
    local entry = AdvConfig.types[i]
    typeByKey[entry.key] = entry
end

local function formatMinutes(seconds)
    seconds = math.max(0, tonumber(seconds) or 0)
    local minutes = math.ceil(seconds / 60)
    return minutes
end

local function ensureTables()
    -- Schema unificado em server/migrate.lua (domani_punishments)
end

CreateThread(function()
    Wait(1500)
    pcall(ensureTables)
end)

function Adv.GetTypeByKey(key)
    return typeByKey[key]
end

function Adv.GetMenuOptions()
    local options = {}
    for i = 1, #AdvConfig.types do
        local entry = AdvConfig.types[i]
        options[#options + 1] = {
            value = entry.key,
            label = ('%s (%s min)'):format(entry.label, entry.minutes),
        }
    end
    return options
end

function Adv.GetRemainingSeconds(citizenid)
    local row = Punishments.getActivePrison(citizenid)
    if not row then return 0 end
    return math.max(0, tonumber(row.sentence_end) - os.time())
end

function Adv.GetActiveSentence(citizenid)
    return Punishments.getActivePrison(citizenid)
end

function Adv.GetSentenceRecord(citizenid)
    return Punishments.getPrisonRecord(citizenid)
end

local function findSourceByCitizenId(citizenid)
    for _, playerId in ipairs(GetPlayers()) do
        local id = tonumber(playerId)
        if Helpers.getCitizenId(id) == citizenid then
            return id
        end
    end
end

local function buildReason(advType, observation)
    return ('[%s] %s'):format(advType.label, observation)
end

function Adv.Apply(staffSrc, targetId, advKey, observation)
    staffSrc = tonumber(staffSrc)
    targetId = tonumber(targetId)
    if not staffSrc or not targetId then return false, 'Dados invalidos.' end

    if not Permissions.RequireStaff(staffSrc, PermConfig.commands.adv) then
        return false, 'Sem permissao.'
    end

    if not Helpers.isOnline(targetId) then
        return false, 'Jogador offline.'
    end

    if not Permissions.RequireStaffOnTarget(staffSrc, targetId) then
        return false, 'Alvo protegido.'
    end

    if Streamer.BlockIfProtected(staffSrc, targetId) then
        return false, 'Streamer em live — ADV bloqueada.'
    end

    local advType = typeByKey[advKey]
    if not advType then
        return false, 'Tipo de advertencia invalido.'
    end

    local ok, cleanObservation = Guards.requireReason(observation, AdvConfig.minObservationLength)
    if not ok then
        return false, 'Informe uma observacao valida.'
    end

    local targetCitizen = Helpers.getCitizenId(targetId)
    local staffCitizen = Helpers.getCitizenId(staffSrc)
    if not targetCitizen then return false, 'CitizenID do alvo nao encontrado.' end

    local addSeconds = advType.minutes * 60
    local now = os.time()
    local record = Adv.GetSentenceRecord(targetCitizen)
    local activeRecord = record and record.active == 1 and record or nil
    local sentenceEnd
    local totalMinutes
    local stacked = activeRecord ~= nil

    if record then
        if activeRecord then
            local base = math.max(now, tonumber(activeRecord.sentence_end) or now)
            sentenceEnd = base + addSeconds
            totalMinutes = (tonumber(activeRecord.total_minutes) or 0) + advType.minutes
        else
            sentenceEnd = now + addSeconds
            totalMinutes = advType.minutes
        end

        Punishments.updatePrison(targetCitizen, {
            sentence_end = sentenceEnd,
            total_minutes = totalMinutes,
            adv_type = advType.key,
            adv_label = advType.label,
            observation = cleanObservation,
            staff_citizenid = staffCitizen,
            staff_name = Helpers.getCharName(staffSrc),
            target_name = Helpers.getCharName(targetId),
        })
    else
        sentenceEnd = now + addSeconds
        totalMinutes = advType.minutes
        Punishments.insertPrison({
            citizenid = targetCitizen,
            target_name = Helpers.getCharName(targetId),
            adv_type = advType.key,
            adv_label = advType.label,
            observation = cleanObservation,
            total_minutes = totalMinutes,
            sentence_end = sentenceEnd,
            staff_citizenid = staffCitizen,
            staff_name = Helpers.getCharName(staffSrc),
        })
    end

    local reason = buildReason(advType, cleanObservation)
    Punishments.insertAdv({
        target_citizenid = targetCitizen,
        target_name = Helpers.getCharName(targetId),
        staff_citizenid = staffCitizen,
        staff_name = Helpers.getCharName(staffSrc),
        adv_type = advType.key,
        minutes = advType.minutes,
        observation = cleanObservation,
        reason = reason,
    })

    local count = Punishments.countAdvs(targetCitizen)

    TriggerClientEvent('domani_admin:client:advStartSentence', targetId, {
        advKey = advType.key,
        advLabel = advType.label,
        observation = cleanObservation,
        sentenceEnd = sentenceEnd,
        minutesAdded = advType.minutes,
    })

    local staffMsg = ('ADV "%s" aplicada em %s | Pena: %s min%s.'):format(
        advType.label,
        Helpers.getCharName(targetId),
        advType.minutes,
        stacked and ' (tempo acumulado)' or ''
    )
    local targetMsg = ('Voce recebeu ADV "%s" (%s min). Staff: %s.'):format(
        advType.label,
        advType.minutes,
        Helpers.getCharName(staffSrc)
    )

    Logs.StaffAction({
        category = 'adv',
        title = 'ADV Domani — Aplicada',
        action = 'Aplicar advertencia com prisao',
        staffSrc = staffSrc,
        targetSrc = targetId,
        color = 'warning',
        details = {
            ['Tipo ADV'] = advType.label,
            ['Minutos'] = advType.minutes,
            ['Observacao'] = cleanObservation,
            ['Tempo acumulado'] = stacked and 'Sim' or 'Nao',
            ['Total ADVs'] = count,
            ['Termino pena'] = os.date('%d/%m/%Y %H:%M:%S', sentenceEnd),
        },
        notifyStaff = staffMsg,
        notifyStaffType = 'success',
        notifyTarget = targetMsg,
        notifyTargetType = 'error',
    })

    return true, staffMsg
end

function Adv.RemoveByStaff(staffSrc, targetId, motive)
    staffSrc = tonumber(staffSrc)
    targetId = tonumber(targetId)
    if not staffSrc or not targetId then return false, 'Dados invalidos.' end

    if not Permissions.RequireStaff(staffSrc, PermConfig.commands.unadv) then
        return false, 'Sem permissao.'
    end

    if not Helpers.isOnline(targetId) then
        return false, 'Jogador offline.'
    end

    if not Permissions.RequireStaffOnTarget(staffSrc, targetId) then
        return false, 'Alvo protegido.'
    end

    local citizenid = Helpers.getCitizenId(targetId)
    if not citizenid then return false, 'CitizenID nao encontrado.' end

    local row = Adv.GetActiveSentence(citizenid)
    if not row then
        return false, 'Este jogador nao possui ADV/pena ativa.'
    end

    local ok, cleanMotive = Guards.requireReason(motive, 3)
    if not ok then
        cleanMotive = 'Remocao administrativa'
    end

    local remaining = Adv.GetRemainingSeconds(citizenid)
    local released, err = Adv.Release(citizenid, {
        reason = 'staff_remove',
        staffSrc = staffSrc,
        targetSrc = targetId,
        skipLog = true,
    })

    if not released then
        return false, err or 'Falha ao remover ADV.'
    end

    local staffMsg = ('ADV removida de %s. Restavam ~%s min.'):format(
        Helpers.getCharName(targetId),
        formatMinutes(remaining)
    )
    local targetMsg = ('Sua ADV foi removida por %s. Motivo: %s'):format(
        Helpers.getCharName(staffSrc),
        cleanMotive
    )

    Logs.StaffAction({
        category = 'unadv',
        title = 'ADV Domani — Removida',
        action = 'Remover advertencia / pena ativa',
        staffSrc = staffSrc,
        targetSrc = targetId,
        color = 'success',
        details = {
            ['Tipo ADV'] = row.adv_label or row.adv_type or '-',
            ['Minutos restantes'] = formatMinutes(remaining),
            ['Observacao original'] = row.observation or '-',
            ['Motivo remocao'] = cleanMotive,
        },
        notifyStaff = staffMsg,
        notifyStaffType = 'success',
        notifyTarget = targetMsg,
        notifyTargetType = 'inform',
    })

    return true, staffMsg
end

function Adv.Release(citizenid, context)
    context = context or {}
    citizenid = tostring(citizenid or '')
    if citizenid == '' then return false, 'CitizenID invalido.' end

    local row = Adv.GetActiveSentence(citizenid)
    if not row then return false, 'Nenhuma pena ativa.' end

    local remaining = Adv.GetRemainingSeconds(citizenid)
    local reason = context.reason or 'finished'
    local staffSrc = context.staffSrc
    local targetSrc = context.targetSrc or findSourceByCitizenId(citizenid)

    Punishments.deactivatePrison(citizenid)

    if targetSrc and Helpers.isOnline(targetSrc) then
        TriggerClientEvent('domani_admin:client:advRelease', targetSrc, reason, context.motive)
    end

    if not context.skipLog and reason ~= 'staff_remove' then
        local actionLabel = reason == 'expired' and 'Pena ADV expirada' or 'Pena ADV cumprida'
        local targetMsg = reason == 'expired'
            and 'Sua pena de ADV expirou. Voce foi liberado.'
            or 'Voce cumpriu sua pena de ADV e foi liberado.'

        Logs.StaffAction({
            category = 'adv',
            title = 'ADV Domani — Liberacao',
            action = actionLabel,
            staffSrc = nil,
            targetSrc = targetSrc,
            color = 'success',
            details = {
                ['Tipo ADV'] = row.adv_label or row.adv_type or '-',
                ['Minutos restantes'] = formatMinutes(remaining),
                ['Observacao'] = row.observation or '-',
            },
            notifyTarget = targetSrc and targetMsg or nil,
            notifyTargetType = 'success',
        })
    end

    return true
end

function Adv.SyncPlayer(source)
    source = tonumber(source)
    if not source then return end

    local citizenid = Helpers.getCitizenId(source)
    if not citizenid then return end

    local row = Adv.GetActiveSentence(citizenid)
    if not row then return end

    local remaining = math.max(0, tonumber(row.sentence_end) - os.time())
    if remaining <= 0 then
        Adv.Release(citizenid, { reason = 'expired', targetSrc = source })
        return
    end

    TriggerClientEvent('domani_admin:client:advStartSentence', source, {
        advKey = row.adv_type,
        advLabel = row.adv_label,
        observation = row.observation,
        sentenceEnd = tonumber(row.sentence_end),
        minutesAdded = row.total_minutes,
        savedAppearance = row.saved_appearance,
    })

    Helpers.notify(source, ('Voce ainda cumpre pena de ADV: %s (~%s min restantes).'):format(
        row.adv_label or 'Advertencia',
        formatMinutes(remaining)
    ), 'error')
end

RegisterNetEvent('domani_admin:server:advSaveAppearance', function(appearanceJson)
    local src = source
    if not Security.guardEvent(src, 'advSaveAppearance', 3) then return end
    if not Security.requirePlayer(src) then return end

    local citizenid = Helpers.getCitizenId(src)
    if not citizenid or type(appearanceJson) ~= 'string' then
        Security.logExploit(src, 'advSaveAppearance payload invalido')
        return
    end

    if #appearanceJson > (SecConfig.maxAdvAppearanceBytes or 65536) then
        Security.logExploit(src, 'advSaveAppearance payload grande demais', { bytes = #appearanceJson })
        return
    end

    local active = Adv.GetActiveSentence(citizenid)
    if not active then
        Security.logExploit(src, 'advSaveAppearance sem pena ativa')
        return
    end

    Punishments.updatePrisonAppearance(citizenid, appearanceJson)
end)

RegisterNetEvent('domani_admin:server:advReleaseRequest', function()
    local src = source
    if not Security.guardEvent(src, 'advReleaseRequest', 5) then return end
    if not Security.requirePlayer(src) then return end

    local citizenid = Helpers.getCitizenId(src)
    if not citizenid then return end

    local remaining = Adv.GetRemainingSeconds(citizenid)
    if remaining > 0 then
        Security.logExploit(src, 'advReleaseRequest pena ainda ativa', { remaining = remaining })
        return
    end

    Adv.Release(citizenid, { reason = 'finished', targetSrc = src })
end)

lib.callback.register('domani_admin:server:getAdvMenu', function(source)
    if not Permissions.RequireStaff(source, PermConfig.commands.adv) then return nil end
    return {
        title = AdvConfig.menuTitle,
        options = Adv.GetMenuOptions(),
    }
end)

lib.callback.register('domani_admin:server:applyAdv', function(source, payload)
    if type(payload) ~= 'table' then return false, 'Payload invalido.' end
    return Adv.Apply(source, payload.targetId, payload.advKey, payload.observation)
end)

lib.callback.register('domani_admin:server:removeAdv', function(source, payload)
    if type(payload) ~= 'table' then return false, 'Payload invalido.' end
    return Adv.RemoveByStaff(source, payload.targetId, payload.motive)
end)

lib.callback.register('domani_admin:server:getAdvRemaining', function(source)
    local citizenid = Helpers.getCitizenId(source)
    if not citizenid then return 0 end
    return Adv.GetRemainingSeconds(citizenid)
end)

AddEventHandler('QBCore:Server:PlayerLoaded', function(player)
    if not player or player.Offline then return end
    SetTimeout(3000, function()
        Adv.SyncPlayer(player.PlayerData.source)
    end)
end)

AddEventHandler('onResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    SetTimeout(4000, function()
        for _, playerId in ipairs(GetPlayers()) do
            Adv.SyncPlayer(tonumber(playerId))
        end
    end)
end)

exports('ApplyAdv', Adv.Apply)
exports('RemoveAdv', Adv.RemoveByStaff)
exports('ReleaseAdvPrison', Adv.Release)
exports('GetRecentStaffLogs', Logs.GetRecent)

return Adv
