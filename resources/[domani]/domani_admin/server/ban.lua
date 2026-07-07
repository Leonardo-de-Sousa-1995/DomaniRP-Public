local Helpers = require 'server.helpers'
local Permissions = require 'server.permissions'
local Logs = require 'server.logs'
local Guards = require 'server.guards'
local PermConfig = require 'config.permissions'
local Punishments = require 'server.punishments'
local BanConfig = DomaniBanConfig

local Ban = {}
local typeByKey = {}

for i = 1, #BanConfig.types do
    local entry = BanConfig.types[i]
    typeByKey[entry.key] = entry
end

local PERMANENT_EXPIRE = 2147483647

local function ensureTables()
    -- Schema unificado em server/migrate.lua (domani_punishments)
end

CreateThread(function()
    Wait(1500)
    pcall(ensureTables)
end)

local function durationLabel(banType)
    if banType.permanent then return 'Permanente' end
    if banType.hours >= 168 and banType.hours % 168 == 0 then
        return ('%s semana(s)'):format(banType.hours / 168)
    end
    return ('%s hora(s)'):format(banType.hours)
end

local function computeExpire(banType)
    if banType.permanent then return PERMANENT_EXPIRE end
    return os.time() + ((banType.hours or 0) * 3600)
end

local function buildReason(banType, observation)
    return ('[%s] %s'):format(banType.label, observation)
end

local function getIdentifiers(targetId)
    targetId = tonumber(targetId)
    if not targetId then return nil end

    return {
        name = Helpers.getCharName(targetId),
        citizenid = Helpers.getCitizenId(targetId),
        license = GetPlayerIdentifierByType(targetId --[[@as string]], 'license2') or GetPlayerIdentifierByType(targetId --[[@as string]], 'license'),
        discord = GetPlayerIdentifierByType(targetId --[[@as string]], 'discord'),
        ip = GetPlayerIdentifierByType(targetId --[[@as string]], 'ip'),
    }
end

local function deleteBanRecords(identifiers)
    if not identifiers then return end

    local clauses = {}
    local values = {}

    if identifiers.license then
        clauses[#clauses + 1] = 'license = ?'
        values[#values + 1] = identifiers.license
    end
    if identifiers.discord then
        clauses[#clauses + 1] = 'discord = ?'
        values[#values + 1] = identifiers.discord
    end
    if identifiers.ip then
        clauses[#clauses + 1] = 'ip = ?'
        values[#values + 1] = identifiers.ip
    end

    if #clauses == 0 then return end
    MySQL.query.await('DELETE FROM bans WHERE ' .. table.concat(clauses, ' OR '), values)
end

function Ban.GetMenuOptions()
    local options = {}
    for i = 1, #BanConfig.types do
        local entry = BanConfig.types[i]
        local duration = durationLabel(entry)
        options[#options + 1] = {
            value = entry.key,
            label = ('%s (%s)'):format(entry.label, duration),
        }
    end
    return options
end

function Ban.Apply(staffSrc, targetId, banKey, observation)
    staffSrc = tonumber(staffSrc)
    targetId = tonumber(targetId)
    if not staffSrc or not targetId then return false, 'Dados invalidos.' end

    if not Permissions.RequireStaff(staffSrc, PermConfig.commands.ban) then
        return false, 'Sem permissao.'
    end

    if not Helpers.isOnline(targetId) then
        return false, 'Jogador offline.'
    end

    if not Permissions.RequireStaffOnTarget(staffSrc, targetId) then
        return false, 'Alvo protegido.'
    end

    local banType = typeByKey[banKey]
    if not banType then
        return false, 'Tipo de ban invalido.'
    end

    local ok, cleanObservation = Guards.requireReason(observation, BanConfig.minObservationLength)
    if not ok then
        return false, 'Informe uma observacao valida.'
    end

    local ids = getIdentifiers(targetId)
    if not ids or not ids.license then
        return false, 'Nao foi possivel obter identificadores do jogador.'
    end

    local expire = computeExpire(banType)
    local reason = buildReason(banType, cleanObservation)
    local durationText = durationLabel(banType)
    local staffCitizen = Helpers.getCitizenId(staffSrc)

    if ids.citizenid then
        pcall(function()
            local Adv = require 'server.adv'
            Adv.Release(ids.citizenid, {
                reason = 'staff_remove',
                staffSrc = staffSrc,
                targetSrc = targetId,
                skipLog = true,
            })
        end)
    end

    MySQL.insert.await(
        'INSERT INTO bans (name, license, discord, ip, reason, expire, bannedby) VALUES (?, ?, ?, ?, ?, ?, ?)',
        { ids.name, ids.license, ids.discord, ids.ip, reason, expire, Helpers.getCharName(staffSrc) }
    )

    Punishments.deactivateBansByLicense(ids.license)

    Punishments.insertBan({
        target_name = ids.name,
        target_citizenid = ids.citizenid or '',
        target_license = ids.license,
        target_discord = ids.discord or '',
        staff_citizenid = staffCitizen or '',
        staff_name = Helpers.getCharName(staffSrc),
        ban_type = banType.key,
        ban_label = banType.label,
        observation = cleanObservation,
        reason = reason,
        expire = expire,
        duration_label = durationText,
    })

    local staffMsg = ('Ban "%s" aplicado em %s | Duracao: %s.'):format(
        banType.label, ids.name, durationText
    )
    local dropMsg = ('Voce foi banido do Domani RP.\nTipo: %s\nDuracao: %s\nMotivo: %s\nStaff: %s'):format(
        banType.label, durationText, cleanObservation, Helpers.getCharName(staffSrc)
    )

    Logs.StaffAction({
        category = 'ban',
        title = 'Ban Domani — Aplicado',
        action = 'Aplicar banimento',
        staffSrc = staffSrc,
        targetSrc = targetId,
        color = 'danger',
        details = {
            ['Tipo Ban'] = banType.label,
            ['Duracao'] = durationText,
            ['Observacao'] = cleanObservation,
            ['Expira em'] = banType.permanent and 'Permanente' or os.date('%d/%m/%Y %H:%M:%S', expire),
            ['License'] = ids.license,
            ['Discord'] = ids.discord or '-',
        },
        notifyStaff = staffMsg,
        notifyStaffType = 'success',
    })

    DropPlayer(targetId --[[@as string]], dropMsg)

    pcall(function()
        exports.domani_admin:MarkSuspectBanned(targetId)
    end)

    return true, staffMsg
end

function Ban.RemoveByStaff(staffSrc, targetId, motive)
    staffSrc = tonumber(staffSrc)
    targetId = tonumber(targetId)
    if not staffSrc or not targetId then return false, 'Dados invalidos.' end

    if not Permissions.RequireStaff(staffSrc, PermConfig.commands.unban) then
        return false, 'Sem permissao.'
    end

    if not Helpers.isOnline(targetId) then
        return false, 'Jogador offline.'
    end

    if not Permissions.RequireStaffOnTarget(staffSrc, targetId) then
        return false, 'Alvo protegido.'
    end

    local ids = getIdentifiers(targetId)
    if not ids or not ids.license then
        return false, 'Nao foi possivel obter identificadores do jogador.'
    end

    local activeBan = Punishments.getActiveBanByLicense(ids.license)

    local qbxBan = MySQL.single.await(
        'SELECT reason, expire FROM bans WHERE license = ? OR discord = ? OR ip = ? ORDER BY expire DESC LIMIT 1',
        { ids.license, ids.discord or '', ids.ip or '' }
    )

    if not activeBan and not qbxBan then
        return false, 'Este jogador nao possui ban ativo.'
    end

    local ok, cleanMotive = Guards.requireReason(motive, 3)
    if not ok then
        cleanMotive = 'Remocao administrativa'
    end

    deleteBanRecords(ids)

    Punishments.removeBanByLicense(ids.license, Helpers.getCharName(staffSrc), cleanMotive)

    local banLabel = activeBan and activeBan.ban_label or 'Ban'
    local staffMsg = ('Ban removido de %s (%s).'):format(ids.name, banLabel)
    local targetMsg = ('Seu ban foi removido por %s. Motivo: %s'):format(
        Helpers.getCharName(staffSrc), cleanMotive
    )

    Logs.StaffAction({
        category = 'unban',
        title = 'Ban Domani — Removido',
        action = 'Remover banimento',
        staffSrc = staffSrc,
        targetSrc = targetId,
        color = 'success',
        details = {
            ['Tipo Ban'] = banLabel,
            ['Observacao original'] = activeBan and activeBan.observation or (qbxBan and qbxBan.reason or '-'),
            ['Motivo remocao'] = cleanMotive,
            ['License'] = ids.license,
        },
        notifyStaff = staffMsg,
        notifyStaffType = 'success',
        notifyTarget = targetMsg,
        notifyTargetType = 'inform',
    })

    return true, staffMsg
end

lib.callback.register('domani_admin:server:getBanMenu', function(source)
    if not Permissions.RequireStaff(source, PermConfig.commands.ban) then return nil end
    return {
        title = BanConfig.menuTitle,
        options = Ban.GetMenuOptions(),
    }
end)

lib.callback.register('domani_admin:server:applyBan', function(source, payload)
    if type(payload) ~= 'table' then return false, 'Payload invalido.' end
    return Ban.Apply(source, payload.targetId, payload.banKey, payload.observation)
end)

lib.callback.register('domani_admin:server:removeBan', function(source, payload)
    if type(payload) ~= 'table' then return false, 'Payload invalido.' end
    return Ban.RemoveByStaff(source, payload.targetId, payload.motive)
end)

exports('ApplyBan', Ban.Apply)
exports('RemoveBan', Ban.RemoveByStaff)

return Ban
