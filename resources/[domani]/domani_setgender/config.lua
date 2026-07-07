Config = {}

--- Framework: 'auto' | 'qbox' | 'qbcore' | 'vrp'
Config.Framework = 'auto'

--- Cargo mínimo (herança Domani: master, senior, coo, ceo).
Config.MinStaffRank = 'master'

--- Exige /modostaff ativo (metadata.optin).
Config.RequireStaffMode = true

--- Permissão ACE alternativa (opcional; ainda exige modostaff via domani_admin).
Config.AdminAce = 'command.setgender'

--- Webhook Discord opcional (string vazia = desativado).
Config.Webhook = ''

Config.Models = {
    male = 'mp_m_freemode_01',
    female = 'mp_f_freemode_01',
}

--- Roupa/aparência básica aplicada após troca (evita ped invisível/bugado).
--- Compatível com formato illenium-appearance.
Config.DefaultClothes = {
    Male = {
        Components = {
            { component_id = 0, drawable = 0, texture = 0 },
            { component_id = 1, drawable = 0, texture = 0 },
            { component_id = 2, drawable = 0, texture = 0 },
            { component_id = 3, drawable = 0, texture = 0 },
            { component_id = 4, drawable = 0, texture = 0 },
            { component_id = 5, drawable = 0, texture = 0 },
            { component_id = 6, drawable = 0, texture = 0 },
            { component_id = 7, drawable = 0, texture = 0 },
            { component_id = 8, drawable = 0, texture = 0 },
            { component_id = 9, drawable = 0, texture = 0 },
            { component_id = 10, drawable = 0, texture = 0 },
            { component_id = 11, drawable = 0, texture = 0 },
        },
        Props = {
            { prop_id = 0, drawable = -1, texture = -1 },
            { prop_id = 1, drawable = -1, texture = -1 },
            { prop_id = 2, drawable = -1, texture = -1 },
            { prop_id = 6, drawable = -1, texture = -1 },
            { prop_id = 7, drawable = -1, texture = -1 },
        },
        Hair = { color = 0, highlight = 0, style = 0, texture = 0 },
    },
    Female = {
        Components = {
            { component_id = 0, drawable = 0, texture = 0 },
            { component_id = 1, drawable = 0, texture = 0 },
            { component_id = 2, drawable = 0, texture = 0 },
            { component_id = 3, drawable = 0, texture = 0 },
            { component_id = 4, drawable = 0, texture = 0 },
            { component_id = 5, drawable = 0, texture = 0 },
            { component_id = 6, drawable = 0, texture = 0 },
            { component_id = 7, drawable = 0, texture = 0 },
            { component_id = 8, drawable = 0, texture = 0 },
            { component_id = 9, drawable = 0, texture = 0 },
            { component_id = 10, drawable = 0, texture = 0 },
            { component_id = 11, drawable = 0, texture = 0 },
        },
        Props = {
            { prop_id = 0, drawable = -1, texture = -1 },
            { prop_id = 1, drawable = -1, texture = -1 },
            { prop_id = 2, drawable = -1, texture = -1 },
            { prop_id = 6, drawable = -1, texture = -1 },
            { prop_id = 7, drawable = -1, texture = -1 },
        },
        Hair = { color = 0, highlight = 0, style = 0, texture = 0 },
    },
}

Config.Notify = {
    targetFemale = 'Seu personagem foi alterado para feminino.',
    targetMale = 'Seu personagem foi alterado para masculino.',
    adminSuccess = 'Sexo do jogador alterado com sucesso.',
    adminError = 'Não foi possível alterar o sexo do jogador.',
    noPermission = 'Você não tem permissão para usar este comando (Master+).',
    staffModeRequired = 'Ative o /modostaff antes de usar este comando.',
    playerOffline = 'Jogador não encontrado ou offline.',
    invalidSex = 'Sexo inválido. Use m ou f.',
}
