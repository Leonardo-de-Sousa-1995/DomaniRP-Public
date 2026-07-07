--[[
    CitizenID fixo e numerico — Domani RP.
    IDs baixos (1-999) reservados para venda/comercializacao.
    Novos personagens recebem ID automatico a partir de minAutoId.
]]
return {
    menuTitle = 'TROCAR CITIZENID DOMANI',
    minObservationLength = 3,

    --- IDs comerciais / reservados (1 ate maxReservedId)
    maxReservedId = 999,

    --- Primeiro ID atribuido automaticamente na criacao de personagem
    minAutoId = 1000,

    minId = 1,
    maxId = 9999999,

    --- Apenas numeros (sem letras)
    numericOnly = true,

    --- Tabelas/colunas atualizadas ao trocar CitizenID (sem FK CASCADE)
    migrateTables = {
        { table = 'playerskins', column = 'citizenid' },
        { table = 'player_outfits', column = 'citizenid' },
        { table = 'player_mails', column = 'citizenid' },
        { table = 'ox_inventory', column = 'owner' },

        { table = 'domani_punishments', column = 'target_citizenid' },
        { table = 'domani_punishments', column = 'staff_citizenid' },
        { table = 'domani_admin_login_history', column = 'citizenid' },

        { table = 'qbx_dashboard_player_sessions', column = 'citizenid' },
        { table = 'domani_staff_calls_qbox', column = 'requester_citizenid' },
        { table = 'domani_staff_calls_qbox', column = 'staff_citizenid' },
        { table = 'domani_staff_call_reviews_qbox', column = 'requester_citizenid' },
        { table = 'domani_staff_call_reviews_qbox', column = 'staff_citizenid' },

        { table = 'npwd_calls', column = 'identifier' },
        { table = 'npwd_darkchat_channel_members', column = 'user_identifier' },
        { table = 'npwd_marketplace_listings', column = 'identifier' },
        { table = 'npwd_messages_participants', column = 'participant' },
        { table = 'npwd_notes', column = 'identifier' },
        { table = 'npwd_phone_contacts', column = 'identifier' },
        { table = 'npwd_phone_gallery', column = 'identifier' },
        { table = 'npwd_twitter_profiles', column = 'identifier' },
        { table = 'npwd_match_profiles', column = 'identifier' },

        { table = 'properties', column = 'owner' },
        { table = 'bank_accounts_new', column = 'id' },
    },
}
