local Helpers = require 'server.helpers'
local Permissions = require 'server.permissions'
local WebhookConfig = require 'config.webhooks'

pcall(function()
    local localCfg = require 'config.webhooks.local'
    if type(localCfg) == 'table' and type(localCfg.webhooks) == 'table' then
        for key, url in pairs(localCfg.webhooks) do
            if url and url ~= '' then
                WebhookConfig.webhooks[key] = url
            end
        end
    end
end)

local Logs = {}
local MAX_HISTORY = 200
Logs._history = {}

local function webhookUrl(category)
    category = category or 'default'
    local url = WebhookConfig.webhooks[category]
    if url and url ~= '' then return url end
    return WebhookConfig.webhooks.default ~= '' and WebhookConfig.webhooks.default or nil
end

local function field(name, value, inline)
    return {
        name = name,
        value = tostring(value or '-'),
        inline = inline == true,
    }
end

local function actorSnapshot(source)
    source = tonumber(source)
    if not source then return nil end

    local _, rank, label = Permissions.GetStaffRankLevel(source)
    return {
        source = source,
        name = Helpers.getCharName(source),
        citizenid = Helpers.getCitizenId(source) or '-',
        rank = label or rank or '-',
        discord = Helpers.getDiscord(source),
    }
end

local function targetSnapshot(target)
    target = tonumber(target)
    if not target then return nil end

    return {
        source = target,
        name = Helpers.getCharName(target),
        citizenid = Helpers.getCitizenId(target) or '-',
        discord = Helpers.getDiscord(target),
    }
end

local function actorFields(source)
    local snap = actorSnapshot(source)
    if not snap then return {} end

    return {
        field('Executor', snap.name),
        field('ID Executor', snap.source, true),
        field('CitizenID Executor', snap.citizenid, true),
        field('Cargo Executor', snap.rank, true),
        field('Discord Executor', snap.discord, true),
    }
end

local function targetFields(target)
    local snap = targetSnapshot(target)
    if not snap then return {} end

    return {
        field('Alvo', snap.name),
        field('ID Alvo', snap.source, true),
        field('CitizenID Alvo', snap.citizenid, true),
        field('Discord Alvo', snap.discord, true),
    }
end

local function pushHistory(entry)
    table.insert(Logs._history, 1, entry)
    if #Logs._history > MAX_HISTORY then
        table.remove(Logs._history)
    end
end

function Logs.GetRecent(limit)
    limit = math.min(tonumber(limit) or 50, MAX_HISTORY)
    local rows = {}
    for i = 1, math.min(limit, #Logs._history) do
        rows[#rows + 1] = Logs._history[i]
    end
    return rows
end

function Logs.Send(category, title, staffSrc, targetSrc, extraFields, colorKey)
    local url = webhookUrl(category)
    if not url then return end

    staffSrc = tonumber(staffSrc)
    local fields = {
        field('Data/Hora', os.date('%d/%m/%Y %H:%M:%S')),
    }

    if staffSrc then
        for i = 1, #actorFields(staffSrc) do
            fields[#fields + 1] = actorFields(staffSrc)[i]
        end
    end

    if targetSrc then
        for i = 1, #targetFields(targetSrc) do
            fields[#fields + 1] = targetFields(targetSrc)[i]
        end
    end

    if extraFields then
        for _, f in ipairs(extraFields) do
            fields[#fields + 1] = f
        end
    end

    local colors = WebhookConfig.colors or {}
    local color = colors[colorKey or 'staff'] or colors.staff or 3447003

    PerformHttpRequest(url, function() end, 'POST', json.encode({
        username = WebhookConfig.botName or 'Domani Logs',
        embeds = {{
            title = title,
            color = color,
            fields = fields,
            footer = { text = WebhookConfig.serverName or 'Domani Roleplay' },
        }},
    }), { ['Content-Type'] = 'application/json' })
end

function Logs.Action(category, title, staffSrc, targetSrc, actionText, details, colorKey)
    Logs.StaffAction({
        category = category,
        title = title,
        action = actionText,
        staffSrc = staffSrc,
        targetSrc = targetSrc,
        details = details,
        color = colorKey,
    })
end

--- Log padronizado: executor, alvo, acao, embed Discord e historico interno.
---@param opts table
function Logs.StaffAction(opts)
    if type(opts) ~= 'table' then return end

    local staffSrc = tonumber(opts.staffSrc)
    local targetSrc = tonumber(opts.targetSrc)
    local details = opts.details or {}
    local actionText = tostring(opts.action or 'Acao staff')

    local extra = {
        field('Acao', actionText, false),
    }

    for key, value in pairs(details) do
        extra[#extra + 1] = field(key, value)
    end

    local entry = {
        id = ('%s-%s'):format(os.time(), math.random(1000, 9999)),
        timestamp = os.time(),
        datetime = os.date('%d/%m/%Y %H:%M:%S'),
        category = opts.category or 'default',
        title = opts.title or 'Acao Staff',
        action = actionText,
        executor = actorSnapshot(staffSrc),
        target = targetSnapshot(targetSrc),
        details = details,
    }

    pushHistory(entry)
    TriggerEvent('domani_admin:logs:staffAction', entry)

    Logs.Send(opts.category or 'default', opts.title or 'Acao Staff', staffSrc, targetSrc, extra, opts.color or 'staff')

    if opts.notifyStaff and staffSrc then
        Helpers.notify(staffSrc, opts.notifyStaff, opts.notifyStaffType or 'success')
    end

    if opts.notifyTarget and targetSrc then
        Helpers.notify(targetSrc, opts.notifyTarget, opts.notifyTargetType or 'inform')
    end

    return entry
end

exports('LogAction', Logs.Action)
exports('StaffAction', Logs.StaffAction)
exports('SendLog', Logs.Send)
exports('GetRecentLogs', Logs.GetRecent)

return Logs
