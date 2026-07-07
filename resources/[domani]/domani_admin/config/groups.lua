--[[
    Catalogo de grupos exibidos no /ugroups.
    VIP: adicione os ACEs usados no servidor (group.vip_ouro, vip, etc.).
]]
return {
    --- VIPs do maior para o menor (mostra o mais alto; lista extras se houver mais de um)
    vipTiers = {
        { key = 'vip_diamante', label = 'VIP Diamante', level = 5 },
        { key = 'vip_ouro', label = 'VIP Ouro', level = 4 },
        { key = 'vip_prata', label = 'VIP Prata', level = 3 },
        { key = 'vip_bronze', label = 'VIP Bronze', level = 2 },
        { key = 'vip', label = 'VIP', level = 1 },
    },

    --- Campos em metadata do personagem que indicam VIP
    vipMetadataKeys = {
        vip = true,
        viplevel = true,
        vip_level = true,
        vipTier = true,
        isvip = true,
    },

    --- Permissoes extras (ACE) exibidas no final
    extraAces = {
        mochilastaff = {
            label = 'Mochila Staff',
            description = 'Inventario ampliado (25.000 kg)',
        },
    },
}
