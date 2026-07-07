local Helpers = require 'server.helpers'
local Permissions = require 'server.permissions'
local Logs = require 'server.logs'
local Security = require 'server.security'

local Uncuff = {}

local function uncuffTarget(targetSrc, staffSrc, logAction)
    targetSrc = tonumber(targetSrc)
    staffSrc = tonumber(staffSrc)
    if not targetSrc or not Helpers.isOnline(targetSrc) then
        return false, 'Jogador offline.'
    end

    local player = Helpers.getPlayer(targetSrc)
    if not player then
        return false, 'Jogador offline.'
    end

    if not player.PlayerData.metadata.ishandcuffed then
        if staffSrc and targetSrc == staffSrc then
            return false, 'Voce nao esta algemado.'
        end
        return false, 'Este jogador nao esta algemado.'
    end

    if staffSrc and targetSrc ~= staffSrc then
        Security.issueUncuffToken(targetSrc, 8)
    end

    if GetResourceState('qbx_police') == 'started' then
        exports.qbx_police:SetPlayerHandcuffState(targetSrc, false, 'admin_uncuff', staffSrc)
    end

    TriggerClientEvent('police:client:GetCuffed', targetSrc, staffSrc or 0, false, true)
    TriggerClientEvent('domani_admin:client:uncuffVisuals', targetSrc)

    if logAction and staffSrc then
        if targetSrc == staffSrc then
            Helpers.notify(staffSrc, 'Voce foi desalgemado.', 'success')
        else
            Helpers.notify(staffSrc, ('%s foi desalgemado.'):format(Helpers.getCharName(targetSrc)), 'success')
            Helpers.notify(targetSrc, ('Voce foi desalgemado por %s.'):format(Helpers.getCharName(staffSrc)), 'inform')
        end

        Logs.Action('uncuff', 'Desalgemar', staffSrc, targetSrc ~= staffSrc and targetSrc or nil, 'Uncuff aplicado')
    end

    return true
end

function Uncuff.Apply(staffSrc, targetSrc)
    staffSrc = tonumber(staffSrc)
    targetSrc = tonumber(targetSrc)
    if not staffSrc or not targetSrc then
        return false, 'ID invalido.'
    end

    if targetSrc ~= staffSrc and not Permissions.RequireStaffOnTarget(staffSrc, targetSrc) then
        return false, 'Voce nao pode agir sobre este jogador.'
    end

    return uncuffTarget(targetSrc, staffSrc, true)
end

--- Compatibilidade legado: só aceita com token emitido pelo server (staff uncuff).
RegisterNetEvent('domani_admin:server:uncuffLegacy', function()
    local src = source
    if not Security.guardEvent(src, 'uncuffLegacy', 2) then return end
    if not Security.consumeUncuffToken(src) then
        Security.logExploit(src, 'uncuffLegacy sem token staff')
        return
    end
    uncuffTarget(src, src, false)
end)

return Uncuff
