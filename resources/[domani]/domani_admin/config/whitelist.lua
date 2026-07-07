return {
    enabled = false, -- Desligado junto com qbx_core whitelist (servidor aberto)

    --- ACE verificado pelo qbx_core (permissions.cfg: group.whitelisted)
    acePermission = 'domani.wl',
    principalGroup = 'group.whitelisted',

    --- Link exibido na tela de conexao (fallback: convar qbx:discordLink)
    discordLink = GetConvar('qbx:discordLink', 'discord.gg/qbox'),

    --- Staff com cargo Domani entra sem estar na whitelist
    staffBypass = true,
}
