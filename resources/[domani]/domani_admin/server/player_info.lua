local Helpers = require 'server.helpers'
local Permissions = require 'server.permissions'
local GroupsConfig = require 'config.groups'

local PlayerInfo = {}

local ActiveLogins = {}

local function hasAce(source, ace)
    if not source then return false end
    ace = tostring(ace or '')
    if ace == '' then return false end
    return IsPlayerAceAllowed(source --[[@as string]], ace)
        or IsPlayerAceAllowed(source --[[@as string]], ('group.%s'):format(ace))
end

local function addSection(entries, label)
    entries[#entries + 1] = {
        separator = true,
        title = label,
    }
end

local function buildJobEntry(jobName, gradeLevel, opts)
    opts = opts or {}
    local jobData = exports.qbx_core:GetJob(jobName)
    local gradeName = '-'
    if jobData and jobData.grades and jobData.grades[gradeLevel] then
        gradeName = jobData.grades[gradeLevel].name or gradeName
    end

    local label = jobData and jobData.label or jobName
    local suffix = opts.primary and ' (principal)' or ''
    local duty = ''
    if opts.primary and opts.onDuty ~= nil then
        duty = opts.onDuty and ' | Em servico' or ' | Fora de servico'
    end

    return {
        title = ('%s%s'):format(label, suffix),
        subtitle = ('Cargo: %s (nivel %s)%s'):format(gradeName, gradeLevel or 0, duty),
        icon = 'briefcase',
    }
end

local function buildGangEntry(gangName, gradeLevel, opts)
    opts = opts or {}
    local gangData = exports.qbx_core:GetGang(gangName)
    local gradeName = '-'
    if gangData and gangData.grades and gangData.grades[gradeLevel] then
        gradeName = gangData.grades[gradeLevel].name or gradeName
    end

    local label = gangData and gangData.label or gangName
    local suffix = opts.primary and ' (principal)' or ''

    return {
        title = ('%s%s'):format(label, suffix),
        subtitle = ('Cargo: %s (nivel %s)'):format(gradeName, gradeLevel or 0),
        icon = 'users',
    }
end

local function fetchAllGroups(citizenid)
    local rows = MySQL.query.await(
        'SELECT `group`, type, grade FROM player_groups WHERE citizenid = ?',
        { citizenid }
    ) or {}

    local jobs, gangs = {}, {}
    for i = 1, #rows do
        local row = rows[i]
        if row.type == 'job' then
            jobs[row.group] = tonumber(row.grade) or 0
        elseif row.type == 'gang' then
            gangs[row.group] = tonumber(row.grade) or 0
        end
    end

    return jobs, gangs
end

local function collectVipTiers(source, metadata)
    local found = {}

    for i = 1, #GroupsConfig.vipTiers do
        local tier = GroupsConfig.vipTiers[i]
        if source and hasAce(source, tier.key) then
            found[#found + 1] = tier
        end
    end

    if metadata then
        for key in pairs(GroupsConfig.vipMetadataKeys) do
            local val = metadata[key]
            if val ~= nil and val ~= false and val ~= 0 and val ~= '' then
                local label = 'VIP'
                if type(val) == 'string' and val ~= '' then
                    label = val
                elseif type(val) == 'number' then
                    label = ('VIP nivel %s'):format(val)
                end
                found[#found + 1] = {
                    key = key,
                    label = label,
                    level = 0,
                    fromMetadata = true,
                }
            end
        end
    end

    table.sort(found, function(a, b)
        return (a.level or 0) > (b.level or 0)
    end)

    return found
end

local function mergeGroupMaps(primary, playerMap, dbMap)
    local merged = {}
    for name, grade in pairs(dbMap or {}) do
        merged[name] = grade
    end
    for name, grade in pairs(playerMap or {}) do
        merged[name] = grade
    end
    if primary and primary.name then
        merged[primary.name] = primary.grade and primary.grade.level or merged[primary.name] or 0
    end
    return merged
end

local function trimName(charinfo)
    local first = charinfo.firstname or ''
    local last = charinfo.lastname or ''
    local name = ('%s %s'):format(first, last):gsub('^%s+', ''):gsub('%s+$', '')
    return name ~= '' and name or 'Desconhecido'
end

local function appendJobEntries(entries, primaryJob, allJobs)
    addSection(entries, 'EMPREGOS')

    local primaryName = primaryJob and primaryJob.name or 'unemployed'
    local listed = {}
    local hasJob = false

    for jobName, gradeLevel in pairs(allJobs or {}) do
        if jobName ~= 'unemployed' then
            local isPrimary = jobName == primaryName
            entries[#entries + 1] = buildJobEntry(jobName, gradeLevel, {
                primary = isPrimary,
                onDuty = isPrimary and primaryJob and primaryJob.onduty or nil,
            })
            listed[jobName] = true
            hasJob = true
        end
    end

    if primaryName ~= 'unemployed' and not listed[primaryName] then
        entries[#entries + 1] = buildJobEntry(
            primaryName,
            primaryJob.grade and primaryJob.grade.level or 0,
            { primary = true, onDuty = primaryJob.onduty }
        )
        hasJob = true
    end

    if not hasJob then
        entries[#entries + 1] = {
            title = 'Desempregado',
            subtitle = 'Sem emprego ativo',
            icon = 'briefcase',
        }
    end
end

local function appendGangEntries(entries, primaryGang, allGangs)
    addSection(entries, 'GANGUES')

    local primaryName = primaryGang and primaryGang.name or 'none'
    local listed = {}
    local hasGang = false

    for gangName, gradeLevel in pairs(allGangs or {}) do
        if gangName ~= 'none' then
            local isPrimary = gangName == primaryName
            entries[#entries + 1] = buildGangEntry(gangName, gradeLevel, { primary = isPrimary })
            listed[gangName] = true
            hasGang = true
        end
    end

    if primaryName ~= 'none' and primaryName ~= '' and not listed[primaryName] then
        entries[#entries + 1] = buildGangEntry(
            primaryName,
            primaryGang.grade and primaryGang.grade.level or 0,
            { primary = true }
        )
        hasGang = true
    end

    if not hasGang then
        entries[#entries + 1] = {
            title = 'Sem gangue',
            subtitle = 'Jogador nao pertence a nenhuma gangue',
            icon = 'users',
        }
    end
end

local function appendVipEntries(entries, source, metadata, offline)
    addSection(entries, 'VIP')

    local vipTiers = collectVipTiers(source, metadata)
    if #vipTiers == 0 then
        entries[#entries + 1] = {
            title = 'Nenhum VIP',
            subtitle = offline and 'Jogador offline (ACE indisponivel)' or 'Jogador sem VIP ativo',
            icon = 'star',
        }
        return
    end

    entries[#entries + 1] = {
        title = vipTiers[1].label,
        subtitle = vipTiers[1].fromMetadata and 'Registrado no personagem' or ('Plano: %s'):format(vipTiers[1].key),
        icon = 'star',
    }

    for i = 2, #vipTiers do
        local tier = vipTiers[i]
        entries[#entries + 1] = {
            title = tier.label,
            subtitle = tier.fromMetadata and 'Registrado no personagem' or ('Plano adicional: %s'):format(tier.key),
            icon = 'star-half-stroke',
        }
    end
end

local function appendExtraAces(entries, source)
    local added = false
    for ace, info in pairs(GroupsConfig.extraAces or {}) do
        if source and hasAce(source, ace) then
            if not added then
                addSection(entries, 'EXTRAS')
                added = true
            end
            entries[#entries + 1] = {
                title = info.label or ace,
                subtitle = info.description or '',
                icon = 'box',
            }
        end
    end
end

local function formatDuration(seconds)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)
    local secs = seconds % 60

    if hours > 0 then
        return ('%dh %02dm %02ds'):format(hours, minutes, secs)
    end
    if minutes > 0 then
        return ('%dm %02ds'):format(minutes, secs)
    end
    return ('%ds'):format(secs)
end

local function formatDateTime(value)
    if not value or value == '' then return 'N/A' end
    if type(value) == 'number' then
        return os.date('%d/%m/%Y %H:%M:%S', value)
    end

    local str = tostring(value)
    local y, m, d, h, min, s = str:match('^(%d%d%d%d)-(%d%d)-(%d%d)[ T](%d%d):(%d%d):(%d%d)')
    if y then
        return ('%s/%s/%s %s:%s:%s'):format(d, m, y, h, min, s)
    end

    return str
end

local function ensureTables()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS domani_admin_login_history (
            id INT AUTO_INCREMENT PRIMARY KEY,
            citizenid VARCHAR(64) NOT NULL,
            server_id INT DEFAULT NULL,
            player_name VARCHAR(128) DEFAULT '',
            login_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            logout_at DATETIME NULL,
            duration_seconds INT NULL,
            INDEX idx_citizenid_login (citizenid, login_at DESC)
        )
    ]])
end

CreateThread(function()
    Wait(1500)
    pcall(ensureTables)
end)

local function resolveCitizenId(arg)
    local asText = tostring(arg or ''):gsub('^%s+', ''):gsub('%s+$', '')
    if asText == '' then return nil, nil, nil end

    local onlineTarget = Helpers.resolveOnlineTarget(nil, asText)
    if onlineTarget then
        return Helpers.getCitizenId(onlineTarget), onlineTarget, Helpers.getCharName(onlineTarget)
    end

    local target = tonumber(asText)
    if target then
        if Helpers.isOnline(target) then
            return Helpers.getCitizenId(target), target, Helpers.getCharName(target)
        end

        local row = MySQL.single.await('SELECT citizenid FROM players WHERE citizenid = ? LIMIT 1', { asText })
        if row then
            return row.citizenid, nil, row.citizenid
        end

        return nil, nil, nil
    end

    local row = MySQL.single.await('SELECT citizenid FROM players WHERE citizenid = ? LIMIT 1', { asText })
    if row then
        return row.citizenid, nil, row.citizenid
    end

    return asText, nil, asText
end

function PlayerInfo.GetGroups(target, playerData)
    local entries = {}
    local player = playerData or Helpers.getPlayer(target)
    if not player then return entries end

    local data = player.PlayerData or player
    local metadata = data.metadata or {}
    local dbJobs, dbGangs = fetchAllGroups(data.citizenid)
    local allJobs = mergeGroupMaps(data.job, data.jobs, dbJobs)
    local allGangs = mergeGroupMaps(data.gang, data.gangs, dbGangs)

    addSection(entries, 'STAFF')
    local staffLevel, rankKey, rankLabel = Permissions.GetStaffRankLevel(target)
    if rankKey then
        entries[#entries + 1] = {
            title = rankLabel,
            subtitle = ('Cargo staff: %s (nivel %s)'):format(rankKey, staffLevel),
            icon = 'user-shield',
        }
    else
        entries[#entries + 1] = {
            title = 'Nenhum cargo staff',
            subtitle = 'Jogador nao faz parte da equipe',
            icon = 'user',
        }
    end

    appendJobEntries(entries, data.job, allJobs)
    appendGangEntries(entries, data.gang, allGangs)
    appendVipEntries(entries, target, metadata, false)
    appendExtraAces(entries, target)

    return entries
end

function PlayerInfo.GetGroupsOffline(citizenid)
    local row = MySQL.single.await(
        'SELECT citizenid, charinfo, job, gang, metadata FROM players WHERE citizenid = ? LIMIT 1',
        { citizenid }
    )
    if not row then return nil end

    local entries = {}
    local job = json.decode(row.job or '{}') or {}
    local gang = json.decode(row.gang or '{}') or {}
    local metadata = json.decode(row.metadata or '{}') or {}
    local charinfo = json.decode(row.charinfo or '{}') or {}
    local dbJobs, dbGangs = fetchAllGroups(citizenid)
    local allJobs = mergeGroupMaps(job, nil, dbJobs)
    local allGangs = mergeGroupMaps(gang, nil, dbGangs)

    addSection(entries, 'STAFF')
    entries[#entries + 1] = {
        title = 'Indisponivel offline',
        subtitle = 'Cargo staff so pode ser consultado com jogador online',
        icon = 'user-shield',
    }

    appendJobEntries(entries, job, allJobs)
    appendGangEntries(entries, gang, allGangs)
    appendVipEntries(entries, nil, metadata, true)
    appendExtraAces(entries, nil)

    return entries, trimName(charinfo)
end

function PlayerInfo.GetLoginHistory(citizenid, limit)
    limit = limit or 15
    return MySQL.query.await(
        [[SELECT
            DATE_FORMAT(login_at, '%d/%m/%Y %H:%i:%s') AS login_at,
            CASE
                WHEN logout_at IS NULL THEN 'Online / em andamento'
                ELSE DATE_FORMAT(logout_at, '%d/%m/%Y %H:%i:%s')
            END AS logout_at,
            CASE
                WHEN logout_at IS NULL THEN TIMESTAMPDIFF(SECOND, login_at, NOW())
                ELSE COALESCE(duration_seconds, TIMESTAMPDIFF(SECOND, login_at, logout_at))
            END AS session_seconds
        FROM domani_admin_login_history
        WHERE citizenid = ?
        ORDER BY login_at DESC
        LIMIT ?]],
        { citizenid, limit }
    ) or {}
end

function PlayerInfo.GetLoginTotalSeconds(citizenid)
    local total = MySQL.scalar.await(
        [[SELECT COALESCE(SUM(
            CASE
                WHEN logout_at IS NULL THEN TIMESTAMPDIFF(SECOND, login_at, NOW())
                ELSE COALESCE(duration_seconds, TIMESTAMPDIFF(SECOND, login_at, logout_at))
            END
        ), 0)
        FROM domani_admin_login_history
        WHERE citizenid = ?]],
        { citizenid }
    )
    return tonumber(total) or 0
end

local function formatDurationHours(seconds)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)
    local secs = seconds % 60

    if hours > 0 then
        return ('%dh %02dm %02ds'):format(hours, minutes, secs)
    end
    if minutes > 0 then
        return ('%dm %02ds'):format(minutes, secs)
    end
    return ('%ds'):format(secs)
end

function PlayerInfo.ShowGroupsPanel(staffSource, arg)
    local citizenid, target, label = resolveCitizenId(arg)
    local entries
    local title

    if target and Helpers.isOnline(target) then
        entries = PlayerInfo.GetGroups(target)
        title = ('Grupos do ID %s (%s)'):format(target, Helpers.getCharName(target))
    elseif citizenid then
        local offlineName
        entries, offlineName = PlayerInfo.GetGroupsOffline(citizenid)
        if not entries then
            Helpers.notify(staffSource, 'Jogador nao encontrado.', 'error')
            return
        end
        title = ('Grupos de %s (%s)'):format(offlineName, citizenid)
    else
        Helpers.notify(staffSource, 'Use /ugroups [ID online] ou /ugroups [CitizenID].', 'error')
        return
    end

    TriggerClientEvent('domani_admin:client:showInfoPanel', staffSource, {
        panelId = 'ugroups',
        title = title,
        entries = entries,
        autoCloseMs = 12000,
    })
end

function PlayerInfo.ShowLoginPanel(staffSource, arg)
    local citizenid, target, label = resolveCitizenId(arg)
    if not citizenid then
        Helpers.notify(staffSource, 'Jogador offline ou ID invalido. Use /listalogin [ID online] ou /listalogin [CitizenID].', 'error')
        return
    end

    label = label or citizenid
    local rows = PlayerInfo.GetLoginHistory(citizenid, 15)
    local entries = {}
    local totalSeconds = PlayerInfo.GetLoginTotalSeconds(citizenid)

    if #rows == 0 then
        entries[#entries + 1] = {
            title = 'Nenhum login registrado',
            subtitle = 'Ainda nao ha historico para este jogador.',
        }
    else
        for i, row in ipairs(rows) do
            local login = row.login_at or 'N/A'
            local logout = row.logout_at or 'N/A'
            local duration = formatDurationHours(row.session_seconds or 0)

            entries[#entries + 1] = {
                session = true,
                title = ('Sessao #%s'):format(i),
                lines = {
                    ('Entrada: %s'):format(login),
                    ('Saida: %s'):format(logout),
                    ('Tempo: %s'):format(duration),
                },
            }
        end

        entries[#entries + 1] = { separator = true, title = 'TOTAL GERAL' }
        entries[#entries + 1] = {
            footer = true,
            title = formatDurationHours(totalSeconds),
            subtitle = 'Tempo total registrado no servidor',
        }
    end

    local title
    if target then
        title = ('Ultimos logins — ID %s (%s)'):format(target, label)
    else
        title = ('Ultimos logins — %s'):format(label)
    end

    TriggerClientEvent('domani_admin:client:showInfoPanel', staffSource, {
        panelId = 'listalogin',
        panelType = 'login',
        title = title,
        entries = entries,
        autoCloseMs = 15000,
    })
end

function PlayerInfo.StartLoginSession(source)
    source = tonumber(source)
    if not source then return end

    local citizenid = Helpers.getCitizenId(source)
    if not citizenid then return end

    local insertId = MySQL.insert.await(
        'INSERT INTO domani_admin_login_history (citizenid, server_id, player_name, login_at) VALUES (?, ?, ?, NOW())',
        { citizenid, source, Helpers.getCharName(source) }
    )

    ActiveLogins[source] = {
        dbId = insertId,
        citizenid = citizenid,
        startedAt = os.time(),
    }
end

function PlayerInfo.CloseLoginSession(source)
    source = tonumber(source)
    local session = ActiveLogins[source]
    if not session then return end

    local duration = math.max(0, os.time() - (session.startedAt or os.time()))
    MySQL.update.await(
        'UPDATE domani_admin_login_history SET logout_at = NOW(), duration_seconds = ? WHERE id = ?',
        { duration, session.dbId }
    )

    ActiveLogins[source] = nil
end

AddEventHandler('QBCore:Server:PlayerLoaded', function(player)
    if not player or player.Offline then return end
    SetTimeout(2000, function()
        PlayerInfo.StartLoginSession(player.PlayerData.source)
    end)
end)

AddEventHandler('playerDropped', function()
    PlayerInfo.CloseLoginSession(source)
end)

AddEventHandler('onResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    SetTimeout(5000, function()
        for _, playerId in ipairs(GetPlayers()) do
            local src = tonumber(playerId)
            if src and Helpers.isOnline(src) and not ActiveLogins[src] then
                PlayerInfo.StartLoginSession(src)
            end
        end
    end)
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for src in pairs(ActiveLogins) do
        PlayerInfo.CloseLoginSession(src)
    end
end)

lib.callback.register('domani_admin:server:getInventoryPanel', function(source)
    local dirty = 0

    if GetResourceState('ox_inventory') == 'started' then
        local ok, result = pcall(function()
            return exports.ox_inventory:Search(source, 'count', 'black_money')
        end)

        if ok and result then
            if type(result) == 'number' then
                dirty = result
            elseif type(result) == 'table' then
                dirty = tonumber(result.black_money) or 0
            end
        end
    end

    return { dirty = dirty }
end)

return PlayerInfo
