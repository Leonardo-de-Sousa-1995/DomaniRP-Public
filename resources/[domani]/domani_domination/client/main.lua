local insideZones = {}

---@param coords vector3
---@param zone table
---@return boolean
local function isInsideZone(coords, zone)
    return #(coords - zone.coords) <= zone.radius
end

--- Cria blips das zonas configuradas.
CreateThread(function()
    for _, zone in ipairs(Config.Zones) do
        local blipCfg = zone.blip
        if blipCfg and blipCfg.enabled then
            local blip = AddBlipForCoord(zone.coords.x, zone.coords.y, zone.coords.z)
            SetBlipSprite(blip, blipCfg.sprite or 437)
            SetBlipDisplay(blip, 4)
            SetBlipScale(blip, blipCfg.scale or 0.85)
            SetBlipColour(blip, blipCfg.color or 1)
            SetBlipAsShortRange(blip, true)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentString(blipCfg.label or ('Dominação — ' .. zone.name))
            EndTextCommandSetBlipName(blip)
        end
    end
end)

--- Notificação local ao entrar/sair da área (UX — não afeta lógica server).
---@param message string
---@param ntype? string
local function notifyLocal(message, ntype)
    if GetResourceState('ox_lib') == 'started' then
        lib.notify({
            title = 'Dominação',
            description = message,
            type = ntype == 'error' and 'error' or 'inform',
            duration = 6000,
        })
        return
    end

    TriggerEvent('chat:addMessage', {
        color = { 160, 32, 240 },
        multiline = true,
        args = { 'Dominação', message },
    })
end

--- Marker + detecção de entrada/saída.
CreateThread(function()
    while true do
        local sleep = 1000
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)

        for _, zone in ipairs(Config.Zones) do
            local dist = #(coords - zone.coords)
            local inside = dist <= zone.radius
            local wasInside = insideZones[zone.id] == true

            if inside and not wasInside then
                insideZones[zone.id] = true
                notifyLocal('Você entrou em uma área de dominação.')
            elseif not inside and wasInside then
                insideZones[zone.id] = false
                notifyLocal('Você saiu da área de dominação.')
            end

            local markerCfg = zone.marker
            if markerCfg and markerCfg.enabled then
                local drawDistance = markerCfg.drawDistance or 150.0
                if dist <= drawDistance then
                    sleep = 0
                    local color = markerCfg.color or { r = 160, g = 32, b = 240, a = 90 }
                    local scale = markerCfg.scale or vector3(zone.radius * 2.0, zone.radius * 2.0, 4.0)
                    DrawMarker(
                        markerCfg.type or 1,
                        zone.coords.x, zone.coords.y, zone.coords.z - 1.0,
                        0.0, 0.0, 0.0,
                        0.0, 0.0, 0.0,
                        scale.x, scale.y, scale.z,
                        color.r, color.g, color.b, color.a,
                        false, false, 2, false, nil, nil, false
                    )
                end
            end
        end

        Wait(sleep)
    end
end)
