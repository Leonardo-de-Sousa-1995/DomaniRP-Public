local Helpers = require 'server.helpers'
local Permissions = require 'server.permissions'
local WebhookConfig = require 'config.webhooks'
local SuspectLabels = require 'config.suspects'

local Suspects = {}

local memoryCache = {}
local MAX_MEMORY = 200
local LIST_LIMIT = 100

local function trim(value)
    return tostring(value or ''):gsub('^%s+', ''):gsub('%s+$', '')
end

local function actionLabel(actionKey)
    actionKey = trim(actionKey)
    if actionKey == '' then return 'Atividade suspeita', 'unknown' end

    local labels = SuspectLabels.actions or {}

    if labels[actionKey] then
        return labels[actionKey], actionKey
    end

    if actionKey:find('^client_flag_', 1, false) then
        local flag = actionKey:sub(13)
        local pretty = labels[actionKey]
            or labels[('client_flag_%s'):format(flag)]
            or ('Flag do cliente: %s'):format(flag:gsub('_', ' '))
        return pretty, actionKey
    end

    if actionKey:find('^Rate limit:', 1, false) then
        return 'Limite de requisições excedido', actionKey
    end

    local text = actionKey:gsub('_', ' ')
    if #text > 0 then
        text = text:sub(1, 1):upper() .. text:sub(2)
    end
    return text, actionKey
end

local function detailLabel(key)
    local labels = SuspectLabels.detailLabels or {}
    return labels[key] or tostring(key)
end

local function formatDiscordId(source)
    source = tonumber(source)
    if not source then return '-' end
    for _, id in ipairs(GetPlayerIdentifiers(source --[[@as string]]) or {}) do
        if id:sub(1, 8) == 'discord:' then
            local numeric = id:sub(9)
            if numeric ~= '' then return numeric end
        end
    end
    return '-'
end

local function resolveIdentity(source, details)
    source = tonumber(source)
    details = type(details) == 'table' and details or {}

    local player = source and Helpers.getPlayer(source) or nil
    local citizenid = details.citizenid
    local rpName = nil

    if player and player.PlayerData then
        citizenid = player.PlayerData.citizenid or citizenid
        local charinfo = player.PlayerData.charinfo or {}
        rpName = trim(('%s %s'):format(charinfo.firstname or '', charinfo.lastname or ''))
    end

    if (not citizenid or citizenid == '') and source then
        citizenid = Helpers.getCitizenId(source)
    end

    if (not rpName or rpName == '') and citizenid and citizenid ~= '' then
        local row = MySQL.single.await(
            'SELECT charinfo FROM players WHERE citizenid = ? LIMIT 1',
            { citizenid }
        )
        if row and row.charinfo then
            local ok, charinfo = pcall(json.decode, row.charinfo)
            if ok and type(charinfo) == 'table' then
                rpName = trim(('%s %s'):format(charinfo.firstname or '', charinfo.lastname or ''))
            end
        end
    end

    if not rpName or rpName == '' then
        rpName = source and Helpers.getCharName(source) or 'Desconhecido'
    end

    if not citizenid or citizenid == '' then
        citizenid = '-'
    end

    return rpName, citizenid
end

local function playerLicense(source)
    source = tonumber(source)
    if not source then return nil end
    for _, id in ipairs(GetPlayerIdentifiers(source --[[@as string]]) or {}) do
        if id:sub(1, 8) == 'license:' then return id end
    end
    return nil
end

local function playerDiscord(source)
    source = tonumber(source)
    if not source then return nil end
    for _, id in ipairs(GetPlayerIdentifiers(source --[[@as string]]) or {}) do
        if id:sub(1, 8) == 'discord:' then return id end
    end
    return nil
end

local function getGangSnapshot(source)
    local player = Helpers.getPlayer(source)
    if not player then return 'Nenhuma', 'none', '-' end
    local gang = player.PlayerData.gang or {}
    local label = gang.label or gang.name or 'Nenhuma'
    local grade = gang.grade and (gang.grade.name or tostring(gang.grade.level or 0)) or '-'
    return label, gang.name or 'none', grade
end

local function isPlayerBanned(source)
    source = tonumber(source)
    if not source or GetPlayerPing(source) <= 0 then return false end

    local license = playerLicense(source)
    local discord = playerDiscord(source)
    local citizenid = Helpers.getCitizenId(source)

    if license then
        local row = MySQL.single.await(
            'SELECT id FROM bans WHERE license = ? AND (expire = 0 OR expire > UNIX_TIMESTAMP()) LIMIT 1',
            { license }
        )
        if row then return true end

        local adminBan = MySQL.single.await(
            [[SELECT id FROM domani_punishments
              WHERE punishment_type = 'ban' AND target_license = ? AND active = 1 LIMIT 1]],
            { license }
        )
        if adminBan then return true end
    end

    if discord then
        local row = MySQL.single.await(
            'SELECT id FROM bans WHERE discord = ? AND (expire = 0 OR expire > UNIX_TIMESTAMP()) LIMIT 1',
            { discord }
        )
        if row then return true end
    end

    if citizenid and citizenid ~= '' then
        local adminBan = MySQL.single.await(
            [[SELECT id FROM domani_punishments
              WHERE punishment_type = 'ban' AND target_citizenid = ? AND active = 1 LIMIT 1]],
            { citizenid }
        )
        if adminBan then return true end
    end

    return false
end

local function buildSnapshot(source, action, details)
    source = tonumber(source)
    action = tostring(action or 'Atividade suspeita')
    details = type(details) == 'table' and details or {}

    local actionPretty, actionKey = actionLabel(action)
    local name, citizenid = resolveIdentity(source, details)
    local jobLabel, jobName, jobGrade = Helpers.getJobLabel(source)
    local gangLabel, gangName, gangGrade = getGangSnapshot(source)
    local staffLevel, _, staffRankLabel = Permissions.GetStaffRankLevel(source)
    local staffLabel = staffLevel > 0 and (staffRankLabel or 'Staff') or 'NÃO'
    local discord = formatDiscordId(source)
    local banned = isPlayerBanned(source)
    local online = source and GetPlayerPing(source) > 0

    local jobGang = jobLabel
    if gangName and gangName ~= 'none' and gangName ~= '' then
        jobGang = ('%s / %s'):format(jobLabel, gangLabel)
    end

    return {
        source = source or 0,
        citizenid = citizenid,
        name = name,
        discord = discord,
        action = actionKey,
        actionLabel = actionPretty,
        actionDisplay = ('%s\n`%s`'):format(actionPretty, actionKey),
        jobLabel = jobLabel,
        gangLabel = gangLabel,
        jobGang = jobGang,
        staffLabel = staffLabel,
        banned = banned,
        online = online,
        details = details,
        timestamp = os.time(),
        datetime = os.date('%d/%m/%Y %H:%M:%S'),
    }
end

local function parseCreatedAt(createdAt)
    if createdAt == nil or createdAt == '' then return os.time(), '-' end

    if type(createdAt) == 'number' then
        local ts = createdAt
        if ts > 10000000000 then ts = math.floor(ts / 1000) end
        return ts, os.date('%d/%m/%Y %H:%M:%S', ts)
    end

    if type(createdAt) == 'string' then
        local y, m, d, h, min, s = createdAt:match('(%d+)-(%d+)-(%d+)[ T](%d+):(%d+):(%d+)')
        if y then
            local ts = os.time({
                year = tonumber(y),
                month = tonumber(m),
                day = tonumber(d),
                hour = tonumber(h),
                min = tonumber(min),
                sec = tonumber(s),
            })
            return ts, ('%s/%s/%s %s:%s:%s'):format(d, m, y, h, min, s)
        end
        return os.time(), createdAt
    end

    return os.time(), '-'
end

local function ensureTable()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS domani_suspects (
            id INT AUTO_INCREMENT PRIMARY KEY,
            source INT NOT NULL DEFAULT 0,
            citizenid VARCHAR(64) DEFAULT '',
            name VARCHAR(128) DEFAULT '',
            discord VARCHAR(80) DEFAULT '',
            action_label VARCHAR(255) NOT NULL,
            job_label VARCHAR(80) DEFAULT '',
            gang_label VARCHAR(80) DEFAULT '',
            staff_label VARCHAR(40) DEFAULT 'NÃO',
            banned TINYINT(1) NOT NULL DEFAULT 0,
            details LONGTEXT,
            created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            INDEX idx_source (source),
            INDEX idx_citizenid (citizenid),
            INDEX idx_created (created_at)
        )
    ]])
end

local function pushMemory(entry)
    table.insert(memoryCache, 1, entry)
    if #memoryCache > MAX_MEMORY then
        table.remove(memoryCache)
    end
end

local function notifyOnlineStaff(entry)
    for _, src in ipairs(GetPlayers()) do
        src = tonumber(src)
        if src and Permissions.IsStaffMember(src) then
            TriggerClientEvent('domani_staffpanel:client:suspectAlert', src, {
                name = entry.name,
                citizenid = entry.citizenid,
                source = entry.source,
                action = entry.actionLabel or entry.action,
                actionKey = entry.action,
            })
        end
    end
end

local function sendSuspectWebhook(entry)
    local fields = {
        { name = 'Nome (personagem)', value = entry.name or '-', inline = true },
        { name = 'ID (CitizenID)', value = entry.citizenid or '-', inline = true },
        { name = 'Source (servidor)', value = tostring(entry.source or '-'), inline = true },
        { name = 'Discord ID', value = entry.discord or '-', inline = true },
        { name = 'Job / Gang', value = entry.jobGang or '-', inline = false },
        { name = 'Staff', value = entry.staffLabel or 'NÃO', inline = true },
        { name = 'Banido', value = entry.banned and 'SIM' or 'NÃO', inline = true },
        { name = 'Ação suspeita', value = entry.actionDisplay or entry.actionLabel or entry.action or '-', inline = false },
        { name = 'Data / Hora', value = entry.datetime or '-', inline = false },
    }

    if type(entry.details) == 'table' then
        for key, value in pairs(entry.details) do
            fields[#fields + 1] = {
                name = detailLabel(key),
                value = tostring(value),
                inline = true,
            }
        end
    end

    local url = WebhookConfig.webhooks.suspeito
    if not url or url == '' then
        url = WebhookConfig.webhooks.exploit
    end
    if not url or url == '' then
        url = WebhookConfig.webhooks.default
    end
    if not url or url == '' then return end

    local color = (WebhookConfig.colors or {}).danger or 15158332

    PerformHttpRequest(url, function() end, 'POST', json.encode({
        username = WebhookConfig.botName or 'Domani Logs',
        embeds = {{
            title = '⚠️ Suspeito detectado',
            color = color,
            fields = fields,
            footer = { text = WebhookConfig.serverName or 'Domani Roleplay' },
        }},
    }), { ['Content-Type'] = 'application/json' })
end

function Suspects.report(source, action, details)
    source = tonumber(source)
    action = trim(action)
    if action == '' then action = 'Atividade suspeita' end

    local snapshot = buildSnapshot(source, action, details)
    local insertId = nil

    local ok, err = pcall(function()
        insertId = MySQL.insert.await([[
            INSERT INTO domani_suspects
            (source, citizenid, name, discord, action_label, job_label, gang_label, staff_label, banned, details)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ]], {
            snapshot.source,
            snapshot.citizenid,
            snapshot.name,
            snapshot.discord,
            snapshot.action,
            snapshot.jobLabel,
            snapshot.gangLabel,
            snapshot.staffLabel,
            snapshot.banned and 1 or 0,
            json.encode(snapshot.details),
        })
    end)

    if not ok then
        print(('[domani_admin][SUSPECTS] Falha ao salvar: %s'):format(tostring(err)))
    end

    snapshot.id = insertId or ('mem-%s'):format(os.time())
    pushMemory(snapshot)

    sendSuspectWebhook(snapshot)
    notifyOnlineStaff(snapshot)

    TriggerEvent('domani_admin:suspects:registered', snapshot)

    print(('[domani_admin][SUSPEITO] src=%s cid=%s action=%s'):format(
        tostring(snapshot.source),
        tostring(snapshot.citizenid),
        snapshot.action
    ))

    return snapshot
end

function Suspects.getRecent(limit)
    limit = math.min(tonumber(limit) or LIST_LIMIT, MAX_MEMORY)

    if #memoryCache > 0 then
        local rows = {}
        for i = 1, math.min(limit, #memoryCache) do
            rows[#rows + 1] = memoryCache[i]
        end
        return rows
    end

    local dbRows = MySQL.query.await([[
        SELECT id, source, citizenid, name, discord, action_label, job_label, gang_label,
               staff_label, banned, created_at
        FROM domani_suspects
        ORDER BY id DESC
        LIMIT ?
    ]], { limit }) or {}

    local rows = {}
    for _, row in ipairs(dbRows) do
        local jobGang = row.job_label or '-'
        if row.gang_label and row.gang_label ~= '' and row.gang_label ~= 'Nenhuma' and row.gang_label ~= 'none' then
            jobGang = ('%s / %s'):format(row.job_label or '-', row.gang_label)
        end

        local timestamp, datetime = parseCreatedAt(row.created_at)

        local pretty, key = actionLabel(row.action_label or '-')

        rows[#rows + 1] = {
            id = row.id,
            source = tonumber(row.source) or 0,
            citizenid = row.citizenid or '-',
            name = row.name or '-',
            discord = row.discord or '-',
            action = key,
            actionLabel = pretty,
            actionDisplay = ('%s\n`%s`'):format(pretty, key),
            jobGang = jobGang,
            staffLabel = row.staff_label or 'NÃO',
            banned = tonumber(row.banned or 0) == 1,
            online = tonumber(row.source) and GetPlayerPing(tonumber(row.source)) > 0,
            timestamp = timestamp,
            datetime = datetime,
        }
    end

    return rows
end

function Suspects.markBanned(sourceOrCitizenid)
    local source = tonumber(sourceOrCitizenid)
    local citizenid = nil

    if source and GetPlayerPing(source) > 0 then
        citizenid = Helpers.getCitizenId(source)
    else
        citizenid = tostring(sourceOrCitizenid or '')
    end

    if citizenid and citizenid ~= '' then
        MySQL.update.await('UPDATE domani_suspects SET banned = 1 WHERE citizenid = ? AND banned = 0', { citizenid })
    end

    if source then
        MySQL.update.await('UPDATE domani_suspects SET banned = 1 WHERE source = ? AND banned = 0', { source })
    end

    for _, entry in ipairs(memoryCache) do
        if (source and entry.source == source) or (citizenid and entry.citizenid == citizenid) then
            entry.banned = true
        end
    end
end

CreateThread(function()
    ensureTable()
    local rows = Suspects.getRecent(MAX_MEMORY)
    memoryCache = rows
end)

exports('ReportSuspect', Suspects.report)
exports('GetSuspects', Suspects.getRecent)
exports('MarkSuspectBanned', Suspects.markBanned)

return Suspects
