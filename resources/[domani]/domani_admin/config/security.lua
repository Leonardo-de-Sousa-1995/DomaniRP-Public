return {
    --- Após N logs de suspeito na janela, kick automático (0 = desligado)
    dropOnExploitCount = 3,
    exploitWindowSeconds = 120,

    --- Rate limit padrão quando não especificado
    defaultRateLimitSeconds = 2,

    --- Logar exploits no Discord (webhook categoria exploit)
    logExploitsToDiscord = true,

    --- ADV: tamanho máximo do JSON de aparência salva
    maxAdvAppearanceBytes = 65536,

    --- Chamado staff: cooldown entre aberturas (segundos)
    staffCallCooldownSeconds = 30,

    --- Mensagem ao kickar por exploit
    dropMessage = 'Você foi removido da cidade: 3 detecções de atividade suspeita (anti-cheat Domani).',
}
