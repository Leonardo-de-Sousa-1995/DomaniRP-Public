local Settings = require 'server.settings'
local Helpers = require 'server.helpers'
local Permissions = require 'server.permissions'
local Logs = require 'server.logs'
local CitizenIdConfig = require 'config.citizenid'

local CitizenId = {}
local allocateLock = false

local function normalizeId(value)
    return tostring(value or ''):gsub('^%s+', ''):gsub('%s+$', '')
end

--- Aceita CitizenID ou ID do servidor (jogador online) no campo "atual".
local function resolveOldCitizenId(value)
    local id = normalizeId(value)
    if id == '' then return nil end

    local asServerId = tonumber(id)
    if asServerId and Helpers.isOnline(asServerId) then
        local citizenid = Helpers.getCitizenId(asServerId)
        if citizenid then return citizenid end
    end

    return id
end

local function tableExists(tableName)
    local row = MySQL.single.await(
        'SELECT COUNT(*) AS count FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ?',
        { tableName }
    )
    return row and tonumber(row.count or 0) > 0
end

--- Garante que o contador nunca retrocede e nunca reutiliza IDs liberados por /trocarid.
function CitizenId.SyncCounterFloor()
    local cfg = CitizenIdConfig
    local maxAuto = MySQL.scalar.await(
        'SELECT MAX(CAST(citizenid AS UNSIGNED)) FROM players WHERE citizenid REGEXP ? AND CAST(citizenid AS UNSIGNED) >= ?',
        { '^[0-9]+$', cfg.minAutoId }
    ) or 0

    local floor = math.max(cfg.minAutoId, (tonumber(maxAuto) or 0) + 1)
    Settings.bumpIntMax('citizenid', 'next_auto_id', floor)
    return Settings.getInt('citizenid', 'next_auto_id', floor)
end

local function bumpCounterAfterRelease(releasedId)
    local cfg = CitizenIdConfig
    local releasedNum = tonumber(releasedId)
    if not releasedNum or releasedNum < cfg.minAutoId then return end
    Settings.bumpIntMax('citizenid', 'next_auto_id', releasedNum + 1)
end

local function ensureTables()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS domani_citizenid_changes (
            id INT AUTO_INCREMENT PRIMARY KEY,
            old_citizenid VARCHAR(64) NOT NULL,
            new_citizenid VARCHAR(64) NOT NULL,
            target_name VARCHAR(128) DEFAULT '',
            staff_citizenid VARCHAR(64) DEFAULT '',
            staff_name VARCHAR(128) DEFAULT '',
            motive TEXT NOT NULL,
            created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            INDEX idx_old (old_citizenid),
            INDEX idx_new (new_citizenid)
        )
    ]])

    CitizenId.SyncCounterFloor()
end

CreateThread(function()
    Wait(2000)
    pcall(ensureTables)
end)

function CitizenId.ValidateFormat(citizenid)
    citizenid = normalizeId(citizenid)
    if citizenid == '' then
        return false, 'CitizenID invalido.'
    end

    local cfg = CitizenIdConfig
    if cfg.numericOnly and not citizenid:match('^%d+$') then
        return false, 'CitizenID deve conter apenas numeros.'
    end

    local asNumber = tonumber(citizenid)
    if not asNumber then
        return false, 'CitizenID invalido.'
    end

    if asNumber < cfg.minId or asNumber > cfg.maxId then
        return false, ('CitizenID fora do intervalo permitido (%s-%s).'):format(cfg.minId, cfg.maxId)
    end

    return true, citizenid
end

function CitizenId.IsTaken(citizenid)
    citizenid = normalizeId(citizenid)
    if citizenid == '' then return true end

    local count = MySQL.scalar.await('SELECT COUNT(*) FROM players WHERE citizenid = ?', { citizenid }) or 0
    return count > 0
end

function CitizenId.Exists(citizenid)
    return CitizenId.IsTaken(citizenid)
end

function CitizenId.Allocate(retryCount)
    retryCount = tonumber(retryCount) or 0
    if retryCount > 5 then
        error('domani_admin: falha ao alocar CitizenID numerico apos varias tentativas.')
    end

    while allocateLock do Wait(0) end
    allocateLock = true

    local cfg = CitizenIdConfig
    CitizenId.SyncCounterFloor()

    local allocated = Settings.getInt('citizenid', 'next_auto_id', cfg.minAutoId)
    allocated = math.max(cfg.minAutoId, allocated)

    if allocated <= cfg.maxReservedId then
        allocated = cfg.minAutoId
        Settings.setInt('citizenid', 'next_auto_id', allocated)
    end

    Settings.setInt('citizenid', 'next_auto_id', allocated + 1)

    allocateLock = false

    local idStr = tostring(allocated)

    if CitizenId.IsTaken(idStr) then
        lib.print.error(('[domani_admin] Colisao de CitizenID %s — sincronizando contador.'):format(idStr))
        CitizenId.SyncCounterFloor()
        return CitizenId.Allocate(retryCount + 1)
    end

    return idStr
end

local function findOnlineSourceByCitizenId(citizenid)
    for _, playerId in ipairs(GetPlayers()) do
        local src = tonumber(playerId)
        if src and Helpers.getCitizenId(src) == citizenid then
            return src
        end
    end
    return nil
end

local function buildMigrationQueries(oldId, newId)
    local queries = {}

    for i = 1, #CitizenIdConfig.migrateTables do
        local entry = CitizenIdConfig.migrateTables[i]
        if tableExists(entry.table) then
            queries[#queries + 1] = {
                query = ('UPDATE `%s` SET `%s` = ? WHERE `%s` = ?'):format(entry.table, entry.column, entry.column),
                values = { newId, oldId },
            }
        end
    end

    queries[#queries + 1] = {
        query = 'UPDATE players SET citizenid = ? WHERE citizenid = ?',
        values = { newId, oldId },
    }

    return queries
end

function CitizenId.Change(staffSrc, oldId, newId, motive)
    staffSrc = tonumber(staffSrc)
    oldId = resolveOldCitizenId(oldId)
    newId = normalizeId(newId)
    motive = tostring(motive or ''):gsub('^%s+', ''):gsub('%s+$', '')

    if not staffSrc then
        return false, 'Staff invalido.'
    end

    if oldId == '' or newId == '' then
        return false, 'Informe o CitizenID atual e o novo CitizenID.'
    end

    if oldId == newId then
        return false, 'O novo CitizenID e igual ao atual.'
    end

    if #motive < (CitizenIdConfig.minObservationLength or 3) then
        return false, 'Informe um motivo valido.'
    end

    local okOld, validatedOld = CitizenId.ValidateFormat(oldId)
    if not okOld then return false, validatedOld end
    oldId = validatedOld

    local okNew, validatedNew = CitizenId.ValidateFormat(newId)
    if not okNew then return false, validatedNew end
    newId = validatedNew

    if not CitizenId.Exists(oldId) then
        return false, ('CitizenID %s nao encontrado.'):format(oldId)
    end

    if CitizenId.IsTaken(newId) then
        return false, ('CitizenID %s ja esta em uso.'):format(newId)
    end

    local row = MySQL.single.await(
        'SELECT name, charinfo FROM players WHERE citizenid = ? LIMIT 1',
        { oldId }
    )
    local charinfo = row and json.decode(row.charinfo or '{}') or {}
    local targetName = ('%s %s'):format(charinfo.firstname or '', charinfo.lastname or ''):gsub('^%s+', ''):gsub('%s+$', '')
    if targetName == '' then
        targetName = row and row.name or oldId
    end

    local onlineSrc = findOnlineSourceByCitizenId(oldId)
    local queries = buildMigrationQueries(oldId, newId)
    local success = MySQL.transaction.await(queries)

    if not success then
        return false, 'Erro ao atualizar o banco de dados. Nenhuma alteracao foi salva.'
    end

    -- ID auto liberado (ex.: 1010 -> 50) nunca deve ser reutilizado na criacao automatica.
    bumpCounterAfterRelease(oldId)
    CitizenId.SyncCounterFloor()

    MySQL.insert.await(
        'INSERT INTO domani_citizenid_changes (old_citizenid, new_citizenid, target_name, staff_citizenid, staff_name, motive) VALUES (?, ?, ?, ?, ?, ?)',
        {
            oldId,
            newId,
            targetName,
            Helpers.getCitizenId(staffSrc) or '',
            Helpers.getCharName(staffSrc),
            motive,
        }
    )

    if onlineSrc then
        local player = exports.qbx_core:GetPlayer(onlineSrc)
        if player then
            player.PlayerData.citizenid = newId
            player.Functions.UpdatePlayerData()
            player.Functions.Save()
            Helpers.notify(onlineSrc, ('Seu CitizenID foi alterado para %s. Recomendamos relogar.'):format(newId), 'inform')
        end
    end

    Logs.StaffAction({
        category = 'trocarid',
        title = 'Troca de CitizenID',
        action = 'CitizenID alterado',
        staffSrc = staffSrc,
        targetSrc = onlineSrc,
        color = 'warning',
        details = {
            ['CitizenID anterior'] = oldId,
            ['Novo CitizenID'] = newId,
            ['Personagem'] = targetName,
            ['Motivo'] = motive,
            ['Jogador online'] = onlineSrc and ('Sim (ID %s)'):format(onlineSrc) or 'Nao',
        },
    })

    return true, ('CitizenID alterado de %s para %s.'):format(oldId, newId)
end

lib.callback.register('domani_admin:server:changeCitizenId', function(source, payload)
    if not Permissions.RequireStaff(source, 'coo') then
        return false, 'Sem permissao.'
    end

    if type(payload) ~= 'table' then
        return false, 'Dados invalidos.'
    end

    return CitizenId.Change(source, payload.oldId, payload.newId, payload.motive)
end)

exports('AllocateCitizenId', function()
    return CitizenId.Allocate()
end)

exports('ChangeCitizenId', function(staffSrc, oldId, newId, motive)
    return CitizenId.Change(staffSrc, oldId, newId, motive)
end)

exports('ValidateCitizenIdFormat', function(citizenid)
    return CitizenId.ValidateFormat(citizenid)
end)

exports('SyncCitizenIdCounter', function()
    return CitizenId.SyncCounterFloor()
end)

return CitizenId
