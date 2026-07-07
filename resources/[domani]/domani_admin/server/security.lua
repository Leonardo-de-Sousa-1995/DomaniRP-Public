local Logs = require 'server.logs'
local SecConfig = require 'config.security'
local Suspects = require 'server.suspects'
local Permissions = require 'server.permissions'
local Helpers = require 'server.helpers'

local Security = {}

local rateLimits = {}
local exploitScores = {}
local uncuffTokens = {}

local function exploitKey(source)
    return tonumber(source)
end

function Security.requirePlayer(source)
    source = tonumber(source)
    if not source or GetPlayerPing(source) <= 0 then return nil end
    return Helpers.getPlayer(source)
end

function Security.checkRateLimit(source, key, seconds)
    source = tonumber(source)
    key = tostring(key or 'default')
    if not source then return false end

    seconds = tonumber(seconds) or SecConfig.defaultRateLimitSeconds or 2
    local id = ('%s:%s'):format(source, key)
    local now = os.time()
    local last = rateLimits[id]

    if last and (now - last) < seconds then
        return false
    end

    rateLimits[id] = now
    return true
end

function Security.logExploit(source, reason, details)
    source = tonumber(source)
    reason = tostring(reason or 'Evento inválido')
    details = type(details) == 'table' and details or {}

    print(('[domani_admin][EXPLOIT] src=%s reason=%s data=%s'):format(
        tostring(source or '?'),
        reason,
        json.encode(details)
    ))

    local movementLike = reason == 'movement_anomaly'
        or reason:find('^client_flag_', 1, false) ~= nil
        or reason:find('^combat_', 1, false) ~= nil
        or reason:find('^godmode_', 1, false) ~= nil
    if source and movementLike then
        local godmodeLike = reason:find('godmode', 1, true) ~= nil
            or reason:find('^client_flag_', 1, false) ~= nil
        if godmodeLike and Permissions.IsStaffMember(source) then
            exploitScores[source] = nil
            return
        end
        if Permissions.IsStaffOptin(source) then
            exploitScores[source] = nil
            return
        end
    end

    local detailFields = {}
    for k, v in pairs(details) do
        detailFields[#detailFields + 1] = { name = tostring(k), value = tostring(v), inline = true }
    end

    Logs.StaffAction({
        category = 'exploit',
        title = 'Tentativa de exploit',
        action = reason,
        staffSrc = source,
        details = details,
        color = 'danger',
    })

    Suspects.report(source, reason, details)

    if not source then return end

    local now = os.time()
    local window = SecConfig.exploitWindowSeconds or 120
    local entry = exploitScores[source]

    if not entry or (now - entry.firstAt) > window then
        exploitScores[source] = { count = 1, firstAt = now }
    else
        entry.count = entry.count + 1
    end

    local maxHits = tonumber(SecConfig.dropOnExploitCount) or 0
    if maxHits > 0 and exploitScores[source].count >= maxHits then
        exploitScores[source] = nil
        DropPlayer(tostring(source), SecConfig.dropMessage or 'Atividade suspeita detectada.')
    end
end

--- Rate limit com log automático se bloqueado
function Security.guardEvent(source, key, seconds)
    if Security.checkRateLimit(source, key, seconds) then
        return true
    end

    local keyStr = tostring(key or '')
    local isStaffPanel = keyStr:find('^staffpanel:', 1, false) ~= nil
    if isStaffPanel and source and Permissions.IsStaffMember(source) then
        return false
    end

    Security.logExploit(source, ('Rate limit: %s'):format(key))
    return false
end

function Security.issueUncuffToken(targetSrc, ttlSeconds)
    targetSrc = tonumber(targetSrc)
    if not targetSrc then return end
    uncuffTokens[targetSrc] = os.time() + (ttlSeconds or 8)
end

function Security.consumeUncuffToken(targetSrc)
    targetSrc = tonumber(targetSrc)
    if not targetSrc then return false end

    local expires = uncuffTokens[targetSrc]
    uncuffTokens[targetSrc] = nil
    if not expires or os.time() > expires then
        return false
    end
    return true
end

function Security.clearPlayer(source)
    source = tonumber(source)
    if not source then return end

    exploitScores[source] = nil
    uncuffTokens[source] = nil

    for id in pairs(rateLimits) do
        if id:find('^' .. source .. ':') then
            rateLimits[id] = nil
        end
    end
end

AddEventHandler('playerDropped', function()
    Security.clearPlayer(source)
end)

exports('CheckRateLimit', Security.checkRateLimit)
exports('GuardEvent', Security.guardEvent)
exports('LogExploit', Security.logExploit)
exports('RequirePlayer', Security.requirePlayer)

return Security
