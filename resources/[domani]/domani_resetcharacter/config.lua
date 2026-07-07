Config = {}

Config.Framework = 'auto'

Config.MinStaffRank = 'master'
Config.RequireStaffMode = true

Config.AdminAce = 'command.resetcharacter'

--- Tempo (segundos) que a flag de creator permanece válida.
Config.CreatorFlagDuration = 600 -- 10 minutos

--- Evento/cliente alternativo para abrir creator de outro resource.
--- Se nil, usa illenium-appearance via startPlayerCustomization.
Config.CreatorEvent = 'illenium-appearance:client'
Config.CreatorType = 'creator'

--- Sequências custom (ex: 'meu_resource:client:OpenCreator'). Deixe nil para padrão Domani.
Config.CustomCreatorClientEvent = nil

Config.Webhook = ''

--- Seções do creator ao resetar (aparência completa; não mexe em job/gang/dinheiro).
Config.CreatorSections = {
    Ped = true,
    HeadBlend = true,
    FaceFeatures = true,
    HeadOverlays = true,
    Components = true,
    Props = true,
    Tattoos = true,
}

Config.Notify = {
    adminSuccess = 'Creator liberado para o jogador.',
    adminError = 'Não foi possível liberar o creator.',
    targetOpened = 'Um administrador liberou a refação do seu personagem.',
    targetSaved = 'Sua aparência foi salva com sucesso.',
    targetCancelled = 'Refação de personagem cancelada.',
    noPermission = 'Você não tem permissão para usar este comando (Master+).',
    staffModeRequired = 'Ative o /modostaff antes de usar este comando.',
    playerOffline = 'Jogador não encontrado ou offline.',
    creatorExpired = 'O tempo para refazer o personagem expirou.',
    creatorNotAllowed = 'Você não está autorizado a abrir o creator.',
}
