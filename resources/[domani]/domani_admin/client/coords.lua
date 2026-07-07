local function round(n)
    return qbx.math.round(n, 4)
end

RegisterNetEvent('domani_admin:client:copyCoords', function(dataType)
    local coords = GetEntityCoords(cache.ped)
    local x, y, z = round(coords.x), round(coords.y), round(coords.z)
    local h = round(GetEntityHeading(cache.ped))

    local text
    if dataType == 'vec2' then
        text = ('vec2(%s, %s)'):format(x, y)
    elseif dataType == 'vec3' then
        text = ('vec3(%s, %s, %s)'):format(x, y, z)
    elseif dataType == 'vec4' then
        text = ('vec4(%s, %s, %s, %s)'):format(x, y, z, h)
    elseif dataType == 'heading' then
        text = tostring(h)
    else
        return
    end

    lib.setClipboard(text)
    exports.qbx_core:Notify(('Copiado: %s'):format(text), 'success')
end)
