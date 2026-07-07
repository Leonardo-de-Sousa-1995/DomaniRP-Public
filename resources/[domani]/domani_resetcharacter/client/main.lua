local function buildCreatorConfig()
    return {
        ped = Config.CreatorSections.Ped,
        headBlend = Config.CreatorSections.HeadBlend,
        faceFeatures = Config.CreatorSections.FaceFeatures,
        headOverlays = Config.CreatorSections.HeadOverlays,
        components = Config.CreatorSections.Components,
        props = Config.CreatorSections.Props,
        tattoos = Config.CreatorSections.Tattoos,
        enableExit = false,
        shopType = Config.CreatorType or 'creator',
        isCreator = true,
    }
end

local function openIlleniumCreator()
    TriggerServerEvent('illenium-appearance:server:ChangeRoutingBucket')

    exports['illenium-appearance']:startPlayerCustomization(function(appearance)
        TriggerServerEvent('illenium-appearance:server:ResetRoutingBucket')

        if appearance then
            TriggerServerEvent('domani_resetcharacter:server:saveAppearance', appearance)
        else
            TriggerServerEvent('domani_resetcharacter:server:creatorCancelled')
        end
    end, buildCreatorConfig())
end

RegisterNetEvent('domani_resetcharacter:client:openCreator', function()
    local allowed = lib.callback.await('domani_resetcharacter:server:verifyCreator', false)
    if not allowed then
        lib.notify({
            title = 'Reset Personagem',
            description = Config.Notify.creatorNotAllowed,
            type = 'error',
        })
        return
    end

    if GetResourceState('illenium-appearance') ~= 'started' then
        lib.notify({
            title = 'Reset Personagem',
            description = 'illenium-appearance não está disponível.',
            type = 'error',
        })
        TriggerServerEvent('domani_resetcharacter:server:creatorCancelled')
        return
    end

    openIlleniumCreator()
end)

RegisterNetEvent('domani_resetcharacter:client:applySaved', function(appearance)
    if GetResourceState('illenium-appearance') ~= 'started' or type(appearance) ~= 'table' then return end
    exports['illenium-appearance']:setPlayerAppearance(appearance)
end)
